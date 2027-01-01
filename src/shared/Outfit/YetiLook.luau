--!strict
-- Yéti : grosse fourrure, ventre et pattes bleus, capuche à cornes avec des crocs autour du visage.

local OutfitPen = require("./OutfitPen")

local FUR = "b4c6da"
local SHADE = "8ba6c2"
local SKIN = "4a86ba"
local BELLY = "79b2d8"
local DARK = "232c3c"
local HORN = "56688a"
local TIP = "b8c5d3"
local TOOTH = "c9c3a8"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Corps en poire, ventre rond et touffes qui retombent.
	pen.ball("UpperTorso", FUR, { 2.35, 2.1, 1.7 }, { 0, 3.2, 0.02 })
	pen.ball("UpperTorso", BELLY, { 1.5, 1.65, 1 }, { 0, 2.95, -0.46 })
	for index, y in { 3.3, 2.95, 2.6 } do
		local width = if index == 2 then 0.86 else 0.68
		pen.ball(
			"UpperTorso",
			SKIN,
			{ width, 0.1, 0.16 },
			{ 0, y, -0.91 },
			{ (index - 2) * 14, 0, 0 }
		)
	end
	pen.ball("LowerTorso", SHADE, { 2.15, 1.3, 1.62 }, { 0, 2.15, 0.04 })
	pen.ring(
		"LowerTorso",
		FUR,
		{ count = 8, x = 0.96, z = 0.72, from = 52, to = 308 },
		{ 0.78, 0.9, 0.46 },
		{ 0, 2.42, 0.04 },
		14
	)

	-- Écharpe à la couleur du joueur, nouée devant, avec un long pan derrière.
	pen.slab("UpperTorso", "player", { 1.95, 0.46, 1.5 }, { 0, 3.94, 0 })
	pen.ball("UpperTorso", "player", { 0.52, 0.5, 0.4 }, { 0.42, 3.8, -0.82 })
	pen.block("UpperTorso", "player", { 0.42, 0.95, 0.15 }, { 0.5, 3.3, -0.94 }, { -6, 0, 8 })
	pen.block(
		"UpperTorso",
		"playerShade",
		{ 0.43, 0.13, 0.17 },
		{ 0.53, 3.05, -0.97 },
		{ -6, 0, 8 }
	)
	pen.block("UpperTorso", "player", { 0.5, 1.5, 0.15 }, { -0.42, 3.25, 0.9 }, { 4, 0, -5 })
	pen.block("UpperTorso", "playerShade", { 0.51, 0.15, 0.17 }, { -0.47, 2.8, 0.93 }, { 4, 0, -5 })

	-- Bras en manches de fourrure, mains bleues à griffes.
	pen.ball("UpperArm", FUR, { 1.16, 1.3, 1.2 }, { 1.45, 3.42, 0 })
	pen.ball("LowerArm", FUR, { 1.2, 1.15, 1.24 }, { 1.5, 2.72, 0 })
	pen.ring(
		"LowerArm",
		SHADE,
		{ count = 5, x = 0.4, z = 0.42 },
		{ 0.54, 0.62, 0.36 },
		{ 1.5, 2.4, 0 },
		16
	)
	pen.ball("Hand", SKIN, { 0.86, 0.72, 0.96 }, { 1.5, 2.02, -0.02 })
	for _, x in { -0.25, 0, 0.25 } do
		pen.ball("Hand", DARK, { 0.14, 0.36, 0.16 }, { 1.5 + x, 1.74, -0.32 }, { 18, 0, 0 })
	end

	-- Jambes courtes et grosses pattes.
	pen.ball("UpperLeg", FUR, { 1.14, 1.3, 1.24 }, { 0.53, 1.55, 0 })
	pen.ball("LowerLeg", FUR, { 1.14, 1.2, 1.2 }, { 0.54, 0.86, 0 })
	pen.ring(
		"LowerLeg",
		SHADE,
		{ count = 5, x = 0.4, z = 0.42 },
		{ 0.56, 0.52, 0.36 },
		{ 0.54, 0.55, 0 },
		18
	)
	pen.ball("Foot", SKIN, { 1.06, 0.62, 1.5 }, { 0.54, 0.24, -0.2 })
	for _, x in { -0.32, 0, 0.32 } do
		pen.ball("Foot", SKIN, { 0.36, 0.38, 0.42 }, { 0.54 + x, 0.2, -0.86 + math.abs(x) * 0.25 })
		pen.ball("Foot", DARK, { 0.16, 0.16, 0.34 }, { 0.54 + x, 0.14, -1.06 + math.abs(x) * 0.25 })
	end

	-- Capuche : le visage du joueur sort de la gueule du yéti.
	pen.ball("Head", FUR, { 1.95, 1.95, 1.7 }, { 0, 4.82, 0.32 })
	pen.frame(
		"Head",
		FUR,
		{ count = 12, x = 0.76, z = 0.76 },
		{ 0.46, 0.46, 0.46 },
		{ 0, 4.64, -0.42 }
	)
	pen.ball("Head", FUR, { 1.3, 0.5, 0.7 }, { 0, 5.42, -0.36 })
	for _, side in { -1, 1 } do
		pen.ball("Head", TIP, { 0.32, 0.36, 0.2 }, { side * 0.25, 5.56, -0.64 })
		pen.ball("Head", DARK, { 0.17, 0.22, 0.12 }, { side * 0.22, 5.55, -0.73 })
		pen.ball(
			"Head",
			SHADE,
			{ 0.46, 0.15, 0.24 },
			{ side * 0.28, 5.76, -0.62 },
			{ 0, 0, side * 18 }
		)
		pen.ball("Head", TOOTH, { 0.14, 0.34, 0.14 }, { side * 0.34, 5.08, -0.66 })
		-- Cornes courbes.
		pen.ball(
			"Head",
			HORN,
			{ 0.62, 0.42, 0.42 },
			{ side * 0.98, 5.4, 0.25 },
			{ 0, 0, side * 22 }
		)
		pen.ball(
			"Head",
			HORN,
			{ 0.36, 0.6, 0.36 },
			{ side * 1.24, 5.66, 0.22 },
			{ 0, 0, side * -14 }
		)
		pen.ball("Head", TIP, { 0.24, 0.56, 0.24 }, { side * 1.24, 6, 0.18 }, { 0, 0, side * 10 })
	end
	-- Touffes dans le dos de la capuche, comme une crinière.
	for index, y in { 5.5, 5.05, 4.6 } do
		pen.ball(
			"Head",
			SHADE,
			{ 0.6 - index * 0.04, 0.72, 0.34 },
			{ 0, y, 1.04 + index * 0.05 },
			{ -16, 0, 0 }
		)
	end
	pen.ball("Head", SKIN, { 0.34, 0.2, 0.22 }, { 0, 5.38, -0.72 })
	for index, x in { -0.18, 0.02, 0.2 } do
		pen.ball(
			"Head",
			FUR,
			{ 0.26, 0.62, 0.26 },
			{ x, 5.86 + (index % 2) * 0.03, 0.1 },
			{ -14, 0, x * -130 }
		)
	end
	return pen.pieces
end
