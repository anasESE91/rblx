--!strict
-- Position des joueurs, lue sur le serveur.

local ServerScriptService = game:GetService("ServerScriptService")

local Zones = require(ServerScriptService.Server.Domain.Zones)

local PositionService = {}

local zones = workspace:WaitForChild("Map"):WaitForChild("Zones")
local chalet = zones:WaitForChild("ChaletInside") :: BasePart

-- nil tant que le personnage n'est pas là.
function PositionService.getPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function PositionService.isInChalet(player: Player): boolean?
	local position = PositionService.getPosition(player)
	if not position then
		return nil
	end
	return Zones.contains(chalet.Size, chalet.CFrame:PointToObjectSpace(position))
end

return PositionService
