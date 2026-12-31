-- Génère assets/Map.rbxmx. Pour l'instant : un sol enneigé et un point d'apparition.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Instance = roblox.Instance
local Vector3 = roblox.Vector3

local map = Instance.new("Folder")
map.Name = "Map"

local ground = Instance.new("Part")
ground.Name = "Ground"
ground.Anchored = true
ground.Size = Vector3.new(300, 2, 300)
ground.CFrame = CFrame.new(0, -1, 0)
ground.Color = Color3.fromRGB(235, 240, 250)
ground.Parent = map

local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Name = "SpawnPoint"
spawnPoint.Anchored = true
spawnPoint.Size = Vector3.new(12, 1, 12)
spawnPoint.CFrame = CFrame.new(0, 0.5, 0)
spawnPoint.Color = Color3.fromRGB(110, 75, 45)
spawnPoint.Parent = map

fs.writeFile("assets/Map.rbxmx", roblox.serializeModel({ map }, true))
print("Carte écrite dans assets/Map.rbxmx")
