--!strict
-- Survie : le feu qui baisse, le bois à rapporter et le générateur à réparer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fire = require(ServerScriptService.Server.Domain.Fire)
local Generator = require(ServerScriptService.Server.Domain.Generator)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local OutfitPerks = require(ReplicatedStorage.Shared.OutfitPerks)
local MovementService = require(ServerScriptService.Server.Services.MovementService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local SurpriseService = require(ServerScriptService.Server.Services.SurpriseService)
local WoodService = require(ServerScriptService.Server.Services.WoodService)

type Person = PeopleService.Person

local LOG_THICKNESS = 1.1
-- Bûches sur le dos, par rapport à son milieu : deux l'une sur l'autre, puis une dans leur creux.
local LOG_PLACES =
	{ Vector3.new(0, 0.6, 1.1), Vector3.new(0, -0.5, 1.1), Vector3.new(0, 0.05, 2.05) }

local SurvivalService = {}

local map = workspace:WaitForChild("Map")
local firePoint = map:WaitForChild("Chalet"):WaitForChild("FirePoint") :: BasePart
local flames = firePoint:WaitForChild("Fire") :: Fire
local glow = firePoint:WaitForChild("Glow") :: PointLight

local engine =
	map:WaitForChild("Props"):WaitForChild("Generator"):WaitForChild("Engine") :: BasePart
local smoke = engine:WaitForChild("Smoke") :: Smoke
local lamps: { BasePart } = {}
for _, item in map:WaitForChild("Chalet"):GetChildren() do
	if item.Name == "Lamp" and item:IsA("BasePart") then
		table.insert(lamps, item)
	end
end

local random = Random.new()
local fireLevel = Config.fire.max
local isBroken = false
-- Vides en dehors de la nuit.
local nightStart: number? = nil
local breakdownAt = 0
local isRepaired = false
-- Ceux qui sont au générateur pendant une panne, et depuis quand.
local arrivals: { [Person]: number } = {}

local function setFire(level: number)
	fireLevel = level
	workspace:SetAttribute("FireLevel", math.ceil(level))
	local share = level / Config.fire.max
	flames.Enabled = level > 0
	flames.Size = 3 + 9 * share
	flames.Heat = 6 + 6 * share
	glow.Enabled = level > 0
	glow.Range = 14 + 26 * share
	glow.Brightness = 0.6 + 1.4 * share
end

-- Lampes du chalet, éteintes par une panne ou par une surprise.
local function updateLamps()
	local areLit = not isBroken and not SurpriseService.areLampsOut()
	for _, lamp in lamps do
		lamp.Material = if areLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		for _, light in lamp:GetChildren() do
			if light:IsA("PointLight") then
				light.Enabled = areLit
			end
		end
	end
end

-- La panne se voit de partout : lampes du chalet éteintes et fumée au générateur.
local function setBroken(broken: boolean)
	isBroken = broken
	workspace:SetAttribute("GeneratorBroken", broken)
	smoke.Enabled = broken
	updateLamps()
end

local function updateGenerator()
	local broken = nightStart ~= nil
		and Generator.isBroken(os.clock() - nightStart, breakdownAt, isRepaired)
	if broken ~= isBroken then
		setBroken(broken)
	end
end

-- Les bûches portées sont visibles par tous, sur le dos du joueur.
local function getCarriedLogs(player: Person): { Instance }
	local logs: { Instance } = {}
	if player.Character then
		for _, item in player.Character:GetChildren() do
			if item.Name == "CarriedLog" then
				table.insert(logs, item)
			end
		end
	end
	return logs
end

local function carryLog(player: Person, place: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local log = Instance.new("Part")
	log.Name = "CarriedLog"
	log.Shape = Enum.PartType.Cylinder
	log.Size = Vector3.new(3.4, LOG_THICKNESS, LOG_THICKNESS)
	log.Color = Color3.fromRGB(78, 52, 33)
	log.Material = Enum.Material.Wood
	log.CanCollide = false
	log.CanTouch = false
	log.CanQuery = false
	log.Massless = true
	log.CFrame = root.CFrame * CFrame.new(place)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = log
	weld.Parent = log
	log.Parent = character
end

local function dropLogs(player: Person)
	for _, log in getCarriedLogs(player) do
		log:Destroy()
	end
end

-- Un rôdeur ne s'occupe pas du chalet.
local function canWork(player: Person, target: BasePart): boolean
	local participant = MatchService.roster.get(player.UserId)
	return participant ~= nil
		and participant.role ~= "prowler"
		and PositionService.isNear(player, target.Position, Config.tasks.reach)
		and MovementService.isTrusted(player)
end

-- Un robot n'a ni bonus ni avantage de tenue.
local function takeWood(person: Person, pile: BasePart): boolean
	local count = #getCarriedLogs(person)
	local player = PeopleService.asPlayer(person)
	local limit = if player
		then OutfitPerks.getLogLimit(player, ShopService.hasPerk(player, "strongArms"))
		else Config.wood.carried
	if MatchService.getPhase() ~= "night" or not canWork(person, pile) or count >= limit then
		return false
	end
	carryLog(person, LOG_PLACES[math.min(count + 1, #LOG_PLACES)])
	return true
end

function SurvivalService.isCarrying(person: Person): boolean
	return #getCarriedLogs(person) > 0
end

function SurvivalService.feedFire(person: Person)
	-- Le jour aussi : une bûche rapportée juste après l'aube n'est pas perdue.
	local phase = MatchService.getPhase()
	local count = #getCarriedLogs(person)
	if (phase == "night" or phase == "day") and canWork(person, firePoint) and count > 0 then
		dropLogs(person)
		local player = PeopleService.asPlayer(person)
		local factor = if player then OutfitPerks.get(player).logFactor or 1 else 1
		setFire(Fire.addLogs(fireLevel, count, factor, Config.fire))
	end
end

local function updateArrivals()
	local now = os.clock()
	local present: { [Person]: number } = {}
	if isBroken then
		for _, person in PeopleService.list() do
			if canWork(person, engine) then
				present[person] = arrivals[person] or now
			end
		end
	end
	arrivals = present
end

function SurvivalService.repair(person: Person)
	local arrival = arrivals[person]
	if not isBroken or not arrival or not canWork(person, engine) then
		return
	end
	local player = PeopleService.asPlayer(person)
	local hasPerk = player ~= nil and ShopService.hasPerk(player, "toolbox")
	if Generator.canRepair(os.clock() - arrival, hasPerk, Config.generator) then
		isRepaired = true
		updateGenerator()
	end
end

local function connectTasks()
	local feed = firePoint:WaitForChild("FeedFire") :: ProximityPrompt
	feed.Triggered:Connect(SurvivalService.feedFire)
	local repair = engine:WaitForChild("RepairGenerator") :: ProximityPrompt
	repair.Triggered:Connect(SurvivalService.repair)
	task.spawn(function()
		while true do
			updateArrivals()
			task.wait(Config.tasks.checkSeconds)
		end
	end)
end

function SurvivalService.isFireBurning(): boolean
	return fireLevel > 0
end

function SurvivalService.getFireLevel(): number
	return fireLevel
end

function SurvivalService.isGeneratorBroken(): boolean
	return isBroken
end

-- Où se trouvent le feu et le générateur.
function SurvivalService.getFirePlace(): Vector3
	return firePoint.Position
end

function SurvivalService.getGeneratorPlace(): Vector3
	return engine.Position
end

-- Vrai si une surprise peut encore faire faiblir le feu.
function SurvivalService.canFireDip(): boolean
	return fireLevel > Config.surprise.fireFloor
end

function SurvivalService.start()
	WoodService.start(takeWood)
	connectTasks()

	MatchService.onPhase(function(state)
		-- Au matin, le générateur repart tout seul : chaque nuit a sa propre panne.
		nightStart = if state.phase == "night" then os.clock() else nil
		breakdownAt = Generator.pickBreakdown(random:NextNumber(), Config.generator)
		isRepaired = false
		setBroken(false)
		if state.phase == "intro" or state.phase == "lobby" then
			setFire(Config.fire.max)
			WoodService.reset()
			for _, player in Players:GetPlayers() do
				dropLogs(player)
			end
		end
	end)

	SurpriseService.onChange(function(kind)
		updateLamps()
		if kind == "fireDip" then
			setFire(Fire.dip(fireLevel, Config.surprise.fireLoss, Config.surprise.fireFloor))
		end
	end)

	task.spawn(function()
		while true do
			local seconds = task.wait(Config.fire.updateSeconds)
			updateGenerator()
			if MatchService.getPhase() == "night" then
				local playerCount = #MatchService.roster.listGroup()
				setFire(Fire.burn(fireLevel, seconds, playerCount, isBroken, Config.fire))
			end
		end
	end)
end

return SurvivalService
