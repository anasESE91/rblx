--!strict
-- Lumières de la carte : lampes et fenêtres du chalet, lanternes des tas de bois. Elles brillent la
-- nuit, et ressemblent à du verre éteint le jour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

-- `color` est sa couleur allumée, celle de la carte.
type Glass = { part: BasePart, color: Color3 }

local OFF = Color3.fromHex(Config.lightOffColor)

local MapLights = {}

local lamps: { Glass } = {}
-- Allumées toute la nuit, même pendant une panne.
local others: { Glass } = {}

local function add(list: { Glass }, part: Instance)
	if part:IsA("BasePart") then
		table.insert(list, { part = part, color = part.Color })
	end
end

-- Lu dès le chargement : WoodService retire ensuite les tas vides de la carte.
local map = workspace:WaitForChild("Map")
for _, item in map:WaitForChild("Chalet"):GetChildren() do
	if item.Name == "Lamp" then
		add(lamps, item)
	elseif item.Name == "Window" then
		add(others, item)
	end
end
for index = 1, Config.wood.places do
	add(others, map:WaitForChild("Props"):WaitForChild(`Wood{index}`):WaitForChild("Lantern"))
end

local function paint(list: { Glass }, isLit: boolean)
	for _, glass in list do
		local part = glass.part
		part.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if isLit then glass.color else OFF
		for _, light in part:GetChildren() do
			if light:IsA("PointLight") then
				light.Enabled = isLit
			end
		end
	end
end

-- `hasPower` est faux quand les lampes du chalet sont coupées.
function MapLights.set(isNight: boolean, hasPower: boolean)
	paint(lamps, isNight and hasPower)
	paint(others, isNight)
end

return MapLights
