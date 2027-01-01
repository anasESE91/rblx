--!strict
-- Bonhomme de neige : boules de neige, bras en branches, haut-de-forme et nez en carotte.

local OutfitPen = require("./OutfitPen")

local SNOW = "b4c6da"
local SHADE = "93aac4"
local COAL = "22252e"
local WOOD = "6b4526"
local CARROT = "ee7a18"
local CARROT_SHADE = "c25a0e"
local LEAF = "2f8a48"
local BERRY = "d02828"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Deux boules de neige. Les jambes disparaissent dans celle du bas.
	pen.ball("UpperTorso", SNOW, { 2.1, 1.95, 1.9 }, { 0, 3.3, 0 })
	pen.ball("LowerTorso", SNOW, { 2.6, 2.25, 2.35 }, { 0, 1.9, 0 })
	pen.ball("LowerTorso", SHADE, { 2.3, 0.7, 2.1 }, { 0, 1.1, 0 })
	for _, y in { 3.55, 3.15, 2.75 } do
		pen.ball(
			"UpperTorso",
			COAL,
			{ 0.24, 0.24, 0.14 },
			{ 0, y, -0.93 + math.abs(y - 3.3) * 0.16 }
		)
	end
	pen.ball("LowerTorso", COAL, { 0.26, 0.26, 0.14 }, { 0, 2.1, -1.17 })
	pen.ball("LowerTorso", COAL, { 0.26, 0.26, 0.14 }, { 0, 1.65, -1.15 })

	-- Bras en branches, et moufles à la couleur du joueur.
	pen.ball("UpperArm", SNOW, { 0.8, 0.8, 0.8 }, { 1.2, 3.66, 0 })
	pen.cylinder("UpperArm", WOOD, { 0.3, 0.9 }, { 1.46, 3.26, 0 }, { 0, 0, 8 })
	pen.cylinder("LowerArm", WOOD, { 0.26, 1 }, { 1.52, 2.76, 0 })
	pen.cylinder("LowerArm", WOOD, { 0.13, 0.5 }, { 1.7, 2.98, 0 }, { 0, 0, -40 })
	pen.cylinder("Hand", "playerShade", { 0.66, 0.24 }, { 1.5, 2.34, 0 })
	pen.ball("Hand", "player", { 0.72, 0.78, 0.8 }, { 1.5, 2.02, -0.02 })
	pen.ball("Hand", "player", { 0.3, 0.46, 0.34 }, { 1.24, 2.1, -0.3 }, { 0, 0, 24 })

	-- Bottes en caoutchouc.
	pen.cylinder("UpperLeg", SNOW, { 0.9, 0.9 }, { 0.5, 1.5, 0 })
	pen.cylinder("LowerLeg", COAL, { 0.86, 0.85 }, { 0.54, 0.62, 0 })
	pen.cylinder("LowerLeg", SHADE, { 0.98, 0.18 }, { 0.54, 1, 0 })
	pen.ball("Foot", COAL, { 0.92, 0.6, 1.35 }, { 0.54, 0.24, -0.2 })

	-- Écharpe rayée.
	pen.slab("UpperTorso", "player", { 1.8, 0.44, 1.5 }, { 0, 3.98, 0 })
	pen.ball("UpperTorso", "player", { 0.5, 0.48, 0.4 }, { 0.46, 3.84, -0.82 })
	pen.block("UpperTorso", "player", { 0.42, 1, 0.15 }, { 0.56, 3.35, -0.96 }, { -3, 0, 8 })
	pen.block("UpperTorso", "player", { 0.46, 1.25, 0.15 }, { -0.4, 3.35, 1 }, { 2, 0, -5 })
	for _, y in { 3.42, 3.08 } do
		pen.block(
			"UpperTorso",
			"playerShade",
			{ 0.43, 0.14, 0.17 },
			{ 0.55 + (3.4 - y) * 0.14, y, -0.98 },
			{ -3, 0, 8 }
		)
		pen.block(
			"UpperTorso",
			"playerShade",
			{ 0.47, 0.14, 0.17 },
			{ -0.4 - (3.4 - y) * 0.1, y - 0.1, 1.02 },
			{ 2, 0, -5 }
		)
	end

	-- Tête de neige autour du visage, nez en carotte.
	pen.ball("Head", SNOW, { 1.85, 1.8, 1.7 }, { 0, 4.74, 0.3 })
	pen.ball("Head", SNOW, { 1.72, 1.66, 0.6 }, { 0, 4.6, -0.28 })
	pen.ball("Head", CARROT, { 0.26, 0.26, 0.6 }, { 0, 4.6, -0.74 })
	pen.ball("Head", CARROT_SHADE, { 0.18, 0.18, 0.5 }, { 0, 4.58, -0.98 })

	-- Haut-de-forme un peu penché, avec du houx et de la neige sur le bord.
	pen.cylinder("Head", COAL, { 1.95, 0.12 }, { 0, 5.42, 0.2 }, { 4, 0, -7 })
	pen.cylinder("Head", COAL, { 1.25, 0.95 }, { 0.06, 5.92, 0.24 }, { 4, 0, -7 })
	pen.cylinder("Head", COAL, { 1.36, 0.12 }, { 0.12, 6.4, 0.27 }, { 4, 0, -7 })
	pen.cylinder("Head", "player", { 1.3, 0.28 }, { 0.02, 5.6, 0.21 }, { 4, 0, -7 })
	pen.ball("Head", SNOW, { 0.9, 0.2, 0.6 }, { 0.5, 5.46, 0.6 }, { 4, 0, -7 })
	pen.ball("Head", SNOW, { 0.95, 0.2, 0.85 }, { 0.02, 6.48, 0.3 }, { 4, 0, -7 })
	pen.ball("Head", LEAF, { 0.4, 0.2, 0.12 }, { -0.36, 5.7, -0.38 }, { 0, 20, 24 })
	pen.ball("Head", LEAF, { 0.4, 0.2, 0.12 }, { -0.04, 5.76, -0.46 }, { 0, 0, -24 })
	for index, place in { { -0.26, 5.6 }, { -0.14, 5.68 }, { -0.16, 5.54 } } do
		pen.ball("Head", BERRY, { 0.15, 0.15, 0.15 }, { place[1], place[2], -0.47 - index * 0.01 })
	end
	return pen.pieces
end
