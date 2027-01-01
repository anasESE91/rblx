--!strict
-- Complète la caméra de Roblox : aucune branche ne cache le joueur, et la vue repart devant lui
-- après un trajet. Le joueur garde le contrôle le reste du temps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local CameraController = {}

-- Transparence de chaque branche en train de changer, entre 0 et `branchTransparency`.
local faded: { [BasePart]: number } = {}

local function getRoot(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Un seul pas de plusieurs dizaines de studs : le serveur vient de déplacer le joueur.
local function createTurner(): (camera: Camera, root: BasePart) -> ()
	local lastRoot: BasePart? = nil
	local lastPosition = Vector3.zero
	return function(camera, root)
		local position = root.Position
		if root == lastRoot and (position - lastPosition).Magnitude > Config.camera.turnAfter then
			local eye = position - root.CFrame.LookVector * 10 + Vector3.yAxis * 5
			camera.CFrame = CFrame.lookAt(eye, position + Vector3.yAxis * 1.5)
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

function CameraController.start()
	local forest = workspace:WaitForChild("Map"):WaitForChild("Forest")
	local forestOnly = OverlapParams.new()
	forestOnly.FilterType = Enum.RaycastFilterType.Include
	forestOnly.FilterDescendantsInstances = { forest }

	local function findHidingBranches(camera: Camera, root: BasePart): { [BasePart]: boolean }
		local hiding: { [BasePart]: boolean } = {}
		local eye, head = camera.CFrame.Position, root.Position + Vector3.yAxis * 1.5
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
