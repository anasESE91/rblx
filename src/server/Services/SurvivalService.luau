--!strict
-- Survie : le feu qui baisse, le bois à rapporter et le générateur à réparer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fire = require(ServerScriptService.Server.Domain.Fire)
local Generator = require(ServerScriptService.Server.Domain.Generator)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)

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

-- La panne se voit de partout : lampes du chalet éteintes et fumée au générateur.
local function setBroken(broken: boolean)
	isBroken = broken
	workspace:SetAttribute("GeneratorBroken", broken)
	smoke.Enabled = broken
	for _, lamp in lamps do
		lamp.Material = if broken then Enum.Material.SmoothPlastic else Enum.Material.Neon
		for _, light in lamp:GetChildren() do
			if light:IsA("PointLight") then
				light.Enabled = not broken
			end
		end
	end
end

local function updateGenerator()
	local broken = nightStart ~= nil
		and Generator.isBroken(os.clock() - nightStart, breakdownAt, isRepaired)
	if broken ~= isBroken then
		setBroken(broken)
	end
end

-- La bûche portée est visible par tous, sur le dos du joueur.
local function findCarriedLog(player: Player): Instance?
	local character = player.Character
	return if character then character:FindFirstChild("CarriedLog") else nil
end

local function carryLog(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local log = Instance.new("Part")
	log.Name = "CarriedLog"
	log.Shape = Enum.PartType.Cylinder
	log.Size = Vector3.new(3.4, 1.1, 1.1)
	log.Color = Color3.fromRGB(78, 52, 33)
	log.Material = Enum.Material.Wood
	log.CanCollide = false
	log.CanTouch = false
	log.CanQuery = false
	log.Massless = true
	log.CFrame = root.CFrame * CFrame.new(0, 0.6, 1.1)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = log
	weld.Parent = log
	log.Parent = character
end

local function dropLog(player: Player)
	local log = findCarriedLog(player)
	if log then
		log:Destroy()
	end
end

-- Un rôdeur ne s'occupe pas du chalet.
local function canWork(player: Player, target: BasePart): boolean
	local participant = MatchService.roster.get(player.UserId)
	return participant ~= nil
		and participant.role ~= "prowler"
		and PositionService.isNear(player, target.Position, Config.tasks.reach)
end

local function connectWoodPiles()
	for _, prompt in map:WaitForChild("Props"):GetDescendants() do
		if prompt:IsA("ProximityPrompt") and prompt.Name == "TakeWood" then
			local pile = prompt.Parent :: BasePart
			prompt.Triggered:Connect(function(player)
				if
					MatchService.getPhase() == "night"
					and canWork(player, pile)
					and not findCarriedLog(player)
				then
					carryLog(player)
				end
			end)
		end
	end
end

local function connectFire()
	local prompt = firePoint:WaitForChild("FeedFire") :: ProximityPrompt
	prompt.Triggered:Connect(function(player)
		-- Le jour aussi : une bûche rapportée juste après l'aube n'est pas perdue.
		local phase = MatchService.getPhase()
		if
			(phase == "night" or phase == "day")
			and canWork(player, firePoint)
			and findCarriedLog(player)
		then
			dropLog(player)
			setFire(Fire.addLog(fireLevel, Config.fire))
		end
	end)
end

local function connectGenerator()
	local prompt = engine:WaitForChild("RepairGenerator") :: ProximityPrompt
	prompt.Triggered:Connect(function(player)
		if isBroken and canWork(player, engine) then
			isRepaired = true
			updateGenerator()
		end
	end)
end

function SurvivalService.isFireBurning(): boolean
	return fireLevel > 0
end

function SurvivalService.start()
	connectWoodPiles()
	connectFire()
	connectGenerator()

	MatchService.onPhase(function(state)
		-- Au matin, le générateur repart tout seul : chaque nuit a sa propre panne.
		nightStart = if state.phase == "night" then os.clock() else nil
		breakdownAt = Generator.pickBreakdown(random:NextNumber(), Config.generator)
		isRepaired = false
		setBroken(false)
		if state.phase == "intro" or state.phase == "lobby" then
			setFire(Config.fire.max)
			for _, player in Players:GetPlayers() do
				dropLog(player)
			end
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
