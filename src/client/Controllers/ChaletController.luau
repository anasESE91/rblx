--!strict
-- Dit si le joueur est dans le chalet, pour adapter les boutons. Le serveur vérifie de son côté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage.Shared.Zones)

local ChaletController = {}

function ChaletController.isInside(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- Loin du chalet, Roblox peut ne pas avoir envoyé la zone : le joueur est alors dehors.
	local map = workspace:FindFirstChild("Map")
	local zones = map and map:FindFirstChild("Zones")
	local chalet = zones and zones:FindFirstChild("ChaletInside")
	if not root or not root:IsA("BasePart") or not chalet or not chalet:IsA("BasePart") then
		return false
	end
	return Zones.contains(chalet.Size, chalet.CFrame:PointToObjectSpace(root.Position))
end

return ChaletController
