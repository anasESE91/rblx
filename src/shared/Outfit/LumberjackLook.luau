--!strict
-- Bûcheron, la tenue gratuite : bonnet à lunettes et chemise à carreaux à la couleur du joueur, barbe,
-- ceinture d'outils, grande hache dans le dos et castor sur l'épaule.

local OutfitPen = require("./OutfitPen")

local JEANS = "2f3f5c"
local JEANS_LIGHT = "5b6f8e"
local LEATHER = "5a3a24"
local LEATHER_DARK = "3b2517"
local BRASS = "b98d3e"
local BOOT = "4d3626"
local SOLE = "1f1712"
local LACE = "c9a63c"
local LINEN = "8f9498"
local WOOD = "93633a"
local STEEL = "6f7a86"
local EDGE = "a3b1be"
local ROPE = "b39a6c"
local HAIR = "50321f"
local HAIR_DARK = "3a2416"
local RUBBER = "26282c"
local GLASS = "7d93a5"
local BEAVER = "855731"
local BEAVER_LIGHT = "bb9366"
local TOOTH = "c6c2b4"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Chemise à carreaux, ouverte sur un maillot.
	pen.slab("UpperTorso", "player", { 2.02, 1.66, 1.1 }, { 0, 3.2, 0 })
	for _, y in { 3.7, 3.22, 2.74 } do
		pen.slab("UpperTorso", "playerShade", { 2.05, 0.2, 1.13 }, { 0, y, 0 })
	end
	pen.ball("UpperTorso", LINEN, { 0.56, 0.7, 0.2 }, { 0, 3.8, -0.5 })
	for _, side in { -1, 1 } do
		pen.block("UpperTorso", "playerShade", { 0.2, 1.67, 1.13 }, { side * 0.34, 3.2, 0 })
		pen.block(
			"UpperTorso",
			"player",
			{ 0.56, 0.2, 0.36 },
			{ side * 0.36, 4, -0.44 },
			{ -24, side * 18, side * -28 }
		)
		-- Bretelles à boucles, croisées dans le dos.
		pen.block("UpperTorso", LEATHER, { 0.24, 1.68, 0.12 }, { side * 0.7, 3.2, -0.56 })
		pen.block("UpperTorso", BRASS, { 0.32, 0.24, 0.1 }, { side * 0.7, 3.5, -0.6 })
		pen.block("UpperTorso", LEATHER_DARK, { 0.2, 0.32, 0.12 }, { side * 0.7, 3.5, -0.61 })
		pen.block(
			"UpperTorso",
			LEATHER,
			{ 0.24, 2.05, 0.08 },
			{ 0, 3.2, 0.57 + side * 0.01 },
			{ 0, 0, side * 36 }
		)
	end
	for _, y in { 3.34, 2.94 } do
		pen.ball("UpperTorso", LINEN, { 0.13, 0.13, 0.08 }, { 0, y, -0.57 })
	end

	-- Grande hache à deux tranchants dans le dos. Son fer dépasse de l'épaule gauche.
	local axe, lean = { 0, 3.62, 0.84 }, { 0, 0, 44 }
	local function onAxe(x: number, y: number): { number }
		return OutfitPen.along(axe, lean, x, y)
	end
	pen.cylinder("UpperTorso", WOOD, { 0.22, 4.5 }, onAxe(0, 0), lean)
	pen.cylinder("UpperTorso", LEATHER_DARK, { 0.28, 1.1 }, onAxe(0, -1.5), lean)
	pen.block("UpperTorso", STEEL, { 0.5, 0.5, 0.3 }, onAxe(0, 1.84), lean)
	for _, side in { -1, 1 } do
		-- Un triangle posé sur le tranchant, la pointe vers le manche.
		pen.spike(
			"UpperTorso",
			STEEL,
			STEEL,
			{ 1.36, 1.1, 0.18 },
			onAxe(side * 0.74, 1.84),
			{ 0, 0, lean[3] + side * 90 }
		)
		pen.block("UpperTorso", EDGE, { 0.12, 1.4, 0.1 }, onAxe(side * 0.76, 1.84), lean)
	end

	-- Castor assis sur l'épaule gauche, avec un foulard à la couleur du joueur.
	pen.ball("UpperTorso", BEAVER, { 0.56, 0.66, 0.5 }, { -1.16, 4.32, -0.04 })
	pen.ball("UpperTorso", BEAVER_LIGHT, { 0.36, 0.44, 0.2 }, { -1.16, 4.26, -0.22 })
	pen.ball("UpperTorso", BEAVER, { 0.5, 0.44, 0.46 }, { -1.16, 4.82, -0.08 })
	pen.ball("UpperTorso", BEAVER_LIGHT, { 0.3, 0.2, 0.2 }, { -1.16, 4.74, -0.28 })
	pen.ball("UpperTorso", SOLE, { 0.12, 0.09, 0.08 }, { -1.16, 4.82, -0.38 })
	pen.block("UpperTorso", TOOTH, { 0.1, 0.1, 0.04 }, { -1.16, 4.64, -0.36 })
	pen.cylinder("UpperTorso", "player", { 0.48, 0.14 }, { -1.16, 4.58, -0.05 })
	pen.block("UpperTorso", "player", { 0.2, 0.2, 0.06 }, { -1.16, 4.5, -0.28 }, { 0, 0, 45 })
	pen.ball("UpperTorso", HAIR_DARK, { 0.36, 0.14, 0.6 }, { -1.16, 4.1, 0.4 }, { 24, 0, 0 })
	for _, side in { -1, 1 } do
		pen.ball("UpperTorso", SOLE, { 0.07, 0.1, 0.06 }, { -1.16 + side * 0.12, 4.9, -0.28 })
		pen.ball("UpperTorso", BEAVER, { 0.16, 0.16, 0.1 }, { -1.16 + side * 0.2, 5.02, -0.02 })
		pen.ball(
			"UpperTorso",
			HAIR_DARK,
			{ 0.18, 0.12, 0.26 },
			{ -1.16 + side * 0.15, 4.06, -0.24 }
		)
	end

	-- Manches retroussées, avant-bras nus et sapin tatoué.
	pen.ball("UpperArm", "player", { 1.06, 1, 1.08 }, { 1.48, 3.62, 0 })
	pen.cylinder("UpperArm", "player", { 1, 0.8 }, { 1.5, 3.3, 0 })
	for _, y in { 3.6, 3.2 } do
		pen.cylinder("UpperArm", "playerShade", { 1.09, 0.18 }, { 1.48, y, 0 })
	end
	pen.cylinder("LowerArm", "player", { 1.12, 0.3 }, { 1.5, 2.94, 0 })
	pen.ball("LowerArm", "skin", { 0.92, 1.3, 0.92 }, { 1.5, 2.66, 0 })
	pen.ball("Hand", "skin", { 0.84, 0.76, 0.92 }, { 1.5, 2.06, -0.02 })
	pen.ball("Hand", "skin", { 0.3, 0.5, 0.34 }, { 1.2, 2.12, -0.34 }, { 0, 0, 24 })
	pen.spike("LeftLowerArm", JEANS, JEANS, { 0.24, 0.32, 0.08 }, { -1.56, 2.5, -0.43 })

	-- Ceinture d'outils : boucle, sacoche, scie, corde et ciseau.
	pen.slab("LowerTorso", JEANS, { 2.04, 0.66, 1.12 }, { 0, 2.1, 0 })
	pen.slab("LowerTorso", LEATHER, { 2.12, 0.24, 1.2 }, { 0, 2.38, 0 })
	pen.block("LowerTorso", BRASS, { 0.42, 0.32, 0.1 }, { 0, 2.38, -0.6 })
	pen.block("LowerTorso", LEATHER_DARK, { 0.26, 0.18, 0.12 }, { 0, 2.38, -0.61 })
	pen.block("LowerTorso", LEATHER, { 0.34, 0.62, 0.56 }, { -1.14, 2.06, 0.02 })
	pen.block("LowerTorso", LEATHER_DARK, { 0.4, 0.26, 0.62 }, { -1.14, 2.28, 0.02 })
	pen.block("LowerTorso", WOOD, { 0.16, 0.44, 0.26 }, { 1.14, 2.42, 0.3 })
	pen.wedge("LowerTorso", EDGE, { 0.06, 1, 0.3 }, { 1.14, 1.74, 0.3 }, { 180, 0, 0 })
	for _, side in { -1, 1 } do
		pen.ball("LowerTorso", ROPE, { 0.16, 0.7, 0.14 }, { -0.64 + side * 0.1, 1.94, -0.64 })
	end
	pen.block("LowerTorso", ROPE, { 0.36, 0.16, 0.2 }, { -0.64, 2.12, -0.64 })
	pen.block("LowerTorso", STEEL, { 0.16, 0.5, 0.08 }, { 0.5, 2.12, -0.62 })

	-- Jean rapiécé à revers.
	pen.ball("UpperLeg", JEANS, { 1.04, 1.7, 1.04 }, { 0.51, 1.62, 0 })
	pen.ball("LowerLeg", JEANS, { 1, 0.9, 1 }, { 0.51, 1.16, 0 })
	pen.cylinder("LowerLeg", JEANS, { 1.02, 0.6 }, { 0.51, 0.88, 0 })
	pen.block("UpperLeg", JEANS_LIGHT, { 0.5, 0.46, 0.1 }, { 0.54, 1.36, -0.47 }, { 0, 0, -4 })
	pen.cylinder("LowerLeg", JEANS_LIGHT, { 1.1, 0.14 }, { 0.52, 0.62, 0 })

	-- Grosses bottes lacées.
	pen.cylinder("LowerLeg", BOOT, { 1, 0.4 }, { 0.52, 0.42, 0 })
	pen.ball("Foot", BOOT, { 1.04, 0.74, 1.5 }, { 0.53, 0.32, -0.2 })
	for _, z in { -0.5, -0.66 } do
		pen.block("Foot", LACE, { 0.42, 0.06, 0.07 }, { 0.53, 0.98 + z * 0.62, z }, { -35, 0, 0 })
	end
	pen.ball("Foot", SOLE, { 1.12, 0.38, 1.58 }, { 0.53, 0.14, -0.2 })

	-- Cheveux, barbe fournie, moustache et sourcils. Le visage de l'avatar reste visible.
	pen.ball("Head", HAIR, { 1.48, 1.56, 1.38 }, { 0, 4.58, 0.14 })
	pen.ball("Head", HAIR, { 1.28, 0.72, 0.62 }, { 0, 3.88, -0.4 })
	pen.spike("Head", HAIR, HAIR_DARK, { 0.62, 0.42, 0.4 }, { 0, 3.72, -0.52 }, { 0, 0, 180 })
	for _, side in { -1, 1 } do
		pen.ball("Head", HAIR, { 0.28, 0.9, 0.5 }, { side * 0.62, 4.34, -0.3 })
		pen.spike(
			"Head",
			HAIR,
			HAIR_DARK,
			{ 0.44, 0.44, 0.36 },
			{ side * 0.36, 3.82, -0.48 },
			{ 0, 0, 180 + side * 16 }
		)
		pen.spike(
			"Head",
			HAIR,
			HAIR_DARK,
			{ 0.3, 0.46, 0.4 },
			{ side * 0.64, 4.36, 0 },
			{ 0, 0, 180 + side * 26 }
		)
		pen.ball(
			"Head",
			HAIR,
			{ 0.44, 0.18, 0.18 },
			{ side * 0.17, 4.38, -0.62 },
			{ 0, 0, side * -14 }
		)
		pen.ball(
			"Head",
			HAIR,
			{ 0.34, 0.1, 0.14 },
			{ side * 0.24, 4.93, -0.59 },
			{ 0, 0, side * 10 }
		)
	end

	-- Bonnet de laine et lunettes de protection.
	pen.ball("Head", "player", { 1.56, 1.02, 1.56 }, { 0, 5.3, 0.04 })
	pen.cylinder("Head", "playerShade", { 1.62, 0.3 }, { 0, 5.14, 0.02 })
	pen.cylinder("Head", RUBBER, { 1.66, 0.14 }, { 0, 5.28, 0.02 })
	pen.slab("Head", RUBBER, { 1.14, 0.44, 0.3 }, { 0, 5.3, -0.74 })
	pen.slab("Head", GLASS, { 0.98, 0.3, 0.3 }, { 0, 5.31, -0.78 })
	pen.block("Head", EDGE, { 0.07, 0.3, 0.04 }, { 0.24, 5.31, -0.93 }, { 0, 0, -28 })
	return pen.pieces
end
