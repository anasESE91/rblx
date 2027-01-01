--!strict
-- La nuit, un joueur seul dehors croit parfois voir quelqu'un au bord du brouillard. La silhouette
-- n'existe que sur son appareil : rien n'est envoyé, et les autres ne la voient pas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ChaletController = require(script.Parent.ChaletController)
local Cold = require(ReplicatedStorage.Shared.Cold)
local Config = require(ReplicatedStorage.Shared.Config)
local NearbyController = require(script.Parent.NearbyController)
local Silhouette = require(ReplicatedStorage.Shared.Silhouette)
local SilhouetteFigure = require(script.Parent.Parent.Ui.SilhouetteFigure)
local SituationController = require(script.Parent.SituationController)

local FLAT = Vector3.new(1, 0, 1)
-- Milieu du corps, que l'on doit voir depuis la caméra, et largeur à voir autour.
local CHEST_HEIGHT = 3.5
local SIGHT_RADIUS = 1

type Shown = {
	figure: SilhouetteFigure.Figure,
	state: Silhouette.State,
	feet: Vector3,
	-- Distance au joueur quand elle est apparue.
	startDistance: number,
}

local SilhouetteController = {}

local settings = Config.silhouettes
local untilNext = Silhouette.pickWait(math.random(), settings)

local function getFlatDistance(from: Vector3, to: Vector3): number
	return ((to - from) * FLAT).Magnitude
end

local function canAppear(): boolean
	local situation = SituationController.get()
	return situation ~= nil and Silhouette.canAppear(Cold.isAlone(situation), situation.role)
end

-- Un endroit dégagé de la forêt, visible à l'écran. nil si le tirage tombe mal. Le sol de la carte
-- est plat, à la hauteur 0.
local function pickPlace(camera: Camera, here: Vector3, mapOnly: RaycastParams): Vector3?
	local eye = camera.CFrame.Position
	local ahead = camera.CFrame.LookVector * FLAT
	local screen = camera.ViewportSize
	if ahead.Magnitude < 0.1 or screen.Y <= 0 then
		return nil
	end
	local aspect = screen.X / screen.Y
	local turn =
		Silhouette.pickTurn(math.random(), math.random(), camera.FieldOfView, aspect, settings)
	local distance = settings.nearest + (settings.farthest - settings.nearest) * math.random()
	-- Un angle positif de Roblox tourne vers la gauche.
	local direction = CFrame.Angles(0, -turn, 0):VectorToWorldSpace(ahead.Unit)
	local feet = eye * FLAT + direction * distance

	local chest = feet + Vector3.yAxis * CHEST_HEIGHT
	if getFlatDistance(here, feet) < settings.keepAway or ChaletController.contains(chest) then
		return nil
	end
	-- Le joueur regarde peut-être le sol ou le ciel.
	local _, isOnScreen = camera:WorldToViewportPoint(chest)
	if not isOnScreen then
		return nil
	end
	-- Sans le sol ni les chemins.
	local room = Vector3.new(settings.clearWidth, settings.clearHeight, settings.clearWidth)
	local middle = CFrame.new(feet + Vector3.yAxis * (settings.clearHeight / 2 + 0.5))
	local nearby = OverlapParams.new()
	nearby.FilterType = mapOnly.FilterType
	nearby.FilterDescendantsInstances = mapOnly.FilterDescendantsInstances
	if #workspace:GetPartBoundsInBox(middle, room, nearby) > 0 then
		return nil
	end
	local isHidden = workspace:Spherecast(eye, SIGHT_RADIUS, chest - eye, mapOnly) ~= nil
	return if isHidden then nil else feet
end

-- Pour les tests dans Studio : la prochaine vient dès que le joueur est seul dehors la nuit.
function SilhouetteController.showSoon()
	untilNext = 0
	if not canAppear() then
		print("[Test] Silhouette : elle viendra quand tu seras seul dehors, la nuit")
	end
end

function SilhouetteController.start()
	local player = Players.LocalPlayer
	local map = workspace:WaitForChild("Map")
	local mapOnly = RaycastParams.new()
	mapOnly.FilterType = Enum.RaycastFilterType.Include
	mapOnly.FilterDescendantsInstances = { map }

	local shown: Shown? = nil
	-- Gardée d'une fois sur l'autre, et refaite quand le joueur change de personnage.
	local figure: SilhouetteFigure.Figure? = nil
	local figureOwner: Model? = nil
	player.CharacterRemoving:Connect(function()
		if figure then
			figure.destroy()
		end
		shown, figure, figureOwner = nil, nil, nil
	end)

	local function getFigure(character: Model): SilhouetteFigure.Figure
		if figure and figureOwner == character then
			return figure
		end
		local new = SilhouetteFigure.create(character)
		figure, figureOwner = new, character
		return new
	end

	local function tryShow()
		local camera, character = workspace.CurrentCamera, player.Character
		local here = NearbyController.getPosition(player)
		for _ = 1, if camera and character and here then settings.tries else 0 do
			local feet = pickPlace(camera :: Camera, here :: Vector3, mapOnly)
			if feet then
				local isRed = NearbyController.hasProwler()
					and math.random() < settings.prowlerShare
				local look = if isRed then Config.prowlers.look else settings.look
				local body = getFigure(character :: Model)
				local startDistance = getFlatDistance(here :: Vector3, feet)
				body.show(feet, here :: Vector3, look)
				shown = {
					figure = body,
					state = Silhouette.begin(math.random(), settings),
					feet = feet,
					startDistance = startDistance,
				}
				untilNext = Silhouette.pickWait(math.random(), settings)
				if RunService:IsStudio() then
					print(string.format("[Test] Silhouette à %d studs", startDistance))
				end
				return
			end
		end
		untilNext = settings.retrySeconds
	end

	local function update(current: Shown, isAllowed: boolean, elapsed: number)
		local camera = workspace.CurrentCamera
		local here = NearbyController.getPosition(player)
		local approach = if here
			then current.startDistance - getFlatDistance(here, current.feet)
			else settings.approachStuds
		-- Le brouillard ne la cache pas : elle part quand il le devrait.
		local isInSight = camera ~= nil
			and getFlatDistance(camera.CFrame.Position, current.feet)
				< Config.weather.nightViewDistance
		local mayStay = isAllowed and isInSight and approach < settings.approachStuds
		current.state = Silhouette.advance(current.state, mayStay, elapsed, settings)
		if Silhouette.isGone(current.state) then
			current.figure.hide()
			shown = nil
		else
			current.figure.setOpacity(Silhouette.getOpacity(current.state, approach, settings))
		end
	end

	local isAllowed = false
	local untilCheck = 0
	RunService.Heartbeat:Connect(function(elapsed)
		untilCheck -= elapsed
		if untilCheck <= 0 then
			untilCheck = settings.checkSeconds
			isAllowed = canAppear()
		end
		if shown then
			update(shown, isAllowed, elapsed)
		elseif isAllowed then
			untilNext -= elapsed
			if untilNext <= 0 then
				tryShow()
			end
		end
	end)
end

return SilhouetteController
