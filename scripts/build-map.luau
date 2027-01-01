-- Génère assets/Map.rbxmx : le salon, le chalet, la forêt, les zones et les bords de la carte.
-- Unités en studs. Le sol est à la hauteur 0, le chalet au centre, l'avant du chalet vers +Z.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Config = require("../src/shared/Config")

local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum
local Instance = roblox.Instance
local Vector3 = roblox.Vector3

local HALF_MAP = 150
local GROUND_MARGIN = 60

local FLOOR_TOP = 0.4
local INSIDE = Vector3.new(44, 14, 32)
local WALL = 1
local DOOR = { width = 10, height = 10 }

-- Salon d'avant-partie : une pièce fermée au-dessus du chalet, assez haut pour que le brouillard
-- la cache et que son ombre tombe hors de la carte.
local SALON = { floor = 200, size = Vector3.new(44, 13, 32) }
local BOARD = Vector3.new(12, 7, 0.4)

local GENERATOR = { name = "Generator", x = -75, z = 95 }
local ZONE_SIZE = Vector3.new(24, 16, 24)

-- Places de bois en deux anneaux autour du chalet, et écart entre deux places.
local WOOD = {
	rings = { { nearest = 55, farthest = 82 }, { nearest = 95, farthest = 130 } },
	gap = 26,
}

-- Chemins de la porte la plus proche jusqu'à `x`, `z`. `bends` : nombre de virages.
local TRAILS = {
	{ name = "Generator", x = -75, z = 95, bends = 3, width = 13 },
	{ name = "NorthEast", x = 95, z = 90, bends = 4, width = -13 },
	{ name = "North", x = 10, z = 125, bends = 3, width = 12 },
	{ name = "West", x = -125, z = -20, bends = 4, width = -12 },
	{ name = "SouthWest", x = -60, z = -115, bends = 3, width = 13 },
	{ name = "SouthEast", x = 65, z = -115, bends = 3, width = -13 },
	{ name = "East", x = 125, z = -25, bends = 4, width = 12 },
}

local TREES_INSIDE = 130
local TREES_OUTSIDE = 90
-- Assez d'écart pour qu'un joueur passe toujours entre deux troncs.
local TREE_SPACING = 10
-- Jeunes sapins, bas et sans troncs : on les traverse, et ils cachent ce qui est derrière.
local BUSHES = 90
local BUSH_SPACING = 7

local COLORS = {
	snow = Color3.fromRGB(235, 240, 250),
	-- Plus sombre que le sol : en pente, le toit reçoit le soleil de face.
	roof = Color3.fromRGB(196, 205, 222),
	path = Color3.fromRGB(196, 204, 220),
	wood = Color3.fromRGB(110, 75, 45),
	darkWood = Color3.fromRGB(78, 52, 33),
	stone = Color3.fromRGB(105, 105, 112),
	window = Color3.fromRGB(255, 196, 110),
	needles = Color3.fromRGB(38, 70, 58),
	rug = Color3.fromRGB(150, 45, 45),
	metal = Color3.fromRGB(150, 50, 40),
	board = Color3.fromRGB(20, 30, 45),
	skin = Color3.fromRGB(234, 184, 146),
	trousers = Color3.fromRGB(58, 66, 92),
	blue = Color3.fromRGB(60, 120, 200),
	green = Color3.fromRGB(70, 140, 80),
	ice = Color3.fromHex(Config.body.iceColor),
	eyes = Color3.fromRGB(255, 50, 40),
	paper = Color3.fromRGB(245, 245, 240),
}

-- Hasard fait maison : la même carte sort à chaque fois, sur tous les ordinateurs.
local seed = 20261231
local function random(low, high)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return low + (high - low) * seed / 2147483648
end

local function round(value)
	return math.round(value * 100) / 100
end

local function group(className, name, parent)
	local item = Instance.new(className)
	item.Name = name
	item.Parent = parent
	return item
end

local function part(parent, name, size, cframe, color, material, className)
	local item = Instance.new(className or "Part")
	item.Name = name
	item.Anchored = true
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Size = size
	item.CFrame = cframe
	item.Color = color
	item.Material = material or Enum.Material.SmoothPlastic
	item.Parent = parent
	return item
end

-- Décor que l'on traverse.
local function ghost(item)
	item.CanCollide = false
	item.CanTouch = false
	return item
end

local function invisible(item)
	item.Transparency = 1
	item.CanQuery = false
	item.CastShadow = false
	return item
end

-- Lumière chaude. Sans ombres, elle traverserait les murs et le toit.
local function addLight(parent)
	local light = Instance.new("PointLight")
	light.Color = COLORS.window
	light.Shadows = true
	light.Parent = parent
	return light
end

local map = Instance.new("Folder")
map.Name = "Map"

-- Invite tactile. Le joueur voit le texte dans sa langue (PromptController).
local function addPrompt(parent, name, holdSeconds)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.HoldDuration = holdSeconds
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
end

-- Un seul est actif à la fois : celui du salon entre deux parties, celui du chalet pendant.
local function addSpawnPoint(parent, cframe, isEnabled)
	local spawnPoint = part(
		parent,
		"SpawnPoint",
		Vector3.new(18, 0.2, 14),
		cframe,
		COLORS.rug,
		Enum.Material.Fabric,
		"SpawnLocation"
	)
	-- Pas de bulle de protection à l'apparition.
	spawnPoint.Duration = 0
	spawnPoint.Neutral = true
	spawnPoint.Enabled = isEnabled
end

local function buildGround()
	local size = (HALF_MAP + GROUND_MARGIN) * 2
	part(
		map,
		"Ground",
		Vector3.new(size, 4, size),
		CFrame.new(0, -2, 0),
		COLORS.snow,
		Enum.Material.Snow
	)

	local borders = group("Folder", "Borders", map)
	local length = HALF_MAP * 2 + 4
	for name, position in
		{
			North = Vector3.new(0, 0, -1),
			South = Vector3.new(0, 0, 1),
			East = Vector3.new(1, 0, 0),
			West = Vector3.new(-1, 0, 0),
		}
	do
		local size3 = if position.X == 0
			then Vector3.new(length, 100, 4)
			else Vector3.new(4, 100, length)
		local offset = position * (HALF_MAP + 2)
		local border = part(borders, name, size3, CFrame.new(offset.X, 50, offset.Z), COLORS.snow)
		invisible(border)
	end
end

local function buildChalet()
	local chalet = group("Folder", "Chalet", map)
	local planks = Enum.Material.WoodPlanks
	local halfX, halfZ = INSIDE.X / 2, INSIDE.Z / 2
	local top = FLOOR_TOP + INSIDE.Y
	local middle = FLOOR_TOP + INSIDE.Y / 2

	part(
		chalet,
		"Floor",
		Vector3.new(INSIDE.X + WALL * 2, FLOOR_TOP, INSIDE.Z + WALL * 2),
		CFrame.new(0, FLOOR_TOP / 2, 0),
		COLORS.darkWood,
		planks
	)

	-- Murs de l'avant et de l'arrière, avec une porte au milieu de chacun.
	local sideWidth = halfX + WALL - DOOR.width / 2
	for side, z in { Front = halfZ + WALL / 2, Back = -halfZ - WALL / 2 } do
		for direction, name in { [-1] = "Left", [1] = "Right" } do
			local x = direction * (DOOR.width / 2 + sideWidth / 2)
			part(
				chalet,
				`{side}{name}`,
				Vector3.new(sideWidth, INSIDE.Y, WALL),
				CFrame.new(x, middle, z),
				COLORS.wood,
				planks
			)
			-- Fenêtre allumée des deux côtés du mur.
			ghost(
				part(
					chalet,
					"Window",
					Vector3.new(6, 5, WALL + 0.3),
					CFrame.new(x, FLOOR_TOP + 7, z),
					COLORS.window,
					Enum.Material.Neon
				)
			)
		end
		part(
			chalet,
			`{side}Lintel`,
			Vector3.new(DOOR.width, INSIDE.Y - DOOR.height, WALL),
			CFrame.new(0, (FLOOR_TOP + DOOR.height + top) / 2, z),
			COLORS.wood,
			planks
		)
	end

	-- Murs des côtés, avec le triangle qui rejoint le toit.
	local roofRise = 11
	for direction, side in { [-1] = "Left", [1] = "Right" } do
		local x = direction * (halfX + WALL / 2)
		part(
			chalet,
			`{side}Wall`,
			Vector3.new(WALL, INSIDE.Y, INSIDE.Z),
			CFrame.new(x, middle, 0),
			COLORS.wood,
			planks
		)
		local gableSize = Vector3.new(WALL, roofRise, halfZ + WALL)
		for turn, z in { [0] = -(halfZ + WALL) / 2, [math.pi] = (halfZ + WALL) / 2 } do
			part(
				chalet,
				`{side}Gable`,
				gableSize,
				CFrame.new(x, top + roofRise / 2, z) * CFrame.Angles(0, turn, 0),
				COLORS.wood,
				planks,
				"WedgePart"
			)
		end
	end

	-- Deux pans de toit enneigés, qui dépassent un peu.
	local run = halfZ + WALL
	local angle = math.atan2(roofRise, run)
	local slope = math.sqrt(run * run + roofRise * roofRise) + 4
	for _, direction in { -1, 1 } do
		-- Le milieu du pan, décalé vers le bas de la pente à cause du débord.
		local along = slope / 2
		local z = direction * along * math.cos(angle)
		local y = top + roofRise - along * math.sin(angle) + 0.6
		part(
			chalet,
			"Roof",
			Vector3.new(INSIDE.X + 8, 1, slope),
			CFrame.new(0, y, z) * CFrame.Angles(direction * angle, 0, 0),
			COLORS.roof,
			Enum.Material.Snow
		)
	end

	-- Cheminée contre le mur de gauche. Le feu brûlera à la place de FirePoint.
	local hearthX = -halfX + 2.5
	local chimneyHeight = INSIDE.Y + roofRise - 2
	part(
		chalet,
		"Hearth",
		Vector3.new(5, 0.6, 9),
		CFrame.new(hearthX, FLOOR_TOP + 0.3, 0),
		COLORS.stone,
		Enum.Material.Slate
	)
	part(
		chalet,
		"Chimney",
		Vector3.new(3, chimneyHeight, 7),
		CFrame.new(-halfX + 1.5, FLOOR_TOP + 6 + chimneyHeight / 2, 0),
		COLORS.stone,
		Enum.Material.Slate
	)
	local firePoint = invisible(
		ghost(
			part(
				chalet,
				"FirePoint",
				Vector3.new(3, 2, 5),
				CFrame.new(hearthX, FLOOR_TOP + 1.6, 0),
				COLORS.window
			)
		)
	)
	addPrompt(firePoint, "FeedFire", Config.tasks.holdSeconds)
	Instance.new("Fire").Parent = firePoint
	addLight(firePoint).Name = "Glow"

	-- Deux lampes suspendues éclairent toute la pièce.
	for _, x in { -11, 11 } do
		local lamp = ghost(
			part(
				chalet,
				"Lamp",
				Vector3.new(2, 1, 2),
				CFrame.new(x, top - 1, 0),
				COLORS.window,
				Enum.Material.Neon
			)
		)
		lamp.CastShadow = false
		local light = addLight(lamp)
		light.Range = 34
		light.Brightness = 1.2
	end

	addSpawnPoint(chalet, CFrame.new(4, FLOOR_TOP + 0.1, 0), false)
end

-- Petit personnage de cubes, les pieds en `at`, tourné vers l'avant.
local function addDummy(parent, at, scale, look)
	local function add(name, size, place, color, material)
		ghost(
			part(
				parent,
				name,
				size * scale,
				at * CFrame.new(place * scale),
				color,
				material or Enum.Material.SmoothPlastic
			)
		)
	end
	for _, side in { -1, 1 } do
		add("Leg", Vector3.new(0.96, 2, 1), Vector3.new(side * 0.5, 1, 0), COLORS.trousers)
		add("Arm", Vector3.new(0.96, 2, 1), Vector3.new(side * 1.5, 3, 0), look.shirt)
		if look.isClone then
			local eye = Vector3.new(side * 0.28, 4.7, -0.62)
			add("Eye", Vector3.new(0.24, 0.24, 0.1), eye, COLORS.eyes, Enum.Material.Neon)
		end
	end
	add("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), look.shirt)
	add("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.62, 0), COLORS.skin)
	if look.isFrozen then
		add(
			"Ice",
			Vector3.new(4.6, 5.9, 2.4),
			Vector3.new(0, 2.95, 0),
			COLORS.ice,
			Enum.Material.Ice
		)
		parent:FindFirstChild("Ice").Transparency = Config.body.iceTransparency
	end
end

local function addCampfire(parent, at)
	for _, turn in { 0.5, -0.5 } do
		local log = ghost(
			part(
				parent,
				"Log",
				Vector3.new(2.4, 0.5, 0.5),
				at * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, turn, 0),
				COLORS.darkWood,
				Enum.Material.Wood
			)
		)
		log.Shape = Enum.PartType.Cylinder
	end
	local embers = ghost(
		part(
			parent,
			"Embers",
			Vector3.new(0.8, 0.3, 0.8),
			at * CFrame.new(0, 0.6, 0),
			COLORS.window,
			Enum.Material.Neon
		)
	)
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 3
	fire.Parent = embers
end

-- Une scène par règle, posée sous son panneau. `at` est le milieu du socle.
local SCENES = {
	Goal = function(scene, at)
		addCampfire(scene, at * CFrame.new(-1.8, 0, 0))
		for index, place in { { -0.35, 0.3 }, { 0.35, 0.3 }, { 0, 0.9 } } do
			local log = ghost(
				part(
					scene,
					`Wood{index}`,
					Vector3.new(2.6, 0.65, 0.65),
					at * CFrame.new(2, place[2], place[1]),
					COLORS.wood,
					Enum.Material.Wood
				)
			)
			log.Shape = Enum.PartType.Cylinder
		end
	end,
	Danger = function(scene, at)
		addDummy(scene, at, 0.52, { shirt = COLORS.blue, isFrozen = true })
	end,
	Clone = function(scene, at)
		addDummy(scene, at * CFrame.new(1.6, 0, 0), 0.52, { shirt = COLORS.blue })
		addDummy(scene, at * CFrame.new(-1.6, 0, 0), 0.52, { shirt = COLORS.blue, isClone = true })
	end,
	Vote = function(scene, at)
		local function add(name, size, place, color, material)
			ghost(part(scene, name, size, at * place, color, material))
		end
		add("Box", Vector3.new(2.6, 2, 1.6), CFrame.new(0, 1, 0), COLORS.wood, Enum.Material.Wood)
		add("Slot", Vector3.new(1.6, 0.04, 0.3), CFrame.new(0, 2.01, 0), COLORS.darkWood)
		local tilt = CFrame.new(0.1, 2.4, 0) * CFrame.Angles(0, 0, 0.15)
		add("Ballot", Vector3.new(1.2, 1, 0.06), tilt, COLORS.paper)
	end,
	Win = function(scene, at)
		for index, shirt in { COLORS.blue, COLORS.green, COLORS.rug } do
			addDummy(scene, at * CFrame.new(5.4 - index * 1.8, 0, 0), 0.4, { shirt = shirt })
		end
		addDummy(scene, at * CFrame.new(-2.8, 0, 0), 0.4, { shirt = COLORS.blue, isClone = true })
	end,
	-- Podium : le premier au milieu, le deuxième à sa droite, le troisième à sa gauche.
	Ranking = function(scene, at)
		local steps = { { 0, 1.5, "rug" }, { -2.4, 1, "blue" }, { 2.4, 0.5, "green" } }
		for index, step in steps do
			local x, height, shirt = step[1], step[2], COLORS[step[3]]
			ghost(
				part(
					scene,
					`Step{index}`,
					Vector3.new(2.3, height, 2),
					at * CFrame.new(x, height / 2, 0),
					COLORS.wood,
					Enum.Material.Wood
				)
			)
			addDummy(scene, at * CFrame.new(x, height, 0), 0.4, { shirt = shirt })
		end
	end,
}

local function buildSalon()
	local salon = group("Folder", "Salon", map)
	local boards = group("Folder", "Boards", salon)
	local planks = Enum.Material.WoodPlanks
	local size, floor = SALON.size, SALON.floor
	local halfX, halfZ = size.X / 2, size.Z / 2
	local width, depth = size.X + WALL * 2, size.Z + WALL * 2
	local middle = floor + size.Y / 2

	local function add(name, boxSize, place, color, material)
		return part(salon, name, boxSize, CFrame.new(place), color, material)
	end
	add(
		"Floor",
		Vector3.new(width, 1, depth),
		Vector3.new(0, floor - 0.5, 0),
		COLORS.darkWood,
		planks
	)
	add(
		"Ceiling",
		Vector3.new(width, 1, depth),
		Vector3.new(0, floor + size.Y + 0.5, 0),
		COLORS.darkWood,
		planks
	)
	for _, side in { -1, 1 } do
		add(
			"Wall",
			Vector3.new(width, size.Y, WALL),
			Vector3.new(0, middle, side * (halfZ + WALL / 2)),
			COLORS.wood,
			planks
		)
		add(
			"Wall",
			Vector3.new(WALL, size.Y, size.Z),
			Vector3.new(side * (halfX + WALL / 2), middle, 0),
			COLORS.wood,
			planks
		)
		-- Mur de derrière : une porte fermée entre deux fenêtres.
		ghost(
			add(
				"Window",
				Vector3.new(6, 5, 0.3),
				Vector3.new(side * 13, floor + 6.5, halfZ),
				COLORS.window,
				Enum.Material.Neon
			)
		)
		local lamp = ghost(
			add(
				"Lamp",
				Vector3.new(2, 1, 2),
				Vector3.new(side * 11, floor + size.Y - 1, 2),
				COLORS.window,
				Enum.Material.Neon
			)
		)
		lamp.CastShadow = false
		local light = addLight(lamp)
		light.Range = 34
		light.Brightness = 1.2
	end
	ghost(
		add(
			"Door",
			Vector3.new(7, 9, 0.3),
			Vector3.new(0, floor + 4.5, halfZ),
			COLORS.darkWood,
			planks
		)
	)
	addSpawnPoint(salon, CFrame.new(0, floor + 0.1, 5), true)

	-- Les règles, de gauche à droite quand on entre : un panneau à gauche, trois en face, un à droite.
	-- Le classement est à gauche aussi, plus près de l'entrée.
	-- L'avant de chaque place regarde la pièce.
	local function facing(x, z, turn)
		return CFrame.new(x, floor, z) * CFrame.Angles(0, turn, 0)
	end
	local places = {
		Goal = facing(-halfX, -7, -math.pi / 2),
		Danger = facing(-14, -halfZ, math.pi),
		Clone = facing(0, -halfZ, math.pi),
		Vote = facing(14, -halfZ, math.pi),
		Win = facing(halfX, -7, math.pi / 2),
		Ranking = facing(-halfX, 6.5, -math.pi / 2),
	}
	for _, name in { "Goal", "Danger", "Clone", "Vote", "Win", "Ranking" } do
		local at = places[name]
		-- Le texte vient de l'appareil du joueur, dans sa langue (SalonBoard).
		ghost(part(boards, name, BOARD, at * CFrame.new(0, 8.2, -BOARD.Z / 2), COLORS.board))
		local scene = group("Model", `{name}Scene`, salon)
		part(
			scene,
			"Base",
			Vector3.new(9, 0.8, 3),
			at * CFrame.new(0, 0.4, -2.5),
			COLORS.snow,
			Enum.Material.Snow
		)
		SCENES[name](scene, at * CFrame.new(0, 0.8, -2.5))
	end
end

local function getFlatDistance(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Vrai si rien ne se trouve à moins de `spacing` studs parmi `others`.
local function isApart(place, others, spacing)
	for _, other in others do
		if getFlatDistance(place, other) < spacing then
			return false
		end
	end
	return true
end

-- Places de bois tout autour du chalet : autant de chaque côté, et jamais deux côte à côte.
local function pickWoodPlaces()
	local places = {}
	local slice = #WOOD.rings * 2 * math.pi / Config.wood.places
	for index = 1, Config.wood.places do
		local ring = WOOD.rings[index % #WOOD.rings + 1]
		for try = 1, 1000 do
			local angle = ((index - 1) // #WOOD.rings + random(0, 1)) * slice
			local distance = random(ring.nearest, ring.farthest)
			local place = {
				name = `Wood{index}`,
				x = round(distance * math.cos(angle)),
				z = round(distance * math.sin(angle)),
				turn = random(0, math.pi),
			}
			if
				getFlatDistance(place, GENERATOR) >= WOOD.gap
				and isApart(place, places, WOOD.gap)
			then
				table.insert(places, place)
				break
			end
			assert(try < 1000, "pas assez de place pour le bois")
		end
	end
	return places
end

-- Points d'un chemin qui serpente, tous les 9 studs environ. Il sort d'abord tout droit de la porte.
local function getTrailPoints(trail)
	local door = { x = 0, z = math.sign(trail.z) * (INSIDE.Z / 2 + WALL + 2) }
	local from = { x = 0, z = math.sign(trail.z) * (INSIDE.Z / 2 + WALL + 12) }
	local dx, dz = trail.x - from.x, trail.z - from.z
	local length = math.sqrt(dx * dx + dz * dz)
	local count = math.ceil(length / 9)
	local points = { door }
	for index = 0, count do
		local share = index / count
		local side = trail.width * math.sin(share * trail.bends * math.pi) * math.min(1, share * 3)
		table.insert(points, {
			x = from.x + dx * share - dz / length * side,
			z = from.z + dz * share + dx / length * side,
		})
	end
	return points
end

local woodPlaces = pickWoodPlaces()
local trailPoints = {}
for _, trail in TRAILS do
	trailPoints[trail.name] = getTrailPoints(trail)
end

-- Autant de bûches que de joueurs servis, et une lanterne qui se voit dans la tempête.
local function buildWoodPile(place, parent)
	local pile = group("Model", place.name, parent)
	local at = CFrame.new(place.x, 0, place.z) * CFrame.Angles(0, place.turn, 0)
	for index = 1, Config.wood.logsPerPile do
		local log = part(
			pile,
			`Log{index}`,
			Vector3.new(7, 2.2, 2.2),
			at * CFrame.new(0, 1.1, (index - 1) * 2.4) * CFrame.Angles(0, (index - 1) * 0.12, 0),
			COLORS.darkWood,
			Enum.Material.Wood
		)
		log.Shape = Enum.PartType.Cylinder
	end
	local post = CFrame.new(0, 0, -2.4)
	part(
		pile,
		"Post",
		Vector3.new(0.5, 4.6, 0.5),
		at * post * CFrame.new(0, 2.3, 0),
		COLORS.wood,
		Enum.Material.Wood
	)
	local lantern = ghost(
		part(
			pile,
			"Lantern",
			Vector3.new(1.1, 1.4, 1.1),
			at * post * CFrame.new(0, 5.2, 0),
			COLORS.window,
			Enum.Material.Neon
		)
	)
	lantern.CastShadow = false
	addPrompt(lantern, "TakeWood", Config.tasks.holdSeconds)
end

local function buildGenerator(zone, parent)
	local generator = group("Model", zone.name, parent)
	local at = CFrame.new(zone.x, 0, zone.z)
	part(
		generator,
		"Base",
		Vector3.new(10, 1, 7),
		at * CFrame.new(0, 0.5, 0),
		COLORS.stone,
		Enum.Material.Concrete
	)
	local engine = part(
		generator,
		"Engine",
		Vector3.new(8, 5, 5),
		at * CFrame.new(0, 3.5, 0),
		COLORS.metal,
		Enum.Material.Metal
	)
	addPrompt(engine, "RepairGenerator", Config.generator.repairSeconds)
	local smoke = Instance.new("Smoke")
	smoke.Enabled = false
	smoke.Color = COLORS.darkWood
	smoke.Parent = engine
	part(
		generator,
		"Exhaust",
		Vector3.new(1, 4, 1),
		at * CFrame.new(3, 8, 0),
		COLORS.stone,
		Enum.Material.Metal
	)
end

local function buildZones()
	local zones = group("Folder", "Zones", map)
	local props = group("Folder", "Props", map)
	local paths = group("Folder", "Paths", map)

	-- Volume qui dit si un joueur est dedans, murs et portes compris.
	local inside = part(
		zones,
		"ChaletInside",
		Vector3.new(INSIDE.X + WALL * 2, INSIDE.Y + 12, INSIDE.Z + WALL * 2),
		CFrame.new(0, FLOOR_TOP + (INSIDE.Y + 12) / 2, 0),
		COLORS.window
	)
	invisible(ghost(inside))
	local salonInside = part(
		zones,
		"SalonInside",
		SALON.size + Vector3.new(WALL, 1, WALL) * 2,
		CFrame.new(0, SALON.floor + SALON.size.Y / 2, 0),
		COLORS.window
	)
	invisible(ghost(salonInside))

	buildGenerator(GENERATOR, props)
	for _, place in woodPlaces do
		buildWoodPile(place, props)
	end
	for _, place in { GENERATOR, table.unpack(woodPlaces) } do
		local middle = CFrame.new(place.x, ZONE_SIZE.Y / 2, place.z)
		invisible(ghost(part(zones, place.name, ZONE_SIZE, middle, COLORS.window)))
	end

	-- Chemins tassés dans la neige, en petits morceaux droits qui se recouvrent.
	for order, trail in TRAILS do
		local path = group("Model", trail.name, paths)
		local points = trailPoints[trail.name]
		for index = 1, #points - 1 do
			-- Hauteurs différentes : deux morceaux qui se croisent ne scintillent pas.
			local height = order * 0.03 + index % 2 * 0.015
			local from = Vector3.new(points[index].x, height, points[index].z)
			local to = Vector3.new(points[index + 1].x, height, points[index + 1].z)
			local length = (to - from).Magnitude
			local piece = part(
				path,
				"Piece",
				Vector3.new(5, 0.1, length + 2.5),
				CFrame.lookAt(from:Lerp(to, 0.5), to),
				COLORS.path,
				Enum.Material.Snow
			)
			ghost(piece).CastShadow = false
		end
	end
end

local function distanceToSegment(place, from, to)
	local dx, dz = to.x - from.x, to.z - from.z
	local share = ((place.x - from.x) * dx + (place.z - from.z) * dz) / (dx * dx + dz * dz)
	share = math.clamp(share, 0, 1)
	return getFlatDistance(place, { x = from.x + dx * share, z = from.z + dz * share })
end

local function isOnTrail(place)
	for _, points in trailPoints do
		for index = 1, #points - 1 do
			if distanceToSegment(place, points[index], points[index + 1]) < 5 then
				return true
			end
		end
	end
	return false
end

local function isFree(place)
	local x, z = place.x, place.z
	if math.abs(x) < INSIDE.X / 2 + 14 and math.abs(z) < INSIDE.Z / 2 + 14 then
		return false
	end
	-- Aucun arbre collé au bord : un joueur s'y coincerait.
	if math.abs(math.max(math.abs(x), math.abs(z)) - HALF_MAP) < 8 then
		return false
	end
	local clearing = ZONE_SIZE.X / 2 + 4
	if math.max(math.abs(x - GENERATOR.x), math.abs(z - GENERATOR.z)) < clearing then
		return false
	end
	-- Petite clairière : un rôdeur peut y apparaître sans se coincer dans un tronc.
	return isApart(place, woodPlaces, 12) and not isOnTrail(place)
end

local function buildTree(parent, x, z)
	local tree = group("Model", "Tree", parent)
	local scale = random(0.8, 1.35)
	local at = CFrame.new(round(x), 0, round(z)) * CFrame.Angles(0, random(0, math.pi), 0)
	local trunk = part(
		tree,
		"Trunk",
		Vector3.new(8 * scale, 2 * scale, 2 * scale),
		at * CFrame.new(0, 4 * scale, 0) * CFrame.Angles(0, 0, math.pi / 2),
		COLORS.darkWood,
		Enum.Material.Wood
	)
	trunk.Shape = Enum.PartType.Cylinder

	for index, layer in { { 9, 8 }, { 6.5, 12 }, { 4, 16 } } do
		local width = layer[1] * scale
		ghost(
			part(
				tree,
				"Needles",
				Vector3.new(width, 4 * scale, width),
				at * CFrame.new(0, layer[2] * scale, 0) * CFrame.Angles(0, index * math.pi / 5, 0),
				if index == 3 then COLORS.snow else COLORS.needles,
				Enum.Material.Snow
			)
		)
	end
end

local function buildBush(parent, x, z)
	local bush = group("Model", "Bush", parent)
	local scale = random(0.9, 1.3)
	local at = CFrame.new(round(x), 0, round(z)) * CFrame.Angles(0, random(0, math.pi), 0)
	for index, layer in { { 5.5, 1.6 }, { 3.4, 4.4 } } do
		local size = Vector3.new(layer[1], 3, layer[1]) * scale
		local place = at
			* CFrame.new(0, layer[2] * scale, 0)
			* CFrame.Angles(0, index * math.pi / 5, 0)
		local color = if index == 2 then COLORS.snow else COLORS.needles
		ghost(part(bush, "Needles", size, place, color, Enum.Material.Snow))
	end
end

local function buildForest()
	local forest = group("Folder", "Forest", map)
	local trees = {}
	local edge = HALF_MAP + GROUND_MARGIN - 8
	local wanted = { inside = TREES_INSIDE, outside = TREES_OUTSIDE }
	for _ = 1, 20000 do
		local place = { x = random(-edge, edge), z = random(-edge, edge) }
		local isInside = math.max(math.abs(place.x), math.abs(place.z)) < HALF_MAP
		local where = if isInside then "inside" else "outside"
		if wanted[where] > 0 and isFree(place) and isApart(place, trees, TREE_SPACING) then
			wanted[where] -= 1
			table.insert(trees, place)
			buildTree(forest, place.x, place.z)
		end
	end
	assert(wanted.inside == 0 and wanted.outside == 0, "pas assez de place pour les arbres")

	local bushes = {}
	for _ = 1, 20000 do
		local place = { x = random(-HALF_MAP, HALF_MAP), z = random(-HALF_MAP, HALF_MAP) }
		if
			#bushes < BUSHES
			and isFree(place)
			and isApart(place, trees, 5)
			and isApart(place, bushes, BUSH_SPACING)
		then
			table.insert(bushes, place)
			buildBush(forest, place.x, place.z)
		end
	end
	assert(#bushes == BUSHES, "pas assez de place pour les jeunes sapins")
end

buildGround()
buildChalet()
buildSalon()
buildZones()
buildForest()

fs.writeFile("assets/Map.rbxmx", roblox.serializeModel({ map }, true))
print(`Carte écrite dans assets/Map.rbxmx : {#map:GetDescendants()} objets`)
