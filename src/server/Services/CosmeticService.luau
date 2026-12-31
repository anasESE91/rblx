--!strict
-- Lampe portée par chaque joueur, allumée la nuit. Seule la couleur change d'un joueur à l'autre :
-- même taille et même lumière pour tous, humains et clones.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)

local LAMP_NAME = "BeltLamp"

local CosmeticService = {}

local isNight = false

local function getColor(player: Player): Color3
	local equipped = ProgressionService.getEquipped(player)
	for _, cosmetic in Config.cosmetics do
		if cosmetic.id == equipped then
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

local function update(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local participant = MatchService.roster.get(player.UserId)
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
	lamp.Color = getColor(player)
	light.Color = lamp.Color
	light.Enabled = isNight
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
		for _, player in Players:GetPlayers() do
			update(player)
		end
	end)
end

return CosmeticService
