--!strict
-- Dit si un point ou le joueur est dans le chalet. Le serveur vérifie de son côté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage.Shared.Zones)

local ChaletController = {}

function ChaletController.contains(position: Vector3): boolean
	-- Loin du chalet, Roblox peut ne pas avoir envoyé la zone : le point est alors dehors.
	local map = workspace:FindFirstChild("Map")
	local zones = map and map:FindFirstChild("Zones")
	local chalet = zones and zones:FindFirstChild("ChaletInside")
	return chalet ~= nil
		and chalet:IsA("BasePart")
		and Zones.contains(chalet.Size, chalet.CFrame:PointToObjectSpace(position))
end

function ChaletController.isInside(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and ChaletController.contains(root.Position)
end

return ChaletController
