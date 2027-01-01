--!strict
-- Complète la caméra de Roblox : aucune branche ne cache le joueur, et la vue repart devant lui
-- après un trajet. Le joueur garde le contrôle le reste du temps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

-- Hauteur des yeux au-dessus du centre du personnage.
local EYE_HEIGHT = Vector3.yAxis * 1.5

local CameraController = {}

local isSwitching = false
-- Transparence de chaque branche en train de changer, entre 0 et `branchTransparency`.
local faded: { [BasePart]: number } = {}

local function getRoot(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Roblox garde alors la caméra à un demi-stud de la tête.
local function isFirstPerson(camera: Camera): boolean
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1
end

-- Un seul pas de plusieurs dizaines de studs : le serveur vient de déplacer le joueur.
local function createTurner(): (camera: Camera, root: BasePart) -> ()
	local lastRoot: BasePart? = nil
	local lastPosition = Vector3.zero
	return function(camera, root)
		local position = root.Position
		if root == lastRoot and (position - lastPosition).Magnitude > Config.camera.turnAfter then
			local target = position + EYE_HEIGHT
			-- De dos, un peu d'en haut. À la première personne, tout droit : sinon, on verrait le sol.
			local height = if isFirstPerson(camera) then 0 else 3.5
			local eye = target - root.CFrame.LookVector * 10 + Vector3.yAxis * height
			camera.CFrame = CFrame.lookAt(eye, target)
		end
		lastRoot = root
		lastPosition = position
	end
end

local function fadeBranches(hiding: { [BasePart]: boolean }, elapsed: number)
	for branch in hiding do
		faded[branch] = faded[branch] or 0
	end
	local step = elapsed * Config.camera.branchTransparency / Config.camera.fadeSeconds
	for branch, level in faded do
		local after = if hiding[branch]
			then math.min(level + step, Config.camera.branchTransparency)
			else math.max(level - step, 0)
		branch.LocalTransparencyModifier = after
		faded[branch] = if after > 0 then after else nil
	end
end

-- Passe de la vue de dos à la première personne, ou l'inverse. Roblox garde toujours la caméra entre
-- les deux limites de zoom : on les rapproche un instant, puis le joueur peut de nouveau zoomer.
function CameraController.switchView()
	local camera = workspace.CurrentCamera
	if isSwitching or not camera then
		return
	end
	isSwitching = true
	local player = Players.LocalPlayer
	local nearest, farthest = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
	if isFirstPerson(camera) then
		player.CameraMinZoomDistance = Config.camera.behindDistance
	else
		player.CameraMaxZoomDistance = nearest
	end
	task.wait(Config.camera.switchSeconds)
	player.CameraMinZoomDistance = nearest
	player.CameraMaxZoomDistance = farthest
	isSwitching = false
end

function CameraController.start()
	local forest = workspace:WaitForChild("Map"):WaitForChild("Forest")
	local forestOnly = OverlapParams.new()
	forestOnly.FilterType = Enum.RaycastFilterType.Include
	forestOnly.FilterDescendantsInstances = { forest }

	local function findHidingBranches(camera: Camera, root: BasePart): { [BasePart]: boolean }
		local hiding: { [BasePart]: boolean } = {}
		local eye, head = camera.CFrame.Position, root.Position + EYE_HEIGHT
		local distance = (head - eye).Magnitude
		-- À la première personne, rien ne peut se trouver entre les deux.
		if distance > 1 then
			local width = Config.camera.clearWidth
			local middle = CFrame.lookAt(eye:Lerp(head, 0.5), head)
			local size = Vector3.new(width, width, distance)
			for _, item in workspace:GetPartBoundsInBox(middle, size, forestOnly) do
				if item.Name == "Needles" then
					hiding[item] = true
				end
			end
		end
		return hiding
	end

	local turn = createTurner()
	-- Avant la caméra de Roblox, qui garde la direction qu'on lui donne.
	RunService:BindToRenderStep("CameraTurn", Enum.RenderPriority.Camera.Value - 1, function()
		local camera, root = workspace.CurrentCamera, getRoot()
		if camera and root then
			turn(camera, root)
		end
	end)
	RunService:BindToRenderStep(
		"CameraClear",
		Enum.RenderPriority.Camera.Value + 1,
		function(elapsed)
			local camera, root = workspace.CurrentCamera, getRoot()
			fadeBranches(if camera and root then findHidingBranches(camera, root) else {}, elapsed)
		end
	)
end

return CameraController
