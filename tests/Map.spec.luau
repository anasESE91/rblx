-- Vérifie la carte livrée dans le jeu, assets/Map.rbxmx.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Config = require("../src/shared/Config")

local Vector3 = roblox.Vector3

local HALF_MAP = 150
-- Largeur d'un personnage, bras compris, avec un peu de marge.
local PLAYER_RADIUS = 2.2
local CELL = 1

local map = roblox.deserializeModel(fs.readFile("assets/Map.rbxmx"))[1]
local zones = map:FindFirstChild("Zones")
local chalet = map:FindFirstChild("Chalet")
local salon = map:FindFirstChild("Salon")
local BOARDS = { "Goal", "Danger", "Clone", "Vote", "Win", "Ranking" }

local function flatDistance(a, b)
	local gap = a.CFrame.Position - b.CFrame.Position
	return math.sqrt(gap.X ^ 2 + gap.Z ^ 2)
end

-- Marque les cases où un joueur ne peut pas se tenir debout, sur un sol à la hauteur `floor`.
local function findBlockedCells(floor)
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
		local center = item.CFrame.Position - Vector3.yAxis * floor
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

-- Cases où un joueur peut aller depuis `startX`, `startZ`, sans jamais dépasser `limit`.
local function findReachedCells(blocked, startX, startZ, limit)
	local reached = { [startX * 1000 + startZ] = true }
	local queue = { { startX, startZ } }
	local head = 1
	while queue[head] do
		local x, z = queue[head][1], queue[head][2]
		head += 1
		assert(math.max(math.abs(x), math.abs(z)) <= limit, `un joueur sort en {x}, {z}`)
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nextX, nextZ = x + step[1], z + step[2]
			local key = nextX * 1000 + nextZ
			if not blocked[key] and not reached[key] then
				reached[key] = true
				table.insert(queue, { nextX, nextZ })
			end
		end
	end
	return reached
end

return {
	["le générateur est loin du chalet"] = function()
		local generator = zones:FindFirstChild("Generator")
		assert(flatDistance(generator, zones:FindFirstChild("ChaletInside")) >= 80)
	end,

	["le bois est dispersé tout autour du chalet"] = function()
		local sides = {}
		for index = 1, Config.wood.places do
			local zone = zones:FindFirstChild(`Wood{index}`)
			local place = zone.CFrame.Position
			assert(flatDistance(zone, zones:FindFirstChild("ChaletInside")) >= 50, zone.Name)
			assert(math.max(math.abs(place.X), math.abs(place.Z)) < HALF_MAP - 10, zone.Name)
			for other = index + 1, Config.wood.places do
				local distance = flatDistance(zone, zones:FindFirstChild(`Wood{other}`))
				assert(distance >= 25, `{zone.Name} est trop près de Wood{other}`)
			end
			-- Huit côtés, comme les parts d'un gâteau.
			local side = math.floor((math.atan2(place.Z, place.X) / math.pi + 1) * 4) % 8
			sides[side] = (sides[side] or 0) + 1
		end
		for side = 0, 7 do
			assert((sides[side] or 0) >= 2, `presque pas de bois du côté {side}`)
		end
	end,

	["chaque tas a ses bûches, sa lanterne et son invite"] = function()
		for index = 1, Config.wood.places do
			local pile = map:FindFirstChild("Props"):FindFirstChild(`Wood{index}`)
			assert(pile, `Wood{index} manque`)
			for number = 1, Config.wood.logsPerPile do
				assert(pile:FindFirstChild(`Log{number}`), `{pile.Name} : bûche {number}`)
			end
			assert(pile:FindFirstChild("Lantern"):FindFirstChild("TakeWood"), pile.Name)
		end
	end,

	["aucun chemin n'est tout droit"] = function()
		local paths = map:FindFirstChild("Paths"):GetChildren()
		assert(#paths >= 5)
		for _, path in paths do
			local places = {}
			for _, piece in path:GetChildren() do
				table.insert(places, piece.CFrame.Position * Vector3.new(1, 0, 1))
			end
			local first, last = places[1], places[#places]
			local direction = (last - first).Unit
			local farthest = 0
			for _, place in places do
				local gap = place - first
				farthest = math.max(farthest, (gap - direction * gap:Dot(direction)).Magnitude)
			end
			assert(farthest >= 8, `{path.Name} est presque droit`)
		end
	end,

	["un rôdeur n'apparaît jamais dans un arbre"] = function()
		for index = 1, Config.wood.places do
			local zone = zones:FindFirstChild(`Wood{index}`)
			local place = zone.CFrame.Position + Vector3.new(6, 0, 6)
			for _, item in map:GetDescendants() do
				if item:IsA("BasePart") and item.CanCollide and item.Name ~= "Ground" then
					local gap = (item.CFrame.Position - place) * Vector3.new(1, 0, 1)
					assert(gap.Magnitude > 2.5 or item.Parent == nil, `{zone.Name} : {item.Name}`)
				end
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

	["un seul point d'apparition est actif au départ, celui du salon"] = function()
		local spawnPoint = salon:FindFirstChild("SpawnPoint")
		assert(spawnPoint.ClassName == "SpawnLocation" and spawnPoint.Enabled)
		assert(not chalet:FindFirstChild("SpawnPoint").Enabled)
	end,

	["le salon est fermé et on peut lire chaque panneau"] = function()
		local spawnPoint = salon:FindFirstChild("SpawnPoint")
		local inside = zones:FindFirstChild("SalonInside")
		local start = spawnPoint.CFrame.Position
		local floor = math.floor(start.Y)
		local blocked = findBlockedCells(floor)
		local reached = findReachedCells(blocked, start.X, start.Z, inside.Size.X / 2)
		for _, name in BOARDS do
			local board = salon:FindFirstChild("Boards"):FindFirstChild(name)
			-- À 9 studs, le panneau remplit bien l'écran d'un téléphone.
			local place = board.CFrame.Position + board.CFrame.LookVector * 9
			local key = math.round(place.X) * 1000 + math.round(place.Z)
			assert(reached[key], `panneau {name} inaccessible`)
			assert(salon:FindFirstChild(`{name}Scene`), `scène {name} absente`)
		end
	end,

	["le brouillard cache le salon depuis le chalet"] = function()
		local inside = zones:FindFirstChild("SalonInside")
		local bottom = inside.CFrame.Position.Y - inside.Size.Y / 2
		-- 30 studs de marge pour un joueur qui saute ou une caméra qui recule.
		assert(bottom - 30 > Config.weather.dayViewDistance, "le salon se voit d'en bas")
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
		local blocked = findBlockedCells(0)
		local limit = HALF_MAP / CELL
		local reached = findReachedCells(blocked, 4, 0, limit)
		for x = -limit, limit do
			for z = -limit, limit do
				local key = x * 1000 + z
				assert(blocked[key] or reached[key], `coin fermé en {x * CELL}, {z * CELL}`)
			end
		end
	end,
}
