--!strict
-- Décisions d'un robot. Il ne sait que ce qu'un joueur saurait à sa place : les gens proches de lui,
-- et les corps gelés qu'il a vus. Comme un joueur, il connaît son propre rôle et le garde pour lui.

local Isolation = require("./Isolation")
local Roster = require("./Roster")

export type Point = { x: number, z: number }

export type Goal =
	-- `pile` : numéro du tas de bois.
	{ kind: "wood", pile: number }
	| { kind: "fire" | "repair" | "rest" | "wander" }
	| { kind: "hunt", userId: number }

export type View = {
	role: Roster.Role,
	here: Isolation.Person,
	-- Gens assez proches pour être vus.
	others: { Isolation.Person },
	piles: { [number]: Point },
	isCarrying: boolean,
	fireLevel: number,
	isBroken: boolean,
	-- Un seul robot s'occupe de la panne.
	isRepairer: boolean,
	isReadyToAttack: boolean,
	-- Il est resté seul dehors trop longtemps à son goût.
	isNervous: boolean,
}

export type Settings = {
	-- Niveau du feu au-dessus duquel il se repose, et en dessous duquel il repart.
	restAbove: number,
	workBelow: number,
	-- Il choisit son tas de bois parmi autant de tas proches.
	pileChoices: number,
	-- Chances de s'abstenir, quand il ne soupçonne personne.
	abstainShare: number,
}

type Near = { index: number, distance: number }

local BotBrain = {}

-- Personne seule que l'on peut geler sans témoin. La plus proche d'abord.
local function findPrey(view: View, witnessDistance: number): number?
	local best: number? = nil
	local bestDistance = math.huge
	for _, other in view.others do
		local distance = Isolation.distance(view.here, other)
		-- Un rôdeur n'est ni une cible ni un témoin.
		if other.isWitness and other.isExposed and distance < bestDistance then
			local isSeen = false
			for _, witness in view.others do
				if
					witness.isWitness
					and witness.userId ~= other.userId
					and Isolation.distance(witness, other) <= witnessDistance
				then
					isSeen = true
					break
				end
			end
			if not isSeen then
				best, bestDistance = other.userId, distance
			end
		end
	end
	return best
end

-- Un des tas les plus proches, au hasard : les robots ne vont pas tous au même.
local function pickPile(view: View, choiceCount: number, roll: () -> number): number?
	local near: { Near } = {}
	for index, pile in view.piles do
		local distance = math.sqrt((pile.x - view.here.x) ^ 2 + (pile.z - view.here.z) ^ 2)
		table.insert(near, { index = index, distance = distance })
	end
	if #near == 0 then
		return nil
	end
	table.sort(near, function(a: Near, b: Near)
		return a.distance < b.distance
	end)
	local count = math.min(choiceCount, #near)
	return near[math.min(count, math.floor(roll() * count) + 1)].index
end

-- Ce qu'il fait la nuit. `current` : ce qu'il faisait, pour ne pas changer d'avis sans raison.
-- `roll` renvoie un nombre de 0 à 1, ici et plus bas.
function BotBrain.decide(
	view: View,
	current: Goal?,
	settings: Settings,
	witnessDistance: number,
	roll: () -> number
): Goal
	if view.role ~= "human" and view.isReadyToAttack and view.here.isExposed then
		local prey = findPrey(view, witnessDistance)
		if prey then
			return { kind = "hunt", userId = prey }
		end
	end
	if view.role == "prowler" then
		return { kind = "wander" }
	elseif view.isCarrying then
		return { kind = "fire" }
	elseif view.isBroken and view.isRepairer then
		return { kind = "repair" }
	end
	-- Un clone n'a rien à craindre, mais il fait semblant.
	if view.isNervous then
		return { kind = "rest" }
	end
	local isResting = current ~= nil and current.kind == "rest"
	local isWarm = view.fireLevel >= (if isResting then settings.workBelow else settings.restAbove)
	-- Un clone prêt à attaquer ressort chercher quelqu'un, même quand le feu va bien.
	local isHunting = view.role == "clone" and view.isReadyToAttack
	if isWarm and not isHunting then
		return { kind = "rest" }
	end
	if current and current.kind == "wood" and view.piles[current.pile] then
		return current
	end
	local pile = pickPile(view, settings.pileChoices, roll)
	return if pile then { kind = "wood", pile = pile } else { kind = "rest" }
end

-- Vote du jour. `known` : ceux dont il a vu le corps. `choices` : ceux que l'on peut viser.
-- Renvoie nil pour s'abstenir.
function BotBrain.vote(
	known: { [number]: boolean },
	choices: { number },
	settings: Settings,
	roll: () -> number
): number?
	local suspects: { number } = {}
	for _, userId in choices do
		if known[userId] then
			table.insert(suspects, userId)
		end
	end
	local list = if #suspects > 0 then suspects else choices
	if #list == 0 or (#suspects == 0 and roll() < settings.abstainShare) then
		return nil
	end
	return list[math.min(#list, math.floor(roll() * #list) + 1)]
end

return BotBrain
