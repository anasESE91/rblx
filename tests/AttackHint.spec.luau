local Attack = require("../src/server/Domain/Attack")
local AttackHint = require("../src/shared/AttackHint")
local Config = require("../src/shared/Config")

local REACH = Config.attack.reach
local WITNESS = Config.isolation.witnessDistance

local function person(userId, x, change)
	local new = {
		userId = userId,
		x = x,
		z = 0,
		isExposed = true,
		isWitness = true,
		isKnownClone = false,
	}
	for key, value in change or {} do
		new[key] = value
	end
	return new
end

local function find(others, me)
	return AttackHint.findTarget(me or person(1, 0, { isWitness = false }), others, REACH, WITNESS)
end

return {
	["propose un joueur seul à portée"] = function()
		local target = find({ person(2, REACH), person(3, REACH + WITNESS + 1) })
		assert(target and target.userId == 2)
		assert(not find({ person(2, REACH + 1) }))
		assert(not find({}))
	end,

	["le témoin compte autour de la cible, pas autour de l'attaquant"] = function()
		-- Le joueur 3 est loin de l'attaquant, mais voit la cible.
		assert(not find({ person(2, REACH), person(3, REACH + WITNESS) }))
		-- Et il est assez près de l'attaquant, mais ne voit pas la cible.
		assert(find({ person(2, REACH), person(3, REACH - WITNESS - 1) }))
	end,

	["ni un clone connu, ni un rôdeur, ni quelqu'un à l'abri"] = function()
		assert(not find({ person(2, 5, { isKnownClone = true }) }))
		assert(not find({ person(2, 5, { isWitness = false }) }))
		assert(not find({ person(2, 5, { isExposed = false }) }))
		assert(not find({ person(2, 5) }, person(1, 0, { isExposed = false })))
	end,

	["un clone protège aussi, un rôdeur non"] = function()
		assert(not find({ person(2, 5), person(3, 8, { isKnownClone = true }) }))
		assert(find({ person(2, 5), person(3, 8, { isWitness = false }) }))
	end,

	["le serveur accepte toujours la cible proposée, et rien d'autre n'était possible"] = function()
		local random = 1
		local function roll()
			random = (random * 16807) % 2147483647
			return random / 2147483647
		end
		local proposed, refused = 0, 0
		for _ = 1, 3000 do
			local roles = { [1] = "prowler" }
			local people = { person(1, 0, { isWitness = false, isExposed = roll() < 0.9 }) }
			for userId = 2, 4 do
				local draw = roll()
				roles[userId] = if draw < 0.5
					then "human"
					elseif draw < 0.8 then "clone"
					else "prowler"
				table.insert(
					people,
					person(userId, (roll() - 0.5) * 110, {
						z = (roll() - 0.5) * 20,
						isExposed = roll() < 0.8,
						isWitness = roles[userId] ~= "prowler",
						isKnownClone = roles[userId] == "clone",
					})
				)
			end
			local others = table.clone(people)
			local me = table.remove(others, 1)
			local target = find(others, me)
			proposed += if target then 1 else 0
			for _, other in others do
				local isAllowed = Attack.isAllowed({
					phase = "night",
					attacker = me,
					attackerRole = "prowler",
					target = other,
					targetRole = roles[other.userId],
					people = people,
					now = 1,
					readyAt = 0,
				}, REACH, WITNESS) and roles[other.userId] == "human"
				assert(isAllowed == (other == target), `joueur {other.userId}`)
				refused += if isAllowed then 0 else 1
			end
		end
		assert(proposed > 50 and refused > 1000, `{proposed} proposées, {refused} refusées`)
	end,
}
