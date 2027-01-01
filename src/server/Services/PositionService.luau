--!strict
-- Position des joueurs et des robots, lue sur le serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local Zones = require(ReplicatedStorage.Shared.Zones)

type Person = PeopleService.Person

local PositionService = {}

local map = workspace:WaitForChild("Map")
local chalet = map:WaitForChild("Zones"):WaitForChild("ChaletInside") :: BasePart
local salon = map:WaitForChild("Zones"):WaitForChild("SalonInside") :: BasePart
local forestSpots: { BasePart } = {}
for index = 1, Config.wood.places do
	table.insert(forestSpots, map:WaitForChild("Zones"):WaitForChild(`Wood{index}`) :: BasePart)
end
local random = Random.new()
local tripListeners: { (person: Person, place: CFrame) -> () } = {}
local spawnPoint = map:WaitForChild("Chalet"):WaitForChild("SpawnPoint") :: SpawnLocation
local salonSpawn = map:WaitForChild("Salon"):WaitForChild("SpawnPoint") :: SpawnLocation

-- `listener` est appelé quand le serveur déplace quelqu'un.
function PositionService.onTrip(listener: (person: Person, place: CFrame) -> ())
	table.insert(tripListeners, listener)
end

-- Tout trajet décidé par le serveur passe par ici.
local function move(person: Person, place: CFrame)
	local character = person.Character
	if character then
		for _, listener in tripListeners do
			listener(person, place)
		end
		character:PivotTo(place)
	end
end

-- nil tant que le personnage n'est pas là.
function PositionService.getPosition(player: Person): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Contrôle fait par le serveur au moment d'une action.
function PositionService.isNear(player: Person, target: Vector3, distance: number): boolean
	local position = PositionService.getPosition(player)
	return position ~= nil and (position - target).Magnitude <= distance
end

local function isInside(player: Person, zone: BasePart): boolean?
	local position = PositionService.getPosition(player)
	if not position then
		return nil
	end
	return Zones.contains(zone.Size, zone.CFrame:PointToObjectSpace(position))
end

function PositionService.isInChalet(player: Person): boolean?
	return isInside(player, chalet)
end

function PositionService.isInSalon(player: Person): boolean?
	return isInside(player, salon)
end

-- Où Roblox fait apparaître les personnages : au salon entre deux parties, sinon au chalet.
function PositionService.setSpawn(isInLobby: boolean)
	salonSpawn.Enabled = isInLobby
	spawnPoint.Enabled = not isInLobby
end

-- Dehors, à quelques pas de la porte avant.
function PositionService.getDoorstep(): CFrame
	return CFrame.new(chalet.Position.X, 4, chalet.Position.Z + chalet.Size.Z / 2 + 8)
end

function PositionService.sendToDoorstep(person: Person)
	move(person, PositionService.getDoorstep())
end

-- Milieu du tapis du chalet.
function PositionService.getHome(): Vector3
	return spawnPoint.Position
end

-- Une clairière au hasard, loin du chalet.
function PositionService.getForestSpot(): Vector3
	local spot = forestSpots[random:NextInteger(1, #forestSpots)]
	return spot.Position
end

-- Envoie quelqu'un dans une clairière au hasard.
function PositionService.sendToForest(person: Person)
	local spot = PositionService.getForestSpot()
	-- À côté du bois, sans toucher les arbres qui entourent la clairière.
	move(person, CFrame.new(spot.X + 6, 4, spot.Z + 6))
end

-- Deux rangées de quatre sur le tapis du salon, face aux panneaux. `slot` commence à 1.
function PositionService.sendToSalon(player: Player, slot: number)
	local column, row = (slot - 1) % 4, (slot - 1) // 4 % 2
	move(player, salonSpawn.CFrame * CFrame.new(column * 4 - 6, 3.5, row * 5 - 2))
end

-- Place les joueurs en cercle sur le tapis du chalet, tournés vers le centre.
function PositionService.gatherInChalet(players: { Player })
	for index, player in players do
		local turn = CFrame.Angles(0, 2 * math.pi * index / #players, 0)
		move(player, spawnPoint.CFrame * turn * CFrame.new(0, 3.5, 5))
	end
end

return PositionService
