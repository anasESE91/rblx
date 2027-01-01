--!strict
-- Bûcheron, la tenue gratuite : chemise à carreaux à la couleur du joueur, bretelles, jean et hache.

local OutfitPen = require("./OutfitPen")

local JEANS = "31416a"
local JEANS_LIGHT = "6379a6"
local LEATHER = "5c3a20"
local GOLD = "dca51c"
local GLOVE = "c48f45"
local GLOVE_SHADE = "94662a"
local BOOT = "6e4220"
local SOLE = "22160e"
local LINEN = "b9b09c"
local WOOD = "9a6636"
local STEEL = "97a3b4"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Chemise à carreaux, ouverte sur un maillot.
	pen.slab("UpperTorso", "player", { 2.02, 1.66, 1.1 }, { 0, 3.2, 0 })
	for _, y in { 3.76, 3.28, 2.8 } do
		pen.slab("UpperTorso", "playerShade", { 2.05, 0.17, 1.13 }, { 0, y, 0 })
	end
	for _, side in { -1, 1 } do
		pen.block("UpperTorso", "playerShade", { 0.16, 1.67, 1.13 }, { side * 0.36, 3.2, 0 })
		-- Bretelles croisées dans le dos, et col.
		pen.block("UpperTorso", LEATHER, { 0.2, 1.68, 0.1 }, { side * 0.66, 3.2, -0.56 })
		pen.block("UpperTorso", GOLD, { 0.26, 0.16, 0.13 }, { side * 0.66, 2.62, -0.57 })
		pen.block(
			"UpperTorso",
			LEATHER,
			{ 0.2, 2.05, 0.08 },
			{ 0, 3.2, 0.57 + side * 0.01 },
			{ 0, 0, side * 36 }
		)
		pen.block(
			"UpperTorso",
			"player",
			{ 0.56, 0.2, 0.36 },
			{ side * 0.34, 4, -0.44 },
			{ -24, side * 18, side * -24 }
		)
	end
	pen.ball("UpperTorso", LINEN, { 0.5, 0.56, 0.2 }, { 0, 3.9, -0.5 })
	for _, y in { 3.52, 3.04 } do
		pen.ball("UpperTorso", LINEN, { 0.13, 0.13, 0.08 }, { 0, y, -0.57 })
	end

	-- Hache accrochée dans le dos.
	pen.cylinder("UpperTorso", WOOD, { 0.16, 2.5 }, { 0.05, 3.1, 0.74 }, { 0, 0, -38 })
	pen.block("UpperTorso", STEEL, { 0.62, 0.42, 0.16 }, { 0.86, 3.9, 0.74 }, { 0, 0, -38 })
	pen.wedge("UpperTorso", STEEL, { 0.16, 0.4, 0.34 }, { 1.24, 3.6, 0.74 }, { 0, -90, 0 })

	-- Manches retroussées et gants de cuir.
	pen.ball("UpperArm", "player", { 1.06, 0.96, 1.08 }, { 1.48, 3.62, 0 })
	pen.cylinder("UpperArm", "player", { 1, 0.8 }, { 1.5, 3.28, 0 })
	for _, y in { 3.6, 3.22 } do
		pen.cylinder("UpperArm", "playerShade", { 1.09, 0.16 }, { 1.48, y, 0 })
	end
	pen.cylinder("LowerArm", "player", { 1.1, 0.24 }, { 1.5, 2.94, 0 })
	pen.ball("LowerArm", LINEN, { 0.9, 1.1, 0.9 }, { 1.5, 2.7, 0 })
	pen.cylinder("LowerArm", GLOVE_SHADE, { 0.98, 0.26 }, { 1.5, 2.42, 0 })
	pen.ball("Hand", GLOVE, { 0.82, 0.76, 0.92 }, { 1.5, 2.06, -0.02 })
	pen.ball("Hand", GLOVE, { 0.3, 0.48, 0.34 }, { 1.2, 2.14, -0.32 }, { 0, 0, 24 })

	-- Jean : ceinture, pièces aux genoux et revers.
	pen.slab("LowerTorso", JEANS, { 2.04, 0.66, 1.12 }, { 0, 2.1, 0 })
	pen.slab("LowerTorso", LEATHER, { 2.1, 0.2, 1.18 }, { 0, 2.38, 0 })
	pen.block("LowerTorso", GOLD, { 0.4, 0.3, 0.1 }, { 0, 2.38, -0.6 })
	pen.cylinder("UpperLeg", JEANS, { 1, 1.2 }, { 0.51, 1.56, 0 })
	pen.ball("LowerLeg", JEANS, { 1, 0.9, 1 }, { 0.51, 1.16, 0 })
	pen.cylinder("LowerLeg", JEANS, { 0.98, 0.5 }, { 0.51, 0.95, 0 })
	pen.block("LowerLeg", JEANS_LIGHT, { 0.46, 0.42, 0.1 }, { 0.51, 1.16, -0.48 })
	pen.cylinder("LowerLeg", JEANS_LIGHT, { 1.1, 0.2 }, { 0.52, 0.74, 0 })

	-- Bottes lacées.
	pen.cylinder("LowerLeg", BOOT, { 0.98, 0.5 }, { 0.52, 0.45, 0 })
	pen.block("LowerLeg", LINEN, { 0.4, 0.07, 0.1 }, { 0.52, 0.56, -0.48 })
	pen.ball("Foot", BOOT, { 1, 0.66, 1.44 }, { 0.53, 0.3, -0.18 })
	pen.ball("Foot", SOLE, { 1.08, 0.36, 1.52 }, { 0.53, 0.14, -0.18 })
	return pen.pieces
end
