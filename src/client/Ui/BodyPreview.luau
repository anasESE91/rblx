--!strict
-- Aperçu du corps gelé, avec l'avatar du joueur. Tout reste sur son appareil : ni le serveur ni
-- les autres joueurs ne le voient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Framing = require(ReplicatedStorage.Shared.Framing)
local FrozenBodyModel = require(ReplicatedStorage.Shared.FrozenBody.FrozenBodyModel)
local FrozenIces = require(ReplicatedStorage.Shared.FrozenBody.FrozenIces)
local FrozenPoses = require(ReplicatedStorage.Shared.FrozenBody.FrozenPoses)

-- De face, un peu de côté et d'au-dessus.
local TURN = 205
local TILT = 8
local FIELD_OF_VIEW = 40

export type BodyPreview = {
	show: (poseId: string?, iceId: string?) -> (),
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

	local shown: Model? = nil

	local function placeCamera()
		local screen = view.AbsoluteSize
		if not shown or screen.Y <= 0 then
			return
		end
		local center, ice = FrozenBodyModel.getIce(shown)
		local distance = Framing.getDistance(
			{ width = ice.X, height = ice.Y, depth = ice.Z },
			{ turn = TURN, tilt = TILT, fieldOfView = FIELD_OF_VIEW, aspect = screen.X / screen.Y }
		)
		camera.CFrame = center
			* CFrame.Angles(0, math.rad(TURN), 0)
			* CFrame.Angles(-math.rad(TILT), 0, 0)
			* CFrame.new(0, 0, distance)
	end
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeCamera)

	local function clear()
		if shown then
			shown:Destroy()
			shown = nil
		end
	end

	-- Le corps ne bouge pas : rien n'est recalculé tant que l'aperçu reste le même.
	local function show(poseId: string?, iceId: string?)
		clear()
		local character = Players.LocalPlayer.Character
		if not character then
			return
		end
		FrozenBodyModel.allowCopy(character)
		local pose = FrozenPoses.pick(poseId, math.random())
		local body = FrozenBodyModel.create(character, pose, FrozenIces.find(iceId))
		-- Roblox n'affiche pas le givre dans un aperçu.
		local frost = body:FindFirstChildOfClass("Highlight")
		if frost then
			frost:Destroy()
		end
		body.Parent = world
		shown = body
		placeCamera()
	end

	return { show = show, clear = clear }
end

return BodyPreview
