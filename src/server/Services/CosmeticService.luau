--!strict
-- Lampe portée par chaque joueur, allumée la nuit. Seuls la couleur et le décor changent d'un
-- joueur à l'autre : même lumière pour tous, humains et clones.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local LampModel = require(ServerScriptService.Server.Services.LampModel)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local RareLamps = require(ServerScriptService.Server.Domain.RareLamps)
local SurpriseService = require(ServerScriptService.Server.Services.SurpriseService)

type Person = PeopleService.Person

local LAMP_NAME = "BeltLamp"

local CosmeticService = {}

local isNight = false

local function getColor(name: string): Color3
	local rare = RareLamps.find(name)
	if rare then
		return Color3.fromHex(rare.color)
	end
	for _, cosmetic in Config.cosmetics do
		if cosmetic.id == name then
			return Color3.fromHex(cosmetic.color)
		end
	end
	return Color3.new(1, 1, 1)
end

local function createLamp(character: Model, root: BasePart): BasePart
	local lamp = Instance.new("Part")
	lamp.Name = LAMP_NAME
	lamp.Shape = Enum.PartType.Ball
	lamp.Size = Vector3.one * 0.6
	lamp.Material = Enum.Material.Neon
	lamp.CanCollide = false
	lamp.CanTouch = false
	lamp.CanQuery = false
	lamp.Massless = true
	-- À la ceinture, du côté droit.
	lamp.CFrame = root.CFrame * CFrame.new(root.Size.X / 2 + 0.2, -0.7, -0.4)
	local light = Instance.new("PointLight")
	light.Range = Config.lamp.range
	light.Brightness = Config.lamp.brightness
	light.Parent = lamp
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = lamp
	weld.Parent = lamp
	lamp.Parent = character
	return lamp
end

-- Un rôdeur n'a pas de lampe : ils se ressemblent tous.
function CosmeticService.removeLamp(character: Model)
	local lamp = character:FindFirstChild(LAMP_NAME)
	if lamp then
		lamp:Destroy()
	end
end

local function update(person: Person)
	local character = person.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local participant = MatchService.roster.get(person.UserId)
	if
		not character
		or not root
		or not root:IsA("BasePart")
		or (participant and participant.role == "prowler")
	then
		return
	end
	local lamp = (character:FindFirstChild(LAMP_NAME) or createLamp(character, root)) :: BasePart
	local light = lamp:FindFirstChildOfClass("PointLight") :: PointLight
	local player = PeopleService.asPlayer(person)
	-- Un robot a la lampe de départ.
	local equipped = if player
		then ProgressionService.getEquipped(player)
		else Config.cosmetics[1].id
	lamp.Color = getColor(equipped)
	light.Color = lamp.Color
	LampModel.dress(lamp, equipped)
	local areOut = SurpriseService.areLampsOut()
	-- Au salon, elle brille sans éclairer : le joueur voit celle qu'il choisit.
	local isBright = (isNight or MatchService.getPhase() == "lobby") and not areOut
	lamp.Material = if isBright then Enum.Material.Neon else Enum.Material.SmoothPlastic
	LampModel.setLit(lamp, isNight and not areOut)
end

local function updateAll()
	for _, person in PeopleService.list() do
		update(person)
	end
end

-- À appeler quand la taille du corps a changé : la lampe revient contre la hanche.
function CosmeticService.replaceLamp(person: Person)
	if person.Character then
		CosmeticService.removeLamp(person.Character)
		update(person)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 5)
		update(player)
	end)
	update(player)
end

function CosmeticService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	ProgressionService.onProfile(update)
	MatchService.onPhase(function(state)
		isNight = state.phase == "night"
		updateAll()
	end)
	SurpriseService.onChange(updateAll)
end

return CosmeticService
