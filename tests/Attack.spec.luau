local Attack = require("../src/server/Domain/Attack")
local Config = require("../src/shared/Config")

local REACH = Config.attack.reach
local WITNESS = Config.isolation.witnessDistance

local function person(userId, x)
	return { userId = userId, x = x, z = 0, isExposed = true, isWitness = true }
end

-- Une attaque valable, puis `change` la modifie.
local function isAllowed(change)
	local clone, human, friend = person(1, 0), person(2, REACH - 1), person(3, 500)
	local attempt = {
		phase = "night",
		attacker = clone,
		attackerRole = "clone",
		target = human,
		targetRole = "human",
		people = { clone, human, friend },
		now = 100,
		readyAt = 100,
	}
	if change then
		change(attempt, friend)
	end
	return Attack.isAllowed(attempt, REACH, WITNESS)
end

return {
	["un clone seul dehors avec un humain peut attaquer"] = function()
		assert(isAllowed())
	end,

	["un rôdeur peut attaquer un joueur isolé"] = function()
		assert(isAllowed(function(attempt)
			attempt.attackerRole = "prowler"
			attempt.attacker.isWitness = false
		end))
	end,

	["un humain qui truque sa demande est refusé"] = function()
		assert(not isAllowed(function(attempt)
			attempt.attackerRole = "human"
		end))
	end,

	["refusé en dehors de la nuit"] = function()
		for _, phase in { "lobby", "intro", "day", "dawn", "result" } do
			assert(not isAllowed(function(attempt)
				attempt.phase = phase
			end), phase)
		end
	end,

	["refusé de trop loin"] = function()
		assert(not isAllowed(function(attempt)
			attempt.target.x = REACH + 1
		end))
	end,

	["refusé devant un témoin, même si ce témoin est un clone"] = function()
		assert(not isAllowed(function(_, friend)
			friend.x = WITNESS
		end))
	end,

	["un rôdeur proche ne protège pas la cible"] = function()
		assert(isAllowed(function(_, friend)
			friend.x = 5
			friend.isWitness = false
		end))
	end,

	["refusé si l'un des deux est à l'abri"] = function()
		assert(not isAllowed(function(attempt)
			attempt.target.isExposed = false
		end))
		assert(not isAllowed(function(attempt)
			attempt.attacker.isExposed = false
		end))
	end,

	["refusé pendant le temps d'attente"] = function()
		assert(not isAllowed(function(attempt)
			attempt.readyAt = attempt.now + 0.1
		end))
	end,

	["refusé contre soi-même ou contre un rôdeur"] = function()
		assert(not isAllowed(function(attempt)
			attempt.target = attempt.attacker
		end))
		assert(not isAllowed(function(attempt)
			attempt.targetRole = "prowler"
		end))
	end,

	["attaquer un clone est accepté : c'est ce qui consomme le temps d'attente"] = function()
		assert(isAllowed(function(attempt)
			attempt.targetRole = "clone"
		end))
	end,
}
