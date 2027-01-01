--!strict
-- Explorateur polaire : doudoune orange, capuche en fourrure, lunettes de neige et gros sac à dos.

local OutfitPen = require("./OutfitPen")

local PARKA = "ec6f14"
local PARKA_SHADE = "b44d0a"
local DARK = "252a36"
local GREY = "5c6474"
local METAL = "97a3b4"
local FUR = "cbbfa4"
local LENS = "3cb0ee"
local GLINT = "9dc6da"
local WOOD = "8a5a30"
local RED = "d02828"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Doudoune en boudins, avec une fermeture.
	pen.slab("UpperTorso", PARKA_SHADE, { 1.96, 1.6, 1.06 }, { 0, 3.2, 0 })
	for _, y in { 3.74, 3.28, 2.82 } do
		pen.ball("UpperTorso", PARKA, { 2.3, 0.66, 1.42 }, { 0, y, 0 })
	end
	pen.ball("LowerTorso", PARKA, { 2.3, 0.66, 1.42 }, { 0, 2.36, 0 })
	pen.ball("LowerTorso", PARKA, { 2.26, 0.66, 1.4 }, { 0, 1.98, 0 })
	pen.block("UpperTorso", DARK, { 0.12, 1.5, 0.12 }, { 0, 3.2, -0.68 })
	pen.slab("LowerTorso", DARK, { 2.22, 0.18, 1.4 }, { 0, 2.17, 0 })
	pen.block("LowerTorso", METAL, { 0.4, 0.3, 0.12 }, { 0, 2.17, -0.72 })

	-- Bretelles du sac, à la couleur du joueur, et radio avec son antenne.
	for _, side in { -1, 1 } do
		pen.block("UpperTorso", "player", { 0.28, 1.42, 0.14 }, { side * 0.56, 3.24, -0.68 })
		pen.block("UpperTorso", "player", { 0.28, 0.16, 1.4 }, { side * 0.56, 3.98, 0 })
		pen.block("UpperTorso", METAL, { 0.32, 0.12, 0.17 }, { side * 0.56, 2.9, -0.69 })
	end
	pen.block("UpperTorso", DARK, { 0.9, 0.1, 0.1 }, { 0, 3.45, -0.73 })
	pen.block("UpperTorso", DARK, { 0.3, 0.44, 0.2 }, { 0.56, 3.5, -0.8 })
	pen.cylinder("UpperTorso", DARK, { 0.06, 0.55 }, { 0.66, 3.92, -0.8 })
	pen.ball("UpperTorso", RED, { 0.1, 0.1, 0.08 }, { 0.5, 3.6, -0.91 })

	-- Sac à dos : poche, rabat, tapis roulé et piolet.
	pen.slab("UpperTorso", "player", { 1.66, 1.5, 0.72 }, { 0, 3.2, 0.98 })
	pen.slab("UpperTorso", "playerShade", { 1.74, 0.34, 0.8 }, { 0, 3.92, 0.98 })
	pen.slab("UpperTorso", "playerShade", { 1.08, 0.62, 0.3 }, { 0, 2.95, 1.36 })
	pen.block("UpperTorso", METAL, { 0.2, 0.16, 0.1 }, { 0, 3.2, 1.52 })
	for _, side in { -1, 1 } do
		pen.block("UpperTorso", DARK, { 0.12, 1.5, 0.08 }, { side * 0.42, 3.25, 1.35 })
	end
	pen.cylinder("UpperTorso", FUR, { 0.56, 1.9 }, { 0, 2.28, 1 }, { 0, 0, 90 })
	pen.cylinder("UpperTorso", GREY, { 0.34, 1.94 }, { 0, 2.28, 1 }, { 0, 0, 90 })
	pen.cylinder("UpperTorso", WOOD, { 0.12, 1.9 }, { 0.98, 3.35, 1.1 }, { 0, 0, -6 })
	pen.block("UpperTorso", METAL, { 0.14, 0.14, 0.9 }, { 1.08, 4.3, 1.1 }, { 10, 0, -6 })

	-- Manches en boudins et gants.
	for _, y in { 3.7, 3.28 } do
		pen.ball("UpperArm", PARKA, { 1.16, 0.66, 1.18 }, { 1.48, y, 0 })
	end
	pen.ball("LowerArm", PARKA, { 1.12, 0.64, 1.14 }, { 1.5, 2.9, 0 })
	pen.ball("LowerArm", PARKA, { 1.1, 0.6, 1.1 }, { 1.5, 2.54, 0 })
	pen.cylinder("Hand", "player", { 0.9, 0.24 }, { 1.5, 2.3, 0 })
	pen.ball("Hand", DARK, { 0.82, 0.78, 0.92 }, { 1.5, 2.02, -0.02 })
	pen.ball("Hand", DARK, { 0.3, 0.48, 0.34 }, { 1.2, 2.1, -0.32 }, { 0, 0, 24 })

	-- Pantalon, genouillères et grosses bottes à crampons.
	pen.cylinder("UpperLeg", DARK, { 1, 1.2 }, { 0.51, 1.5, 0 })
	pen.ball("LowerLeg", DARK, { 1, 0.9, 1 }, { 0.51, 1.16, 0 })
	pen.ball("LowerLeg", GREY, { 0.66, 0.6, 0.34 }, { 0.51, 1.16, -0.4 })
	pen.cylinder("LowerLeg", GREY, { 1.04, 0.72 }, { 0.52, 0.6, 0 })
	pen.cylinder("LowerLeg", PARKA, { 1.12, 0.18 }, { 0.52, 0.92, 0 })
	for _, y in { 0.68, 0.48 } do
		pen.block("LowerLeg", DARK, { 0.5, 0.08, 0.1 }, { 0.52, y, -0.5 })
	end
	pen.ball("Foot", GREY, { 1.04, 0.66, 1.46 }, { 0.53, 0.3, -0.18 })
	pen.ball("Foot", DARK, { 1.08, 0.36, 1.52 }, { 0.53, 0.14, -0.18 })
	for _, x in { -0.24, 0.24 } do
		pen.ball("Foot", METAL, { 0.14, 0.16, 0.36 }, { 0.53 + x, 0.1, -0.88 })
	end

	-- Capuche bordée de fourrure, lunettes relevées.
	pen.ball("Head", PARKA, { 1.9, 1.9, 1.72 }, { 0, 4.8, 0.3 })
	pen.ball("Head", PARKA_SHADE, { 0.16, 1.92, 1.74 }, { 0, 4.8, 0.3 })
	pen.frame(
		"Head",
		FUR,
		{ count = 12, x = 0.77, z = 0.77 },
		{ 0.48, 0.48, 0.48 },
		{ 0, 4.64, -0.42 }
	)
	pen.cylinder("Head", DARK, { 1.84, 0.2 }, { 0, 5.34, 0.22 }, { 12, 0, 0 })
	pen.ball("Head", DARK, { 1.24, 0.56, 0.5 }, { 0, 5.5, -0.62 }, { 18, 0, 0 })
	for _, side in { -1, 1 } do
		pen.ball(
			"Head",
			LENS,
			{ 0.5, 0.38, 0.2 },
			{ side * 0.28, 5.52, -0.82 },
			{ 18, side * -12, 0 }
		)
		pen.ball(
			"Head",
			GLINT,
			{ 0.16, 0.1, 0.08 },
			{ side * 0.28 - 0.1, 5.62, -0.88 },
			{ 18, 0, 20 }
		)
	end
	return pen.pieces
end
