--!strict
-- Pingouin : corps en œuf, ailes, pattes palmées, capuche à bec, écharpe et bonnet en laine.

local OutfitPen = require("./OutfitPen")

local COAT = "20283c"
local SHEEN = "34405c"
local WHITE = "b8c5d3"
local GOLD = "e8a81e"
local BEAK = "ee8418"
local BEAK_SHADE = "c05f10"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Corps en œuf, ventre blanc et petite queue.
	pen.ball("UpperTorso", COAT, { 2.3, 2.5, 1.75 }, { 0, 3.05, 0.04 })
	pen.ball("UpperTorso", WHITE, { 1.76, 2.5, 1.24 }, { 0, 2.84, -0.35 })
	pen.ball("UpperTorso", GOLD, { 1.2, 0.6, 0.6 }, { 0, 3.72, -0.56 }, { -24, 0, 0 })
	pen.ball("LowerTorso", COAT, { 2.25, 1.5, 1.8 }, { 0, 2.08, 0.04 })
	pen.ball("LowerTorso", WHITE, { 1.64, 1.4, 1.2 }, { 0, 2.04, -0.34 })
	pen.ball("LowerTorso", COAT, { 0.7, 0.28, 0.9 }, { 0, 1.75, 0.95 }, { 24, 0, 0 })

	-- Ailes : un long ovale plat, avec un reflet.
	pen.ball("UpperArm", COAT, { 0.78, 1.7, 1.14 }, { 1.36, 3.28, 0 })
	pen.ball("LowerArm", COAT, { 0.66, 1.7, 1.08 }, { 1.46, 2.72, 0 })
	pen.ball("LowerArm", SHEEN, { 0.42, 1.1, 0.72 }, { 1.64, 2.78, 0 })
	pen.ball("Hand", COAT, { 0.46, 0.95, 0.8 }, { 1.5, 2.08, 0 })

	-- Pattes orange à trois doigts.
	pen.ball("UpperLeg", COAT, { 1.08, 1.3, 1.2 }, { 0.5, 1.55, 0.04 })
	pen.ball("LowerLeg", COAT, { 1, 0.95, 1.08 }, { 0.52, 1.02, 0.04 })
	pen.cylinder("LowerLeg", BEAK, { 0.52, 0.55 }, { 0.54, 0.48, 0 })
	pen.ball("Foot", BEAK, { 0.98, 0.36, 1.05 }, { 0.56, 0.17, -0.12 })
	for index, x in { -0.3, 0, 0.3 } do
		pen.ball("Foot", BEAK, { 0.36, 0.3, 1.05 }, { 0.56 + x, 0.15, -0.48 }, { 0, x * -60, 0 })
		pen.ball(
			"Foot",
			BEAK_SHADE,
			{ 0.16, 0.16, 0.26 },
			{ 0.56 + x * 1.6, 0.14, if index == 2 then -1 else -0.92 }
		)
	end

	-- Écharpe rayée à la couleur du joueur.
	pen.slab("UpperTorso", "player", { 1.9, 0.42, 1.5 }, { 0, 3.96, 0 })
	pen.ball("UpperTorso", "player", { 0.5, 0.46, 0.4 }, { -0.45, 3.84, -0.8 })
	pen.block("UpperTorso", "player", { 0.44, 1, 0.15 }, { -0.52, 3.35, -0.96 }, { -5, 0, -7 })
	for _, y in { 3.42, 3.08 } do
		pen.block(
			"UpperTorso",
			"playerShade",
			{ 0.45, 0.14, 0.17 },
			{ -0.53 - (3.4 - y) * 0.1, y, -0.98 },
			{ -5, 0, -7 }
		)
	end

	-- Tête : joues blanches autour du visage, bec au-dessus.
	pen.ball("Head", COAT, { 1.9, 1.95, 1.75 }, { 0, 4.84, 0.28 })
	pen.ball("Head", WHITE, { 1.66, 1.6, 0.6 }, { 0, 4.6, -0.28 })
	for _, side in { -1, 1 } do
		pen.ball("Head", GOLD, { 0.24, 0.7, 0.66 }, { side * 0.87, 4.62, 0.12 }, { 0, 0, side * 6 })
		pen.ball(
			"Head",
			WHITE,
			{ 0.4, 0.44, 0.24 },
			{ side * 0.42, 5.34, -0.42 },
			{ -24, side * -24, 0 }
		)
		pen.ball(
			"Head",
			COAT,
			{ 0.2, 0.24, 0.14 },
			{ side * 0.4, 5.34, -0.53 },
			{ -24, side * -24, 0 }
		)
	end
	pen.ball("Head", BEAK, { 0.52, 0.26, 0.9 }, { 0, 5.22, -0.72 }, { -8, 0, 0 })
	pen.ball("Head", BEAK_SHADE, { 0.42, 0.18, 0.66 }, { 0, 5.1, -0.64 }, { 6, 0, 0 })

	-- Bonnet à la couleur du joueur, avec un revers et un pompon.
	pen.ball("Head", "player", { 1.5, 1.1, 1.4 }, { 0, 5.56, 0.34 }, { 14, 0, 0 })
	pen.cylinder("Head", "playerShade", { 1.56, 0.26 }, { 0, 5.56, 0.34 }, { 14, 0, 0 })
	pen.ball("Head", WHITE, { 0.52, 0.52, 0.52 }, { 0, 6.18, 0.5 })
	return pen.pieces
end
