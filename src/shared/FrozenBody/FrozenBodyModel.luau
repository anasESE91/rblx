--!strict
-- Fabrique le modèle d'un corps gelé à partir du personnage d'un joueur. Le serveur s'en sert en
-- partie, et la boutique pour l'aperçu.

local BodyPoser = require(script.Parent.BodyPoser)
local Config = require(script.Parent.Parent.Config)
local FrozenIces = require(script.Parent.FrozenIces)
local FrozenPoses = require(script.Parent.FrozenPoses)
local OutfitModel = require(script.Parent.Parent.Outfit.OutfitModel)

-- Glace gratuite.
local PLAIN_ICE: FrozenIces.Ice = {
	name = "plain",
	frost = Config.body.iceColor,
	layers = { { color = Config.body.iceColor, height = 1 } },
}

-- Inutile sur un corps immobile, ou visible à tort : scripts, sons, lumière, flammes, étoiles,
-- bulle d'apparition, objets.
local REMOVED_CLASSES = {
	"LuaSourceContainer",
	"Sound",
	"ForceField",
	"BackpackItem",
	"Light",
	"Fire",
	"ParticleEmitter",
}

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

-- Demi-taille de la boîte droite qui contient une pièce tournée.
local function getReach(place: CFrame, size: Vector3): Vector3
	local x, y, z = place.RightVector * size.X, place.UpVector * size.Y, place.LookVector * size.Z
	return Vector3.new(
		math.abs(x.X) + math.abs(y.X) + math.abs(z.X),
		math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y),
		math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)
	) / 2
end

-- Centre et taille de la boîte autour des membres et de la tenue. Les accessoires ne comptent pas,
-- pour que des cheveux géants ne donnent pas un bloc géant.
function FrozenBodyModel.getBounds(body: Model): (CFrame, Vector3)
	local origin = body:GetPivot()
	local low, high = Vector3.zero, Vector3.zero
	local function include(container: Instance)
		for _, part in container:GetChildren() do
			if part:IsA("BasePart") then
				local place = origin:ToObjectSpace(part.CFrame)
				local reach = getReach(place, part.Size)
				low = low:Min(place.Position - reach)
				high = high:Max(place.Position + reach)
			end
		end
	end
	include(body)
	local outfit = OutfitModel.find(body)
	if outfit then
		include(outfit)
	end
	return origin * CFrame.new((low + high) / 2), high - low
end

-- Un bloc par couche.
local function addIce(body: Model, layers: { FrozenIces.Layer })
	local center, bounds = FrozenBodyModel.getBounds(body)
	local size = bounds + Vector3.one * Config.body.iceMargin
	local bottom = center * CFrame.new(0, -size.Y / 2, 0)
	for _, layer in layers do
		local height = size.Y * layer.height
		local ice = Instance.new("Part")
		ice.Name = "Ice"
		ice.Size = Vector3.new(size.X, height, size.Z)
		ice.CFrame = bottom * CFrame.new(0, height / 2, 0)
		ice.Material = Enum.Material.Ice
		ice.Color = Color3.fromHex(layer.color)
		ice.Transparency = Config.body.iceTransparency
		ice.CastShadow = false
		freezePart(ice)
		ice.Parent = body
		bottom *= CFrame.new(0, height, 0)
	end
end

local function createFrost(color: string): Highlight
	local frost = Instance.new("Highlight")
	frost.Name = "Frost"
	frost.DepthMode = Enum.HighlightDepthMode.Occluded
	frost.FillColor = Color3.fromHex(color)
	frost.FillTransparency = Config.body.frostTransparency
	frost.OutlineTransparency = 1
	return frost
end

-- Centre et taille du bloc entier, toutes couches réunies.
function FrozenBodyModel.getIce(body: Model): (CFrame, Vector3)
	local rotation, size = CFrame.identity, Vector3.zero
	local height, sum = 0, Vector3.zero
	for _, ice in body:GetChildren() do
		if ice.Name == "Ice" and ice:IsA("BasePart") then
			rotation, size = ice.CFrame.Rotation, ice.Size
			height += ice.Size.Y
			sum += ice.Position * ice.Size.Y
		end
	end
	return rotation + sum / height, Vector3.new(size.X, height, size.Z)
end

-- Hauteur des pieds, déduite du bloc de glace.
function FrozenBodyModel.getBottom(body: Model): number
	local center, size = FrozenBodyModel.getIce(body)
	return center.Position.Y - size.Y / 2 + Config.body.iceMargin / 2
end

-- Roblox interdit par défaut de copier un personnage. L'autorisation est donnée à tous, dès leur
-- apparition : la changer au moment du gel pourrait désigner la victime à un tricheur.
function FrozenBodyModel.allowCopy(character: Model)
	character.Archivable = true
end

-- Copie le personnage au lieu de recharger l'avatar depuis Roblox : c'est l'apparence exacte
-- du moment, sans requête web, avec une pose en plus. Le modèle rendu n'est rangé nulle part.
-- `allowCopy` doit avoir été appelé avant.
function FrozenBodyModel.copy(character: Model, pose: FrozenPoses.Pose): Model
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

	BodyPoser.apply(body, pose)
	-- Tout est ancré : sans ses attaches, la tenue est bien plus légère à envoyer aux joueurs.
	local outfit = OutfitModel.find(body)
	if outfit then
		for _, item in outfit:GetDescendants() do
			if item:IsA("WeldConstraint") then
				item:Destroy()
			end
		end
	end
	return body
end

-- Une copie dans la glace. Sans `ice`, la glace est normale.
function FrozenBodyModel.create(
	character: Model,
	pose: FrozenPoses.Pose,
	ice: FrozenIces.Ice?
): Model
	local look = ice or PLAIN_ICE
	local body = FrozenBodyModel.copy(character, pose)
	addIce(body, look.layers)
	createFrost(look.frost).Parent = body
	return body
end

return FrozenBodyModel
