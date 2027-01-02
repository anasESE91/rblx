--!strict
-- Corps d'une silhouette : les membres du joueur de cet appareil, tout noirs et sans rien d'autre, ou
-- le corps d'un rôdeur. Elle ne montre donc ni le nom, ni la couleur, ni la tenue de quelqu'un.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyPoser = require(ReplicatedStorage.Shared.FrozenBody.BodyPoser)
local Config = require(ReplicatedStorage.Shared.Config)
local DarkBody = require(ReplicatedStorage.Shared.DarkBody)
local FrozenBodyModel = require(ReplicatedStorage.Shared.FrozenBody.FrozenBodyModel)
local FrozenPoses = require(ReplicatedStorage.Shared.FrozenBody.FrozenPoses)
local OutfitModel = require(ReplicatedStorage.Shared.Outfit.OutfitModel)
local OutfitPen = require(ReplicatedStorage.Shared.Outfit.OutfitPen)

export type Kind = "dark" | "prowler"
export type Figure = {
	-- Pieds en `feet`, tournée vers `target`.
	show: (feet: Vector3, target: Vector3) -> (),
	-- De 0 à 1.
	setOpacity: (opacity: number) -> (),
	hide: () -> (),
	destroy: () -> (),
}

local UPRIGHT: FrozenPoses.Pose = { name = "upright", limbs = {} }
-- Debout, la tête penchée. Un rôdeur tend son arc devant lui.
local HEAD_TILT = { 0, 0, Config.silhouettes.headTilt }
local POSES: { [Kind]: FrozenPoses.Pose } = {
	dark = { name = "silhouette", limbs = { Head = HEAD_TILT } },
	prowler = {
		name = "silhouette",
		limbs = { Head = HEAD_TILT, RightUpperArm = { 90, 0, 0 } },
	},
}
local LOOKS: { [Kind]: DarkBody.Look } = {
	dark = Config.silhouettes.look,
	prowler = Config.prowlers.look,
}

local SilhouetteFigure = {}

-- On ne peut ni la toucher ni la viser : `FrozenBodyModel.copy` et `OutfitModel` règlent toutes les
-- pièces ainsi.
local function buildModel(character: Model, kind: Kind): Model
	FrozenBodyModel.allowCopy(character)
	local model = FrozenBodyModel.copy(character, UPRIGHT)
	model.Name = "Silhouette"
	DarkBody.paint(model)
	for _, item in model:GetChildren() do
		if item.Name ~= "HumanoidRootPart" and not OutfitPen.body[item.Name] then
			item:Destroy()
		end
	end
	if kind == "prowler" then
		DarkBody.dressAsProwler(model)
	end
	-- Après la tenue, qui se pose sur un corps droit et suit ensuite les membres.
	BodyPoser.apply(model, POSES[kind])
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CastShadow = false
		elseif item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	return model
end

function SilhouetteFigure.create(character: Model, kind: Kind): Figure
	local model = buildModel(character, kind)
	local center, size = FrozenBodyModel.getBounds(model)
	-- Hauteur du centre du personnage au-dessus de ses pieds.
	local height = size.Y / 2 - model:GetPivot():ToObjectSpace(center).Position.Y
	local highlight = Instance.new("Highlight")
	highlight.Parent = model
	local magic = Config.outfit.magic
	local currentOpacity: number? = nil

	local function setOpacity(opacity: number)
		if opacity == currentOpacity then
			return
		end
		currentOpacity = opacity
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				item.LocalTransparencyModifier = 1 - opacity
			elseif item:IsA("ParticleEmitter") then
				item.Enabled = opacity == 1
			end
		end
		OutfitModel.setLight(model, magic.lightRange, magic.lightBrightness * opacity)
		DarkBody.setLook(highlight, LOOKS[kind], opacity)
	end

	local function show(feet: Vector3, target: Vector3)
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
