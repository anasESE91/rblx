--!strict
-- Trappeur : manteau de cuir bordé de fourrure, chapka à queue de raton laveur, couverture au dos.

local OutfitPen = require("./OutfitPen")

local LEATHER = "80502a"
local LEATHER_SHADE = "593517"
local FUR = "cbbb98"
local FUR_SHADE = "a08358"
local PANTS = "453628"
local BOOT = "3a2415"
local SOLE = "1e130b"
local GOLD = "dca51c"
local TAIL = "35261b"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Manteau, avec une bande de fourrure et des boutons en corne.
	pen.slab("UpperTorso", LEATHER, { 2.06, 1.66, 1.14 }, { 0, 3.2, 0 })
	for index = 0, 3 do
		pen.ball("UpperTorso", FUR, { 0.44, 0.5, 0.26 }, { 0, 3.64 - index * 0.34, -0.6 })
	end
	for _, y in { 3.45, 3.02 } do
		pen.ball("UpperTorso", SOLE, { 0.34, 0.12, 0.12 }, { 0.3, y, -0.62 }, { 0, 0, 8 })
	end
	pen.slab("LowerTorso", LEATHER, { 2.18, 0.86, 1.24 }, { 0, 1.98, 0 })
	pen.ring(
		"LowerTorso",
		FUR,
		{ count = 12, x = 1.04, z = 0.58 },
		{ 0.6, 0.42, 0.36 },
		{ 0, 1.6, 0 }
	)
	for _, side in { -1, 1 } do
		pen.block("LowerTorso", LEATHER_SHADE, { 0.5, 0.34, 0.1 }, { side * 0.62, 1.98, -0.62 })
		pen.block("LowerTorso", FUR_SHADE, { 0.54, 0.1, 0.12 }, { side * 0.62, 2.14, -0.63 })
	end

	-- Ceinture et bandoulière à la couleur du joueur.
	pen.slab("LowerTorso", "player", { 2.2, 0.26, 1.28 }, { 0, 2.42, 0 })
	pen.block("LowerTorso", GOLD, { 0.46, 0.38, 0.1 }, { 0, 2.42, -0.66 })
	pen.block("LowerTorso", LEATHER_SHADE, { 0.26, 0.18, 0.12 }, { 0, 2.42, -0.67 })
	pen.block("UpperTorso", "player", { 0.24, 1.95, 0.1 }, { -0.22, 3.24, -0.6 }, { 0, 0, 38 })
	pen.block("UpperTorso", "player", { 0.24, 1.95, 0.1 }, { -0.22, 3.24, 0.6 }, { 0, 0, 38 })
	pen.ball("UpperTorso", GOLD, { 0.24, 0.24, 0.1 }, { -0.6, 3.72, -0.66 })

	-- Couverture roulée dans le dos.
	pen.cylinder("UpperTorso", "player", { 0.72, 1.9 }, { 0, 2.78, 0.9 }, { 0, 0, 90 })
	pen.cylinder("UpperTorso", "playerShade", { 0.44, 1.94 }, { 0, 2.78, 0.9 }, { 0, 0, 90 })
	for _, side in { -1, 1 } do
		pen.cylinder(
			"UpperTorso",
			LEATHER_SHADE,
			{ 0.78, 0.15 },
			{ side * 0.55, 2.78, 0.9 },
			{ 0, 0, 90 }
		)
		pen.block("UpperTorso", LEATHER_SHADE, { 0.15, 0.95, 0.1 }, { side * 0.55, 3.5, 0.6 })
	end

	-- Col, manches et moufles.
	pen.ring(
		"UpperTorso",
		FUR,
		{ count = 10, x = 0.84, z = 0.6 },
		{ 0.68, 0.56, 0.48 },
		{ 0, 3.98, 0 }
	)
	pen.ball("UpperArm", LEATHER, { 1.12, 1.06, 1.14 }, { 1.46, 3.6, 0 })
	pen.cylinder("UpperArm", LEATHER, { 1.02, 0.7 }, { 1.5, 3.26, 0 })
	pen.ball("LowerArm", LEATHER, { 1.04, 1.16, 1.04 }, { 1.5, 2.86, 0 })
	pen.ring(
		"LowerArm",
		FUR,
		{ count = 5, x = 0.38, z = 0.38 },
		{ 0.62, 0.42, 0.4 },
		{ 1.5, 2.46, 0 }
	)
	pen.ball("Hand", "player", { 0.84, 0.8, 0.94 }, { 1.5, 2.06, -0.02 })
	pen.ball("Hand", "player", { 0.32, 0.5, 0.36 }, { 1.2, 2.14, -0.32 }, { 0, 0, 24 })

	-- Pantalon et bottes lacées.
	pen.cylinder("UpperLeg", PANTS, { 0.98, 1.2 }, { 0.51, 1.56, 0 })
	pen.ball("LowerLeg", PANTS, { 0.98, 0.9, 0.98 }, { 0.51, 1.16, 0 })
	pen.cylinder("LowerLeg", BOOT, { 0.98, 0.7 }, { 0.52, 0.62, 0 })
	pen.ring(
		"LowerLeg",
		FUR,
		{ count = 5, x = 0.38, z = 0.38 },
		{ 0.62, 0.4, 0.4 },
		{ 0.52, 0.98, 0 }
	)
	for _, y in { 0.74, 0.56 } do
		pen.block("LowerLeg", FUR_SHADE, { 0.46, 0.07, 0.1 }, { 0.52, y, -0.47 })
	end
	pen.ball("Foot", BOOT, { 1, 0.64, 1.42 }, { 0.53, 0.28, -0.18 })
	pen.ball("Foot", SOLE, { 1.08, 0.36, 1.52 }, { 0.53, 0.14, -0.18 })

	-- Chapka : calotte, revers et oreilles en fourrure, insigne doré.
	pen.ball("Head", LEATHER, { 1.6, 1.25, 1.56 }, { 0, 5.24, 0.06 })
	pen.ball("Head", FUR, { 1.42, 0.68, 0.46 }, { 0, 5.34, -0.6 }, { 10, 0, 0 })
	pen.ball("Head", FUR, { 1.5, 1.2, 0.56 }, { 0, 4.9, 0.64 })
	for _, side in { -1, 1 } do
		pen.ball("Head", FUR, { 0.44, 1.4, 1.06 }, { side * 0.7, 4.82, 0.1 }, { 0, 0, side * 5 })
		pen.ball(
			"Head",
			LEATHER,
			{ 0.3, 1.08, 0.76 },
			{ side * 0.84, 4.8, 0.1 },
			{ 0, 0, side * 5 }
		)
	end
	pen.ball("Head", GOLD, { 0.32, 0.32, 0.12 }, { 0, 5.38, -0.83 }, { 10, 0, 0 })
	for index = 0, 4 do
		local size = 0.5 - index * 0.04
		pen.ball(
			"Head",
			if index % 2 == 0 then FUR_SHADE else TAIL,
			{ size, 0.46, size },
			{ 0.42 + index * 0.03, 5.06 - index * 0.34, 0.96 + index * 0.04 }
		)
	end
	return pen.pieces
end
