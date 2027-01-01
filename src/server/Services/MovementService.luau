--!strict
-- Refuse les déplacements impossibles. Le joueur est ramené à sa dernière bonne place, et ses actions
-- ne comptent pas pendant un moment. Personne n'est exclu, et rien n'est envoyé aux autres.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Movement = require(ServerScriptService.Server.Domain.Movement)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)

type Suspect = {
	-- Personnage suivi, et sa dernière bonne place.
	character: Model,
	pivot: CFrame,
	track: Movement.Track,
	checkedAt: number,
	-- Place d'avant un trajet décidé par le serveur. L'appareil du joueur peut l'annoncer encore un
	-- instant, jusqu'à `leftUntil`.
	left: Movement.Point,
	leftUntil: number,
}

local MovementService = {}

local settings = Config.movement
local suspects: { [Player]: Suspect } = {}
-- Un personnage qui vient d'apparaître est placé par Roblox : pas de contrôle jusqu'à cette heure.
local freeUntil: { [Player]: number } = {}
local blockedUntil: { [Player]: number } = {}

local function toPoint(position: Vector3): Movement.Point
	return { x = position.X, z = position.Z }
end

local function isStillLeaving(suspect: Suspect, place: Movement.Point, now: number): boolean
	local distance = math.sqrt((place.x - suspect.left.x) ^ 2 + (place.z - suspect.left.z) ^ 2)
	return now < suspect.leftUntil and distance <= settings.maxSpeed * settings.tripSeconds
end

-- Renvoie vrai si le joueur est à une place possible.
local function check(player: Player): boolean
	local character, position = player.Character, PositionService.getPosition(player)
	if not character or not position then
		suspects[player] = nil
		return false
	end
	local now = os.clock()
	local place = toPoint(position)
	local suspect = suspects[player]
	if not suspect or suspect.character ~= character or now < (freeUntil[player] or 0) then
		suspects[player] = {
			character = character,
			pivot = character:GetPivot(),
			track = Movement.begin(place, settings),
			checkedAt = now,
			left = place,
			leftUntil = 0,
		}
		return true
	end
	local track, isPossible = Movement.step(suspect.track, place, now - suspect.checkedAt, settings)
	suspect.track = track
	suspect.checkedAt = now
	if isPossible then
		suspect.pivot = character:GetPivot()
	elseif not isStillLeaving(suspect, place, now) then
		blockedUntil[player] = now + settings.blockSeconds
		character:PivotTo(suspect.pivot)
		if RunService:IsStudio() then
			print(`[Test] {player.Name} ramené à sa place : déplacement impossible`)
		end
	end
	return isPossible
end

-- Le serveur va envoyer quelqu'un ailleurs : sa bonne place est maintenant là-bas.
local function follow(person: PeopleService.Person, destination: CFrame)
	local player = PeopleService.asPlayer(person)
	local suspect = if player then suspects[player] else nil
	local position = PositionService.getPosition(person)
	if suspect and position then
		-- Là où son appareil le croit encore, même si c'est le deuxième trajet de suite.
		suspect.left = toPoint(position)
		suspect.leftUntil = os.clock() + settings.tripSeconds
		suspect.pivot = destination
		suspect.track = Movement.begin(toPoint(destination.Position), settings)
	end
end

-- À appeler avant toute action qui dépend de la place du joueur.
function MovementService.isTrusted(person: PeopleService.Person): boolean
	local player = PeopleService.asPlayer(person)
	if not player then
		return true
	end
	-- Sans attendre le prochain contrôle : un tricheur se téléporte et agit aussitôt.
	return check(player) and os.clock() >= (blockedUntil[player] or 0)
end

function MovementService.start()
	PositionService.onTrip(follow)
	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function()
			freeUntil[player] = os.clock() + settings.spawnSeconds
		end)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		suspects[player] = nil
		freeUntil[player] = nil
		blockedUntil[player] = nil
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				-- Dans un fil à part : une erreur ne doit pas arrêter le contrôle des autres.
				task.spawn(check, player)
			end
			task.wait(settings.checkSeconds)
		end
	end)
end

return MovementService
