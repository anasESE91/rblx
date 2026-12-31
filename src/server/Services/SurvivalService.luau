--!strict
-- Survie : le feu qui baisse et le bois à rapporter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fire = require(ServerScriptService.Server.Domain.Fire)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)

local SurvivalService = {}

local map = workspace:WaitForChild("Map")
local firePoint = map:WaitForChild("Chalet"):WaitForChild("FirePoint") :: BasePart
local flames = firePoint:WaitForChild("Fire") :: Fire
local glow = firePoint:WaitForChild("Glow") :: PointLight

local fireLevel = Config.fire.max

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

function SurvivalService.isFireBurning(): boolean
	return fireLevel > 0
end

function SurvivalService.start()
	connectWoodPiles()
	connectFire()

	MatchService.onPhase(function(state)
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
			if MatchService.getPhase() == "night" then
				local playerCount = #MatchService.roster.list()
				setFire(Fire.burn(fireLevel, seconds, playerCount, Config.fire))
			end
		end
	end)
end

return SurvivalService
