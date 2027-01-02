local Config = require("../src/shared/Config")
local OutfitPen = require("../src/shared/Outfit/OutfitPen")
local Outfits = require("../src/shared/Outfit/Outfits")

local function isHex(color)
	return string.match(color, "^%x%x%x%x%x%x$") ~= nil
end

-- Couleur vue à travers le givre et la glace, de 0 à 1.
local function seeFrozen(color)
	local channels = {}
	for index = 1, 3 do
		local own = tonumber(string.sub(color, index * 2 - 1, index * 2), 16) / 255
		local ice = tonumber(string.sub(Config.body.iceColor, index * 2 - 1, index * 2), 16) / 255
		for _, transparency in { Config.body.frostTransparency, Config.body.iceTransparency } do
			own = own * transparency + ice * (1 - transparency)
		end
		channels[index] = own
	end
	return channels
end

-- Part de lumière renvoyée, de 0 à 1.
local function getBrightness(color)
	local brightness = 0
	for index, weight in { 0.2126, 0.7152, 0.0722 } do
		local channel = tonumber(string.sub(color, index * 2 - 1, index * 2), 16) / 255
		brightness += weight * (if channel <= 0.04045
			then channel / 12.92
			else ((channel + 0.055) / 1.055) ^ 2.4)
	end
	return brightness
end

-- Tourne un point dans l'autre sens que `CFrame.Angles(x, y, z)` : il passe du corps à la forme.
local function turnBack(piece, x, y, z)
	local a, b, c = math.rad(piece.turn.x), math.rad(piece.turn.y), math.rad(piece.turn.z)
	y, z = y * math.cos(a) + z * math.sin(a), z * math.cos(a) - y * math.sin(a)
	x, z = x * math.cos(b) - z * math.sin(b), z * math.cos(b) + x * math.sin(b)
	x, y = x * math.cos(c) + y * math.sin(c), y * math.cos(c) - x * math.sin(c)
	return { x, y, z }
end

-- Distance parcourue par un regard avant de toucher la forme. nil s'il passe à côté.
local function look(piece, origin, direction)
	local from, step = {}, {}
	for index, axis in { "x", "y", "z" } do
		from[index] = origin[index] / (piece.size[axis] / 2)
		step[index] = direction[index] / (piece.size[axis] / 2)
	end
	-- Une boule est ronde sur trois axes, un cylindre sur deux, le reste est une boîte.
	local round = if piece.shape == "ball"
		then { 1, 2, 3 }
		elseif piece.shape == "cylinder" then { 1, 3 }
		else {}
	local near, far = -math.huge, math.huge
	if #round > 0 then
		local a, b, c = 0, 0, -1
		for _, index in round do
			a += step[index] ^ 2
			b += from[index] * step[index]
			c += from[index] ^ 2
		end
		local inside = b * b - a * c
		if inside < 0 then
			return nil
		end
		near, far = (-b - math.sqrt(inside)) / a, (-b + math.sqrt(inside)) / a
	end
	for index = 1, 3 do
		if not table.find(round, index) then
			local first, last = (-1 - from[index]) / step[index], (1 - from[index]) / step[index]
			near, far = math.max(near, math.min(first, last)), math.min(far, math.max(first, last))
		end
	end
	return if near <= far then near else nil
end

local STEP = 0.1
-- Un regard tout droit ne doit être parallèle à aucune face : la division serait impossible.
local TILT = 1e-6

-- Couleur visible à chaque point d'une vue de face (`side` = -1) ou de dos (`side` = 1), la tête de
-- l'avatar comprise. `visit` reçoit le point, cette couleur et si elle brille.
local function forEachVisible(outfit, side, visit)
	local shapes = {}
	local head = { limb = "Head", shape = "block", color = "head" }
	head.size, head.at = { x = 1.2, y = 1.2, z = 1.2 }, { x = 0, y = 0, z = 0 }
	head.turn = head.at
	for _, piece in { head, table.unpack(outfit.pieces) } do
		-- Un objet tenu bouge avec le bras : il ne doit pas compter.
		if piece.isHeld then
			continue
		end
		local middle = OutfitPen.body[piece.limb].at
		table.insert(shapes, {
			piece = piece,
			x = middle.x + piece.at.x,
			y = middle.y + piece.at.y,
			z = middle.z + piece.at.z,
			reach = math.sqrt(piece.size.x ^ 2 + piece.size.y ^ 2 + piece.size.z ^ 2) / 2,
			direction = turnBack(piece, TILT, TILT, -side),
		})
	end
	for x = -2.55, 2.55, STEP do
		for y = 0.05, 7, STEP do
			local nearest, color, isGlowing = math.huge, nil, false
			for _, shape in shapes do
				local dx, dy = x - shape.x, y - shape.y
				if dx * dx + dy * dy <= shape.reach ^ 2 then
					local origin = turnBack(shape.piece, dx, dy, side * 10 - shape.z)
					local distance = look(shape.piece, origin, shape.direction)
					if distance and distance < nearest then
						nearest, color = distance, shape.piece.color
						isGlowing = shape.piece.material == "Neon"
					end
				end
			end
			if color then
				visit(x, y, color, isGlowing)
			end
		end
	end
end

local everyOutfit = table.clone(Outfits.shop)
table.insert(everyOutfit, Outfits.lumberjack)
-- Avec le corps des rôdeurs, qui n'est pas une tenue de joueur.
local everyLook = table.clone(everyOutfit)
table.insert(everyLook, Outfits.prowler)

-- 8 joueurs et leurs corps gelés, sur un téléphone.
local MAX_PIECES = 350
-- Un rôdeur remplace un joueur habillé, et il y en a peu à la fois.
local MAX_PROWLER_PIECES = 440

return {
	["chaque forme est posée sur un membre qui existe, avec une vraie couleur"] = function()
		for _, outfit in everyLook do
			local isProwler = outfit == Outfits.prowler
			for _, piece in outfit.pieces do
				local color = piece.color
				assert(OutfitPen.body[piece.limb], `{outfit.id} : {piece.limb}`)
				local isNamed = color == "player" or color == "playerShade" or color == "skin"
				assert(isNamed or isHex(color), color)
				-- Roblox ne sait pas aplatir un cylindre.
				assert(piece.shape ~= "cylinder" or piece.size.x == piece.size.z, outfit.id)
				local middle = OutfitPen.body[piece.limb].at
				-- Un arc tendu en travers du corps dépasse plus qu'un bâton.
				local reach = if isProwler and piece.isHeld then 4 else 2.5
				assert(
					math.abs(middle.x + piece.at.x) < reach,
					`{outfit.id} : une forme est loin du corps`
				)
			end
			local most = if isProwler then MAX_PROWLER_PIECES else MAX_PIECES
			assert(#outfit.pieces <= most, `{outfit.id} : {#outfit.pieces} formes, c'est trop`)
		end
	end,

	["chaque forme a un nom, une matière et un effet connus"] = function()
		local materials = { SmoothPlastic = true, Neon = true, Metal = true, Leather = true }
		local known = { magic = true, snow = true, mist = true }
		for _, outfit in everyLook do
			local effects = 0
			for _, piece in outfit.pieces do
				assert(#piece.name > 0 and materials[piece.material], `{outfit.id} : {piece.name}`)
				if piece.effect then
					assert(known[piece.effect], piece.effect)
					effects += 1
				end
			end
			-- Des particules en plus coûtent cher sur un téléphone.
			assert(effects <= 2, `{outfit.id} : {effects} effets`)
		end
	end,

	["une pyramide se ferme en une seule pointe, des deux côtés du corps"] = function()
		local pen = OutfitPen.create()
		local base, turn = { 1.5, 3.4, 0.1 }, { 20, 30, -40 }
		pen.pyramid("UpperArm", "4fc3ee", "2576b4", { 0.6, 1, 0.4 }, base, turn)
		assert(#pen.pieces == 8)
		local expected = OutfitPen.along(base, turn, 0, 1)
		for _, piece in pen.pieces do
			-- Le sommet d'un coin de Roblox est à droite, en haut et devant.
			local middle, size = OutfitPen.body[piece.limb].at, piece.size
			local tip = OutfitPen.along(
				{ middle.x + piece.at.x, middle.y + piece.at.y, middle.z + piece.at.z },
				{ piece.turn.x, piece.turn.y, piece.turn.z },
				size.x / 2,
				size.y / 2,
				-size.z / 2
			)
			local side = if piece.limb == "LeftUpperArm" then -1 else 1
			assert(math.abs(tip[1] * side - expected[1]) < 1e-6, piece.limb)
			assert(math.abs(tip[2] - expected[2]) < 1e-6, piece.limb)
			assert(math.abs(tip[3] - expected[3]) < 1e-6, piece.limb)
		end
	end,

	-- Sous une lampe, un blanc pur devient une tache de lumière : il cache le joueur et sa couleur.
	["aucune couleur n'éblouit sous une lampe"] = function()
		local function check(owner, color)
			assert(
				not isHex(color) or getBrightness(color) <= 0.56,
				`{owner} : {color} est trop clair`
			)
		end
		for _, outfit in everyLook do
			for _, piece in outfit.pieces do
				check(outfit.id, piece.color)
			end
		end
		for _, color in Config.outfit.colors do
			check("joueur", color)
		end
	end,

	["deux joueurs avec la même tenue se distinguent, de face et de dos"] = function()
		for _, outfit in everyOutfit do
			for _, side in { -1, 1 } do
				local area = 0
				forEachVisible(outfit, side, function(_, _, color)
					if color == "player" then
						area += STEP * STEP
					end
				end)
				assert(area >= 0.7, `{outfit.id}, côté {side} : {area} stud² seulement`)
			end
		end
	end,

	["un objet tenu en main se dresse devant le joueur sans traverser le sol"] = function()
		local pen = OutfitPen.create()
		pen.hold(function()
			pen.block("RightHand", "4b3529", { 0.2, 2, 0.2 }, { 0.5, 1, -0.3 })
		end)
		-- Bras pendant : le haut de l'objet pointe devant, et son avant vers le bas.
		local piece = pen.pieces[1]
		assert(piece.at.x == 0.5 and piece.at.y == -0.3 and piece.at.z == -1)
		assert(math.abs(piece.turn.x + 90) < 1e-6 and piece.isHeld)

		-- Bras tendu, la main est à la hauteur de l'épaule.
		local shoulder = 3.76
		for _, outfit in everyLook do
			for _, held in outfit.pieces do
				assert(not held.isHeld or held.at.z < shoulder, outfit.id)
			end
		end
	end,

	["une tenue laisse voir les yeux et l'essentiel du visage"] = function()
		for _, outfit in everyOutfit do
			local face, eyes = { seen = 0, total = 0 }, { seen = 0, total = 0 }
			forEachVisible(outfit, -1, function(x, y, color, isGlowing)
				if math.abs(x) > 0.4 or math.abs(y - 4.6) > 0.4 then
					return
				end
				-- Une barbe peut couvrir le bas du visage, et un nez le milieu, jamais les yeux. Une
				-- tenue peut les remplacer par des yeux lumineux.
				local isEye = math.abs(y - 4.7) < 0.15 and math.abs(x) > 0.1
				for _, zone in if isEye then { face, eyes } else { face } do
					zone.total += 1
					zone.seen += if color == "head" or isGlowing then 1 else 0
				end
			end)
			local faceShare, eyeShare = face.seen / face.total, eyes.seen / eyes.total
			assert(faceShare >= 0.65, `{outfit.id} : visage visible à {faceShare}`)
			assert(eyeShare >= 0.9, `{outfit.id} : yeux visibles à {eyeShare}`)
		end
	end,

	["une barre va exactement d'un point à l'autre"] = function()
		local pen = OutfitPen.create()
		local from, to = { 0.3, 3, -0.4 }, { -0.9, 3.7, -1.1 }
		pen.bar("UpperTorso", "4b3529", 0.1, from, to)
		local piece = pen.pieces[1]
		local middle, turn = OutfitPen.body.UpperTorso.at, piece.turn
		for side, expected in { [-1] = from, [1] = to } do
			local tip = OutfitPen.along(
				{ middle.x + piece.at.x, middle.y + piece.at.y, middle.z + piece.at.z },
				{ turn.x, turn.y, turn.z },
				0,
				side * piece.size.y / 2
			)
			for axis = 1, 3 do
				assert(math.abs(tip[axis] - expected[axis]) < 1e-6, `axe {axis}`)
			end
		end
	end,

	["rien sur un rôdeur ne dit quel joueur c'est"] = function()
		for _, piece in Outfits.prowler.pieces do
			assert(isHex(piece.color), `{piece.name} : {piece.color}`)
		end
		-- Ses yeux remplacent ceux de l'avatar, dont `DarkBody` cache la tête.
		local glowing = 0
		forEachVisible(Outfits.prowler, -1, function(x, y, _, isGlowing)
			if isGlowing and math.abs(x) < 0.5 and math.abs(y - 4.67) < 0.15 then
				glowing += 1
			end
		end)
		assert(glowing >= 4, `{glowing} points lumineux dans les yeux`)
		-- Il n'est pas à vendre.
		assert(Outfits.find("prowler") == Outfits.lumberjack)
	end,

	["une tenue inconnue devient celle de bûcheron"] = function()
		assert(Outfits.find("yeti").id == "yeti")
		assert(Outfits.find("inconnue") == Outfits.lumberjack)
		assert(Outfits.find(nil) == Outfits.lumberjack)
		assert(Outfits.find(Config.shop.free.outfit) == Outfits.lumberjack)
	end,

	["chaque tenue vendue a son pass, et l'inverse"] = function()
		local count = 0
		for name, pass in Config.shop.passes do
			if pass.kind == "outfit" then
				assert(#pass.items == 1 and Outfits.find(pass.items[1]).id == name, name)
				count += 1
			end
		end
		assert(count == #Outfits.shop)
	end,

	["il y a une couleur par joueur"] = function()
		assert(#Config.outfit.colors >= Config.players.max)
		for _, color in Config.outfit.colors do
			assert(isHex(color), color)
		end
	end,

	["deux couleurs restent différentes à travers la glace"] = function()
		local colors = Config.outfit.colors
		for first = 1, #colors do
			for second = first + 1, #colors do
				local a, b = seeFrozen(colors[first]), seeFrozen(colors[second])
				local gap = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
				assert(gap >= 0.12, `{colors[first]} et {colors[second]} se ressemblent : {gap}`)
			end
		end
	end,

	["chaque joueur a la première couleur libre"] = function()
		local worn = { [1] = true, [2] = true, [4] = true }
		local function isWorn(index)
			return worn[index] == true
		end
		assert(Outfits.pickColor(8, isWorn) == 3)
		assert(Outfits.pickColor(2, isWorn) == nil)
	end,
}
