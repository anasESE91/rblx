--!strict
-- Corps d'une silhouette : les membres du joueur de cet appareil, tout noirs et sans rien d'autre.
-- Elle ne montre donc ni le nom, ni la couleur, ni la tenue de quelqu'un.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DarkBody = require(ReplicatedStorage.Shared.DarkBody)
local FrozenBodyModel = require(ReplicatedStorage.Shared.FrozenBody.FrozenBodyModel)
local FrozenPoses = require(ReplicatedStorage.Shared.FrozenBody.FrozenPoses)
local OutfitPen = require(ReplicatedStorage.Shared.Outfit.OutfitPen)

-- Debout, les bras le long du corps.
local POSE: FrozenPoses.Pose = {
	name = "silhouette",
	limbs = { Head = { 0, 0, Config.silhouettes.headTilt } },
}

export type Figure = {
	-- Pieds en `feet`, tournée vers `target`.
	show: (feet: Vector3, target: Vector3, look: DarkBody.Look) -> (),
	-- De 0 à 1.
	setOpacity: (opacity: number) -> (),
	hide: () -> (),
	destroy: () -> (),
}

local SilhouetteFigure = {}

-- On ne peut ni la toucher ni la viser : `FrozenBodyModel.copy` règle toutes les pièces ainsi.
local function buildModel(character: Model): Model
	FrozenBodyModel.allowCopy(character)
	local model = FrozenBodyModel.copy(character, POSE)
	model.Name = "Silhouette"
	DarkBody.paint(model)
	for _, item in model:GetChildren() do
		if item.Name ~= "HumanoidRootPart" and not OutfitPen.body[item.Name] then
			item:Destroy()
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CastShadow = false
		end
	end
	return model
end

function SilhouetteFigure.create(character: Model): Figure
	local model = buildModel(character)
	local center, size = FrozenBodyModel.getBounds(model)
	-- Hauteur du centre du personnage au-dessus de ses pieds.
	local height = size.Y / 2 - model:GetPivot():ToObjectSpace(center).Position.Y
	local highlight = Instance.new("Highlight")
	highlight.Parent = model
	local currentLook: DarkBody.Look = Config.silhouettes.look

	local function setOpacity(opacity: number)
		for _, item in model:GetChildren() do
			if item:IsA("BasePart") then
				item.LocalTransparencyModifier = 1 - opacity
			end
		end
		DarkBody.setLook(highlight, currentLook, opacity)
	end

	local function show(feet: Vector3, target: Vector3, look: DarkBody.Look)
		currentLook = look
		local place = feet + Vector3.yAxis * height
		model:PivotTo(CFrame.lookAt(place, Vector3.new(target.X, place.Y, target.Z)))
		setOpacity(0)
		model.Parent = workspace
	end

	return {
		show = show,
		setOpacity = setOpacity,
		hide = function()
			model.Parent = nil
		end,
		destroy = function()
			model:Destroy()
		end,
	}
end

return SilhouetteFigure
