--!strict
-- Position des joueurs, lue sur le serveur.

local ServerScriptService = game:GetService("ServerScriptService")

local Zones = require(ServerScriptService.Server.Domain.Zones)

local PositionService = {}

local map = workspace:WaitForChild("Map")
local chalet = map:WaitForChild("Zones"):WaitForChild("ChaletInside") :: BasePart
local spawnPoint = map:WaitForChild("Chalet"):WaitForChild("SpawnPoint") :: BasePart

-- nil tant que le personnage n'est pas là.
function PositionService.getPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Contrôle fait par le serveur au moment d'une action.
function PositionService.isNear(player: Player, target: Vector3, distance: number): boolean
	local position = PositionService.getPosition(player)
	return position ~= nil and (position - target).Magnitude <= distance
end

function PositionService.isInChalet(player: Player): boolean?
	local position = PositionService.getPosition(player)
	if not position then
		return nil
	end
	return Zones.contains(chalet.Size, chalet.CFrame:PointToObjectSpace(position))
end

-- Dehors, à quelques pas de la porte avant.
function PositionService.getDoorstep(): CFrame
	return chalet.CFrame * CFrame.new(0, 0, chalet.Size.Z / 2 + 8)
end

-- Place les joueurs en cercle sur le tapis du chalet, tournés vers le centre.
function PositionService.gatherInChalet(players: { Player })
	for index, player in players do
		local character = player.Character
		if character then
			local turn = CFrame.Angles(0, 2 * math.pi * index / #players, 0)
			character:PivotTo(spawnPoint.CFrame * turn * CFrame.new(0, 3.5, 5))
		end
	end
end

return PositionService
