local Config = require("../src/shared/Config")
local Outfits = require("../src/shared/Outfit/Outfits")

local LIMBS = {
	Head = true,
	UpperTorso = true,
	LowerTorso = true,
}
for _, side in { "Left", "Right" } do
	for _, name in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		LIMBS[side .. name] = true
	end
end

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

-- Les parts visibles de la couleur du joueur, vues de face et de dos, sur le buste et les bras.
local BODY = {
	UpperTorso = { 2, 1.6 },
	LowerTorso = { 2, 0.4 },
	LowerArm = { 1, 1.1 },
	Hand = { 1, 0.3 },
	Head = { 1.2, 1.2 },
}

local function getPlayerArea(outfit, side)
	local area = 0
	for _, piece in outfit.pieces do
		-- Un bloc plus épais que le membre se voit des deux côtés.
		local isSeen = piece.at.z * side + piece.size.z / 2 > 0.5
		local limb = BODY[string.gsub(string.gsub(piece.limb, "^Left", ""), "^Right", "")]
		if piece.color == "player" and isSeen and limb then
			area += limb[1] * piece.size.x * limb[2] * piece.size.y
		end
	end
	return area
end

local everyOutfit = table.clone(Outfits.shop)
table.insert(everyOutfit, Outfits.lumberjack)

return {
	["chaque bloc est posé sur un membre qui existe, avec une vraie couleur"] = function()
		local function isColor(color)
			return color == "player" or color == "playerShade" or isHex(color)
		end
		for _, outfit in everyOutfit do
			assert(isColor(outfit.top) and isColor(outfit.legs), outfit.id)
			for _, piece in outfit.pieces do
				assert(LIMBS[piece.limb], `{outfit.id} : {piece.limb}`)
				assert(isColor(piece.color), `{outfit.id} : {piece.color}`)
			end
			-- 8 joueurs et leurs corps gelés, sur un téléphone.
			assert(#outfit.pieces <= 28, `{outfit.id} : {#outfit.pieces} blocs, c'est trop`)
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
		for _, outfit in everyOutfit do
			check(outfit.id, outfit.top)
			check(outfit.id, outfit.legs)
			for _, piece in outfit.pieces do
				check(outfit.id, piece.color)
			end
		end
		for _, color in Config.outfit.colors do
			check("joueur", color)
		end
	end,

	["deux joueurs avec la même tenue se distinguent, de face et de dos"] = function()
		for _, outfit in Outfits.shop do
			for _, side in { -1, 1 } do
				local area = getPlayerArea(outfit, side)
				assert(area >= 0.7, `{outfit.id}, côté {side} : {area} stud² seulement`)
			end
		end
		assert(Outfits.lumberjack.top == "player")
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
