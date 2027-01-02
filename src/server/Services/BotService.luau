--!strict
-- Robots : leur personnage, leurs yeux et leurs actions. Ils passent par les mêmes contrôles que les
-- joueurs, et leur rôle reste dans la mémoire du serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BotBody = require(ServerScriptService.Server.Services.BotBody)
local BotBrain = require(ServerScriptService.Server.Domain.BotBrain)
local BotWalker = require(ServerScriptService.Server.Services.BotWalker)
local Config = require(ReplicatedStorage.Shared.Config)
local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local Isolation = require(ServerScriptService.Server.Domain.Isolation)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local OutfitService = require(ServerScriptService.Server.Services.OutfitService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ProwlerService = require(ServerScriptService.Server.Services.ProwlerService)
local ReplacementService = require(ServerScriptService.Server.Services.ReplacementService)
local SurvivalService = require(ServerScriptService.Server.Services.SurvivalService)
local VoteService = require(ServerScriptService.Server.Services.VoteService)
local WoodService = require(ServerScriptService.Server.Services.WoodService)

-- Temps entre deux essais quand Roblox ne crée pas un personnage.
local RETRY_SECONDS = 2

type Mind = {
	bot: PeopleService.Bot,
	index: number,
	walker: BotWalker.Walker?,
	-- Son personnage est en route.
	isComing: boolean,
	goal: BotBrain.Goal?,
	isCareful: boolean,
	-- Temps passé seul dehors.
	aloneSeconds: number,
	nervousUntil: number,
	-- Pas d'action avant cette heure.
	busyUntil: number,
	-- Action commencée, et heure à laquelle elle sera finie.
	actionKey: string?,
	actionEndsAt: number,
	-- Corps croisés : vrai s'il a reconnu la victime.
	known: { [number]: boolean },
	voteAt: number,
	wanderTo: BotBrain.Point?,
}

local BotService = {}

local settings = Config.bots
local roster = MatchService.roster
local random = Random.new()
local minds: { Mind } = {}
local brokenSince: number? = nil
-- Robot qui s'occupe de la panne en cours.
local repairer: Mind? = nil

local function roll(): number
	return random:NextNumber()
end

local function between(low: number, high: number): number
	return low + (high - low) * roll()
end

local function toPoint(position: Vector3): BotBrain.Point
	return { x = position.X, z = position.Z }
end

local function getDistance(position: Vector3, point: BotBrain.Point): number
	return math.sqrt((position.X - point.x) ^ 2 + (position.Z - point.z) ^ 2)
end

-- Sa place au chalet : en rond, chacun la sienne.
local function getSeat(mind: Mind): BotBrain.Point
	local center = PositionService.getHome()
	local angle = 2 * math.pi * mind.index / Config.players.min
	return { x = center.X + 7 * math.cos(angle), z = center.Z + 7 * math.sin(angle) }
end

-- Crée son personnage au chalet, au début ou s'il est tombé hors de la carte. Roblox peut refuser :
-- `think` redemande alors.
local function giveBody(mind: Mind)
	local bot = mind.bot
	mind.isComing = true
	mind.walker = nil
	if bot.Character then
		bot.Character:Destroy()
		bot.Character = nil
	end
	local character = BotBody.create(bot.UserId, bot.DisplayName)
	-- La partie a pu finir pendant l'attente.
	if character and PeopleService.get(bot.UserId) ~= bot then
		character:Destroy()
	elseif character then
		local seat = getSeat(mind)
		local home = PositionService.getHome()
		character:PivotTo(
			CFrame.lookAt(
				Vector3.new(seat.x, home.Y + 3.5, seat.z),
				Vector3.new(home.X, home.Y + 3.5, home.Z)
			)
		)
		character.Parent = BotBody.getFolder()
		bot.Character = character
		mind.walker = BotWalker.create(character)
		local participant = roster.get(bot.UserId)
		if participant and participant.role == "prowler" then
			ProwlerService.restore(bot)
		else
			OutfitService.dressBot(bot, character)
		end
	else
		task.wait(RETRY_SECONDS)
	end
	mind.isComing = false
end

local function createMind(bot: PeopleService.Bot, index: number): Mind
	return {
		bot = bot,
		index = index,
		walker = nil,
		isComing = false,
		goal = nil,
		isCareful = roll() < settings.carefulShare,
		aloneSeconds = 0,
		nervousUntil = 0,
		busyUntil = 0,
		actionKey = nil,
		actionEndsAt = 0,
		known = {},
		voteAt = 0,
		wanderTo = nil,
	}
end

-- Vrai quand l'action `key`, commencée en arrivant, a duré `seconds`.
local function hasActed(mind: Mind, key: string, seconds: number): boolean
	local now = os.clock()
	if mind.actionKey ~= key then
		mind.actionKey = key
		mind.actionEndsAt = now + seconds
	end
	if now < mind.actionEndsAt then
		return false
	end
	mind.actionKey = nil
	return true
end

local function lookAround(mind: Mind, here: Vector3)
	for _, victimId in InvestigationService.listVictims(here) do
		-- Son propre corps ne lui apprend rien.
		if mind.known[victimId] == nil and victimId ~= mind.bot.UserId then
			mind.known[victimId] = roll() < settings.noticeShare
		end
	end
end

local function updateFear(mind: Mind, here: Isolation.Person, people: { Isolation.Person })
	local now = os.clock()
	mind.aloneSeconds =
		Isolation.addTime(mind.aloneSeconds, here, people, settings.thinkSeconds, Config.isolation)
	if mind.isCareful and mind.aloneSeconds >= settings.nervousSeconds then
		mind.nervousUntil = now + settings.calmSeconds
	end
end

-- Le plus proche du générateur, un moment après le début de la panne.
local function pickRepairer()
	if not SurvivalService.isGeneratorBroken() then
		brokenSince, repairer = nil, nil
		return
	end
	local now = os.clock()
	local since = brokenSince or now
	brokenSince = since
	local current = repairer
	local participant = if current then roster.get(current.bot.UserId) else nil
	if now - since < settings.repairAfter or (participant and participant.role ~= "prowler") then
		return
	end
	local place = toPoint(SurvivalService.getGeneratorPlace())
	local bestDistance = math.huge
	repairer = nil
	for _, mind in minds do
		local position = PositionService.getPosition(mind.bot)
		local other = roster.get(mind.bot.UserId)
		if position and other and other.role ~= "prowler" then
			local distance = getDistance(position, place)
			if distance < bestDistance then
				repairer, bestDistance = mind, distance
			end
		end
	end
end

local function act(mind: Mind, here: Vector3, people: { Isolation.Person })
	local goal, walker, bot = mind.goal, mind.walker, mind.bot
	if not goal or not walker then
		return
	end
	local function approach(target: BotBrain.Point, distance: number): boolean
		if getDistance(here, target) <= distance then
			walker.stop()
			return true
		end
		walker.goTo(target, false)
		return false
	end

	if goal.kind == "wood" then
		local pile = WoodService.listPiles()[goal.pile]
		if
			pile
			and approach(pile, settings.reach)
			and hasActed(mind, `wood{goal.pile}`, Config.tasks.holdSeconds)
		then
			WoodService.take(bot, goal.pile)
		end
	elseif goal.kind == "fire" then
		local place = toPoint(SurvivalService.getFirePlace())
		if approach(place, settings.reach) and hasActed(mind, "fire", Config.tasks.holdSeconds) then
			SurvivalService.feedFire(bot)
			mind.busyUntil = os.clock() + between(settings.pauseShortest, settings.pauseLongest)
		end
	elseif goal.kind == "repair" then
		local place = toPoint(SurvivalService.getGeneratorPlace())
		local seconds = Config.generator.repairSeconds + Config.generator.repairMargin
		if approach(place, settings.reach) and hasActed(mind, "repair", seconds) then
			SurvivalService.repair(bot)
		end
	elseif goal.kind == "hunt" then
		for _, person in people do
			if person.userId == goal.userId then
				local key = `hunt{goal.userId}`
				local participant = roster.get(bot.UserId)
				walker.goTo(person, participant ~= nil and participant.role == "prowler")
				if
					getDistance(here, person) <= Config.attack.reach * 0.7
					and hasActed(
						mind,
						key,
						between(settings.hesitateShortest, settings.hesitateLongest)
					)
				then
					ReplacementService.attack(bot, goal.userId)
				end
			end
		end
	elseif goal.kind == "wander" then
		local place = mind.wanderTo
		if not place or getDistance(here, place) < settings.reach then
			place = toPoint(PositionService.getForestSpot())
			mind.wanderTo = place
		end
		walker.goTo(place :: BotBrain.Point, true)
	else
		approach(getSeat(mind), 2)
	end
end

local function findPerson(people: { Isolation.Person }, userId: number): Isolation.Person?
	for _, person in people do
		if person.userId == userId then
			return person
		end
	end
	return nil
end

local function thinkAtNight(mind: Mind, people: { Isolation.Person })
	local bot = mind.bot
	local participant = roster.get(bot.UserId)
	local position = PositionService.getPosition(bot)
	local here = findPerson(people, bot.UserId)
	if not participant or not position or not here then
		return
	end
	updateFear(mind, here, people)
	if os.clock() < mind.busyUntil then
		return
	end
	local others: { Isolation.Person } = {}
	for _, person in people do
		if
			person.userId ~= bot.UserId
			and Isolation.distance(here, person) <= settings.sightDistance
		then
			table.insert(others, person)
		end
	end
	mind.goal = BotBrain.decide({
		role = participant.role,
		here = here,
		others = others,
		piles = WoodService.listPiles(),
		isCarrying = SurvivalService.isCarrying(bot),
		fireLevel = SurvivalService.getFireLevel(),
		isBroken = SurvivalService.isGeneratorBroken(),
		isRepairer = repairer == mind,
		isReadyToAttack = ReplacementService.isReadyToAttack(bot.UserId),
		isNervous = os.clock() < mind.nervousUntil,
	}, mind.goal, settings, Config.isolation.witnessDistance, roll)
	act(mind, position, people)
end

local function thinkAtDay(mind: Mind)
	local bot = mind.bot
	local participant = roster.get(bot.UserId)
	local position = PositionService.getPosition(bot)
	if not participant or not position then
		return
	end
	mind.goal = if participant.role == "prowler" then { kind = "wander" } else { kind = "rest" }
	act(mind, position, {})
	if
		MatchService.getPhase() ~= "day"
		or participant.role == "prowler"
		or os.clock() < mind.voteAt
		or VoteService.hasVoted(bot.UserId)
	then
		return
	end
	local choices: { number } = {}
	for _, other in roster.listGroup() do
		if other.userId ~= bot.UserId then
			table.insert(choices, other.userId)
		end
	end
	VoteService.cast(bot, BotBrain.vote(mind.known, choices, settings, roll))
end

local function think()
	pickRepairer()
	local phase = MatchService.getPhase()
	local people = ReplacementService.listPeople()
	for _, mind in minds do
		local position = PositionService.getPosition(mind.bot)
		if not position then
			if not mind.isComing then
				task.spawn(giveBody, mind)
			end
		elseif not mind.isComing then
			lookAround(mind, position)
			if phase == "night" then
				thinkAtNight(mind, people)
			elseif phase == "day" or phase == "dawn" then
				thinkAtDay(mind)
			elseif mind.walker then
				mind.walker.stop()
			end
		end
	end
end

local function walk()
	for _, mind in minds do
		if mind.walker and PositionService.getPosition(mind.bot) then
			mind.walker.update()
		end
	end
end

-- Refait sans arrêt, dans un fil à part : une erreur ne doit pas arrêter les robots.
local function repeatEvery(seconds: number, action: () -> ())
	task.spawn(function()
		while true do
			if #minds > 0 then
				task.spawn(action)
			end
			task.wait(seconds)
		end
	end)
end

function BotService.start()
	BotWalker.start()
	MatchService.onPhase(function(state)
		local phaseStart = os.clock()
		if state.phase == "intro" then
			for index, bot in PeopleService.listBots() do
				table.insert(minds, createMind(bot, index))
			end
		elseif state.phase == "lobby" then
			table.clear(minds)
			PeopleService.removeBots()
		end
		for _, mind in minds do
			mind.goal = nil
			mind.actionKey = nil
			mind.aloneSeconds = 0
			mind.nervousUntil = 0
			mind.voteAt = phaseStart + between(settings.voteEarliest, settings.voteLatest)
			-- Ils ne partent pas tous à la même seconde.
			mind.busyUntil = phaseStart + between(0, settings.pauseShortest)
		end
	end)
	repeatEvery(settings.thinkSeconds, think)
	repeatEvery(settings.walkSeconds, walk)
end

return BotService
