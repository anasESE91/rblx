-- Vérifie la carte livrée dans le jeu, assets/Map.rbxmx.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3

local HALF_MAP = 150
local TASKS = { "Wood1", "Wood2", "Wood3", "Generator" }
-- Largeur d'un personnage, bras compris, avec un peu de marge.
local PLAYER_RADIUS = 2.2
local CELL = 1

local map = roblox.deserializeModel(fs.readFile("assets/Map.rbxmx"))[1]
local zones = map:FindFirstChild("Zones")
local chalet = map:FindFirstChild("Chalet")

local function flatDistance(a, b)
	local gap = a.CFrame.Position - b.CFrame.Position
	return math.sqrt(gap.X ^ 2 + gap.Z ^ 2)
end

-- Marque les cases où un joueur ne peut pas se tenir debout.
local function findBlockedCells()
	local blocked = {}
	for _, item in map:GetDescendants() do
		if not item:IsA("BasePart") or not item.CanCollide then
			continue
		end
		-- Boîte alignée qui entoure la pièce, même tournée.
		local half = Vector3.zero
		for _, axis in { "RightVector", "UpVector", "LookVector" } do
			local size = if axis == "RightVector"
				then item.Size.X
				elseif axis == "UpVector" then item.Size.Y
				else item.Size.Z
			local vector = item.CFrame[axis] * (size / 2)
			half += Vector3.new(math.abs(vector.X), math.abs(vector.Y), math.abs(vector.Z))
		end
		local center = item.CFrame.Position
		-- Ce qui est plus bas qu'une marche ou plus haut que la tête ne gêne pas.
		if center.Y + half.Y < 1.1 or center.Y - half.Y > 5.5 then
			continue
		end
		local fromX = math.ceil((center.X - half.X - PLAYER_RADIUS) / CELL)
		local toX = math.floor((center.X + half.X + PLAYER_RADIUS) / CELL)
		local fromZ = math.ceil((center.Z - half.Z - PLAYER_RADIUS) / CELL)
		local toZ = math.floor((center.Z + half.Z + PLAYER_RADIUS) / CELL)
		for x = fromX, toX do
			for z = fromZ, toZ do
				blocked[x * 1000 + z] = true
			end
		end
	end
	return blocked
end

return {
	["le bois et le générateur sont loin les uns des autres et du chalet"] = function()
		local inside = zones:FindFirstChild("ChaletInside")
		for index, name in TASKS do
			local zone = zones:FindFirstChild(name)
			assert(zone, `{name} manque`)
			assert(flatDistance(zone, inside) >= 80, `{name} est trop près du chalet`)
			for other = index + 1, #TASKS do
				local distance = flatDistance(zone, zones:FindFirstChild(TASKS[other]))
				assert(distance >= 80, `{name} est trop près de {TASKS[other]}`)
			end
		end
	end,

	["le chalet a un point d'apparition et une place pour le feu"] = function()
		local spawnPoint = chalet:FindFirstChild("SpawnPoint")
		assert(spawnPoint and spawnPoint.ClassName == "SpawnLocation")
		assert(chalet:FindFirstChild("FirePoint"))
		-- 8 joueurs, 25 studs carrés chacun.
		assert(spawnPoint.Size.X * spawnPoint.Size.Z >= 200, "point d'apparition trop petit")
	end,

	["la lumière ne traverse ni les murs ni le toit"] = function()
		for _, item in map:GetDescendants() do
			assert(not item:IsA("Light") or item.Shadows, `{item:GetFullName()} n'a pas d'ombres`)
		end
	end,

	["toutes les pièces sont fixées"] = function()
		for _, item in map:GetDescendants() do
			assert(not item:IsA("BasePart") or item.Anchored, `{item.Name} tomberait`)
		end
	end,

	["les zones invisibles ne gênent personne"] = function()
		for _, zone in zones:GetChildren() do
			assert(zone.Transparency == 1 and not zone.CanCollide, zone.Name)
		end
	end,

	["un joueur peut aller partout et ne peut pas sortir"] = function()
		local blocked = findBlockedCells()
		local limit = HALF_MAP / CELL
		local reached = {}
		local queue = { { 4, 0 } }
		reached[4000] = true
		local head = 1
		while queue[head] do
			local x, z = queue[head][1], queue[head][2]
			head += 1
			assert(math.max(math.abs(x), math.abs(z)) <= limit, "un joueur sort de la carte")
			for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local nextX, nextZ = x + step[1], z + step[2]
				local key = nextX * 1000 + nextZ
				if not blocked[key] and not reached[key] then
					reached[key] = true
					table.insert(queue, { nextX, nextZ })
				end
			end
		end

		for x = -limit, limit do
			for z = -limit, limit do
				local key = x * 1000 + z
				assert(blocked[key] or reached[key], `coin fermé en {x * CELL}, {z * CELL}`)
			end
		end
	end,
}
