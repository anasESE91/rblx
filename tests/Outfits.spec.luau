local Config = require("../src/shared/Config")
local Outfits = require("../src/shared/Outfit/Outfits")

local LIMBS = {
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

return {
	["chaque bloc est posé sur un membre qui existe, avec une vraie couleur"] = function()
		local outfit = Outfits.lumberjack
		assert(isHex(outfit.legs))
		for _, piece in outfit.pieces do
			assert(LIMBS[piece.limb], piece.limb)
			local isShirt = piece.color == "shirt" or piece.color == "shade"
			assert(isShirt or isHex(piece.color), piece.color)
		end
		-- 8 joueurs et leurs corps gelés, sur un téléphone.
		assert(#outfit.pieces <= 24, `{#outfit.pieces} blocs, c'est trop`)
	end,

	["il y a une couleur de chemise par joueur"] = function()
		assert(#Config.outfit.shirts >= Config.players.max)
		for _, color in Config.outfit.shirts do
			assert(isHex(color), color)
		end
	end,

	["deux chemises restent différentes à travers la glace"] = function()
		local shirts = Config.outfit.shirts
		for first = 1, #shirts do
			for second = first + 1, #shirts do
				local a, b = seeFrozen(shirts[first]), seeFrozen(shirts[second])
				local gap = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
				assert(gap >= 0.12, `{shirts[first]} et {shirts[second]} se ressemblent : {gap}`)
			end
		end
	end,

	["chaque joueur a la première couleur libre"] = function()
		local worn = { [1] = true, [2] = true, [4] = true }
		local function isWorn(index)
			return worn[index] == true
		end
		assert(Outfits.pickShirt(8, isWorn) == 3)
		assert(Outfits.pickShirt(2, isWorn) == nil)
	end,
}
