--!strict
-- Aperçu du corps gelé ou d'une tenue, avec l'avatar du joueur. Tout reste sur son appareil : ni le serveur ni
-- les autres joueurs ne le voient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyPoser = require(ReplicatedStorage.Shared.FrozenBody.BodyPoser)
local Config = require(ReplicatedStorage.Shared.Config)
local Framing = require(ReplicatedStorage.Shared.Framing)
local FrozenBodyModel = require(ReplicatedStorage.Shared.FrozenBody.FrozenBodyModel)
local FrozenIces = require(ReplicatedStorage.Shared.FrozenBody.FrozenIces)
local FrozenPoses = require(ReplicatedStorage.Shared.FrozenBody.FrozenPoses)
local OutfitModel = require(ReplicatedStorage.Shared.Outfit.OutfitModel)
local Outfits = require(ReplicatedStorage.Shared.Outfit.Outfits)

-- De face, un peu de côté et d'au-dessus.
local TURN = 205
local TILT = 8
local FIELD_OF_VIEW = 40
-- D'où vient la lumière, vue de la caméra : de derrière elle, un peu d'en haut et de la gauche.
local LIGHT = Vector3.new(0.4, -0.6, -1)
-- Debout, les bras le long du corps.
local STANDING: FrozenPoses.Pose = { name = "debout", limbs = {} }
-- Bras tendu, comme en jeu, pour une tenue avec un objet en main.
local HOLDING: FrozenPoses.Pose = { name = "bras tendu", limbs = { RightUpperArm = { 90, 0, 0 } } }

export type BodyPreview = {
	showFrozen: (poseId: string?, iceId: string?) -> (),
	showOutfit: (outfitId: string) -> (),
	clear: () -> (),
}

local BodyPreview = {}

function BodyPreview.create(parent: Instance, size: UDim2): BodyPreview
	local view = Instance.new("ViewportFrame")
	view.Name = "BodyPreview"
	view.Size = size
	view.BackgroundColor3 = Color3.fromRGB(45, 60, 85)
	view.Ambient = Color3.fromRGB(170, 180, 200)
	view.LightColor = Color3.new(1, 1, 1)
	view.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = view
	view.CurrentCamera = camera
	-- Les vêtements ne s'affichent que dans un WorldModel.
	local world = Instance.new("WorldModel")
	world.Parent = view

	local shown: { model: Model, center: CFrame, size: Vector3 }? = nil

	local function placeCamera()
		local screen = view.AbsoluteSize
		if not shown or screen.Y <= 0 then
			return
		end
		local box = shown.size
		local distance = Framing.getDistance(
			{ width = box.X, height = box.Y, depth = box.Z },
			{ turn = TURN, tilt = TILT, fieldOfView = FIELD_OF_VIEW, aspect = screen.X / screen.Y }
		)
		camera.CFrame = shown.center
			* CFrame.Angles(0, math.rad(TURN), 0)
			* CFrame.Angles(-math.rad(TILT), 0, 0)
			* CFrame.new(0, 0, distance)
		-- Le modèle garde l'orientation du joueur : la lumière tourne avec la caméra.
		view.LightDirection = camera.CFrame:VectorToWorldSpace(LIGHT)
	end
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeCamera)

	local function clear()
		if shown then
			shown.model:Destroy()
			shown = nil
		end
	end

	local function getCharacter(): Model?
		local character = Players.LocalPlayer.Character
		if character then
			FrozenBodyModel.allowCopy(character)
		end
		return character
	end

	-- Le modèle ne bouge pas : rien n'est recalculé tant que l'aperçu reste le même.
	local function show(model: Model, center: CFrame, box: Vector3)
		model.Parent = world
		shown = { model = model, center = center, size = box }
		placeCamera()
	end

	local function showFrozen(poseId: string?, iceId: string?)
		clear()
		local character = getCharacter()
		if not character then
			return
		end
		local pose = FrozenPoses.pick(poseId, math.random())
		local body = FrozenBodyModel.create(character, pose, FrozenIces.find(iceId))
		-- Roblox n'affiche pas le givre dans un aperçu.
		local frost = body:FindFirstChildOfClass("Highlight")
		if frost then
			frost:Destroy()
		end
		show(body, FrozenBodyModel.getIce(body))
	end

	local function showOutfit(outfitId: string)
		clear()
		local character = getCharacter()
		if not character then
			return
		end
		local color = OutfitModel.getColor(character) or Color3.fromHex(Config.outfit.colors[1])
		local model = FrozenBodyModel.copy(character, STANDING)
		OutfitModel.dress(model, Outfits.find(outfitId), color)
		if OutfitModel.isHolding(model) then
			BodyPoser.apply(model, HOLDING)
		end
		show(model, FrozenBodyModel.getBounds(model))
	end

	return { showFrozen = showFrozen, showOutfit = showOutfit, clear = clear }
end

return BodyPreview
