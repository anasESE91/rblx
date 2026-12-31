--!strict
-- Fabrique le modèle d'un corps gelé à partir du personnage d'un joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local ICE_COLOR = Color3.fromRGB(150, 205, 255)

-- Inutile sur un corps immobile, ou visible à tort : scripts, sons, lumière, bulle
-- d'apparition, objets.
local REMOVED_CLASSES = { "LuaSourceContainer", "Sound", "ForceField", "BackpackItem", "Light" }

local FrozenBodyModel = {}

local function removeActiveParts(body: Model)
	for _, item in body:GetDescendants() do
		for _, className in REMOVED_CLASSES do
			if item:IsA(className) then
				item:Destroy()
				break
			end
		end
	end
end

-- Le corps ne bloque personne : le joueur d'origine se trouve encore au même endroit.
local function freezePart(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

-- Taille calculée sur les membres seulement, pour que des ailes ne donnent pas un bloc géant.
local function createIce(body: Model): BasePart
	local origin = body:GetPivot()
	local low, high = Vector3.zero, Vector3.zero
	for _, limb in body:GetChildren() do
		if limb:IsA("BasePart") then
			local center = origin:PointToObjectSpace(limb.Position)
			low = low:Min(center - limb.Size / 2)
			high = high:Max(center + limb.Size / 2)
		end
	end

	local ice = Instance.new("Part")
	ice.Name = "Ice"
	ice.Size = high - low + Vector3.one * Config.body.iceMargin
	ice.CFrame = origin * CFrame.new((low + high) / 2)
	ice.Material = Enum.Material.Ice
	ice.Color = ICE_COLOR
	ice.Transparency = Config.body.iceTransparency
	ice.CastShadow = false
	freezePart(ice)
	return ice
end

local function createFrost(): Highlight
	local frost = Instance.new("Highlight")
	frost.Name = "Frost"
	frost.DepthMode = Enum.HighlightDepthMode.Occluded
	frost.FillColor = ICE_COLOR
	frost.FillTransparency = Config.body.frostTransparency
	frost.OutlineTransparency = 1
	return frost
end

-- Hauteur des pieds, déduite du bloc de glace.
function FrozenBodyModel.getBottom(body: Model): number
	local ice = body:FindFirstChild("Ice") :: BasePart
	return ice.Position.Y - ice.Size.Y / 2 + Config.body.iceMargin / 2
end

-- Roblox interdit par défaut de copier un personnage. L'autorisation est donnée à tous, dès leur
-- apparition : la changer au moment du gel pourrait désigner la victime à un tricheur.
function FrozenBodyModel.allowCopy(character: Model)
	character.Archivable = true
end

-- Copie le personnage au lieu de recharger l'avatar depuis Roblox : c'est l'apparence exacte
-- du moment, sans requête web. Le modèle rendu n'est rangé nulle part.
-- `allowCopy` doit avoir été appelé avant.
function FrozenBodyModel.create(character: Model): Model
	local body = character:Clone() :: Model

	body.Name = "FrozenBody"
	removeActiveParts(body)
	for _, item in body:GetDescendants() do
		if item:IsA("BasePart") then
			freezePart(item)
		end
	end

	-- Le Humanoid reste, car Roblox en a besoin pour afficher les vêtements.
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
		humanoid.EvaluateStateMachine = false
	end

	createIce(body).Parent = body
	createFrost().Parent = body
	return body
end

return FrozenBodyModel
