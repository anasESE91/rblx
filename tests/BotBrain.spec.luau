local BotBrain = require("../src/server/Domain/BotBrain")
local Config = require("../src/shared/Config")

local SETTINGS = Config.bots
local WITNESS = Config.isolation.witnessDistance

local function person(userId, x, z, changes)
	local result = { userId = userId, x = x, z = z, isExposed = true, isWitness = true }
	for key, value in changes or {} do
		result[key] = value
	end
	return result
end

-- `choice` : tirage du tas de bois, 0 pour le plus proche.
local function decide(changes, current, choice)
	choice = choice or 0
	local view = {
		role = "human",
		here = person(1, 0, 0),
		others = {},
		piles = { [3] = { x = 40, z = 0 }, [8] = { x = 0, z = 90 } },
		isCarrying = false,
		fireLevel = SETTINGS.workBelow - 1,
		isBroken = false,
		isRepairer = false,
		isReadyToAttack = true,
		isNervous = false,
	}
	for key, value in changes or {} do
		view[key] = value
	end
	return BotBrain.decide(view, current, SETTINGS, WITNESS, function()
		return choice
	end)
end

-- Tirages donnés d'avance.
local function rolls(values)
	local index = 0
	return function()
		index += 1
		return values[index]
	end
end

return {
	["il va au tas le plus proche, et garde son idée"] = function()
		local goal = decide()
		assert(goal.kind == "wood" and goal.pile == 3)
		local kept = decide({ here = person(1, 39, 0) }, { kind = "wood", pile = 8 })
		assert(kept.pile == 8)
		local gone = decide({}, { kind = "wood", pile = 5 })
		assert(gone.pile == 3, "il va vers un tas qui n'existe plus")
		assert(decide({}, nil, 1).pile == 8, "il va toujours au même tas")
	end,

	["il rapporte sa bûche avant tout"] = function()
		local goal = decide({ isCarrying = true, isBroken = true, isRepairer = true })
		assert(goal.kind == "fire")
	end,

	["un seul robot répare"] = function()
		assert(decide({ isBroken = true, isRepairer = true }).kind == "repair")
		assert(decide({ isBroken = true }).kind == "wood")
	end,

	["il se repose quand le feu est haut, et repart quand il est bas"] = function()
		assert(decide({ fireLevel = SETTINGS.restAbove }).kind == "rest")
		local between = (SETTINGS.restAbove + SETTINGS.workBelow) / 2
		assert(decide({ fireLevel = between }).kind == "wood")
		assert(decide({ fireLevel = between }, { kind = "rest" }).kind == "rest")
		assert(decide({}, { kind = "rest" }).kind == "wood")
	end,

	["un prudent rentre quand il a peur"] = function()
		assert(decide({ isNervous = true }).kind == "rest")
	end,

	["sans bois, il attend"] = function()
		assert(decide({ piles = {} }).kind == "rest")
	end,

	["un clone chasse une personne seule, un humain jamais"] = function()
		local others = { person(2, 20, 0) }
		local goal = decide({ role = "clone", others = others })
		assert(goal.kind == "hunt" and goal.userId == 2)
		assert(decide({ others = others }).kind == "wood")
	end,

	["un clone n'attaque pas devant témoin"] = function()
		local seen = { person(2, 20, 0), person(3, 25, 0) }
		assert(decide({ role = "clone", others = seen }).kind == "wood")
		-- Un rôdeur n'est pas un témoin.
		local withProwler = { person(2, 20, 0), person(3, 25, 0, { isWitness = false }) }
		assert(decide({ role = "clone", others = withProwler }).userId == 2)
	end,

	["un clone attend son heure, et une cible dehors"] = function()
		local others = { person(2, 20, 0) }
		assert(decide({ role = "clone", others = others, isReadyToAttack = false }).kind == "wood")
		local inside = { person(2, 20, 0, { isExposed = false }) }
		assert(decide({ role = "clone", others = inside }).kind == "wood")
		local sheltered = person(1, 0, 0, { isExposed = false })
		assert(decide({ role = "clone", others = others, here = sheltered }).kind == "wood")
	end,

	["sans cible, un clone se conduit comme un humain"] = function()
		for _, changes in
			{
				{},
				{ isCarrying = true },
				{ isBroken = true, isRepairer = true },
				{ isNervous = true },
				{ fireLevel = 100, isReadyToAttack = false },
			}
		do
			local human = decide(changes)
			changes.role = "clone"
			assert(decide(changes).kind == human.kind, `un clone ne fait pas « {human.kind} »`)
		end
	end,

	["un clone prêt à attaquer ressort même si le feu va bien"] = function()
		assert(decide({ role = "clone", fireLevel = 100 }).kind == "wood")
		assert(decide({ fireLevel = 100 }).kind == "rest")
	end,

	["un rôdeur rôde, et chasse aussi"] = function()
		assert(decide({ role = "prowler" }).kind == "wander")
		assert(decide({ role = "prowler", isCarrying = true }).kind == "wander")
		assert(decide({ role = "prowler", others = { person(2, 9, 0) } }).kind == "hunt")
	end,

	["il vote contre celui dont il a vu le corps"] = function()
		local known = { [4] = true, [5] = false }
		assert(BotBrain.vote(known, { 2, 4, 5 }, SETTINGS, rolls({ 0 })) == 4)
	end,

	["sans soupçon, il s'abstient souvent et vote parfois au hasard"] = function()
		local share = SETTINGS.abstainShare
		assert(BotBrain.vote({}, { 2, 4, 5 }, SETTINGS, rolls({ share - 0.01 })) == nil)
		assert(BotBrain.vote({}, { 2, 4, 5 }, SETTINGS, rolls({ share, 0.5 })) == 4)
		assert(BotBrain.vote({}, { 2, 4, 5 }, SETTINGS, rolls({ share, 1 })) == 5)
		-- Une victime exilée ou partie n'est plus un choix.
		assert(BotBrain.vote({ [9] = true }, { 2 }, SETTINGS, rolls({ 0 })) == nil)
		assert(BotBrain.vote({}, {}, SETTINGS, rolls({})) == nil)
	end,
}
