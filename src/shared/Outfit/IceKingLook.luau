--!strict
-- Roi des glaces : couronne et épaulières de cristal, yeux lumineux, barbe de neige, armure gravée de
-- runes, cape bleu nuit bordée de fourrure et bâton magique.

local OutfitPen = require("./OutfitPen")

local STEEL = "5a718d"
local DARK_STEEL = "34445a"
local SILVER = "a6b8c9"
local LEATHER = "4b3529"
local CLOTH = "1b2433"
local NIGHT = "1f3068"
local NIGHT_SHADE = "172450"
local FUR = "b4c2d0"
local FUR_SHADE = "95a7bb"
local HAIR = "b7c6d6"
local HAIR_SHADE = "8ba2bb"
local ICE = "4fc3ee"
local ICE_LIGHT = "84cbe8"
local ICE_DEEP = "2576b4"
local GLOW = "55cbf0"
local EYE = "9acce2"
local EYE_RIM = "2f9fdc"

local MATERIALS = {
	[STEEL] = "Metal",
	[DARK_STEEL] = "Metal",
	[SILVER] = "Metal",
	[LEATHER] = "Leather",
}

type Triple = { number }

-- Losange plat : un carré posé sur un coin. `size` : côté, puis épaisseur.
local function addDiamond(
	pen: OutfitPen.Pen,
	limb: string,
	color: string,
	size: Triple,
	at: Triple,
	tilt: number?
)
	pen.block(limb, color, { size[1], size[1], size[2] }, at, { tilt or 0, 0, 45 })
end

local function drawCrown(pen: OutfitPen.Pen)
	pen.name("Crown")
	pen.cylinder("Head", DARK_STEEL, { 1.6, 0.42 }, { 0, 5.26, 0 })
	pen.cylinder("Head", SILVER, { 1.68, 0.09 }, { 0, 5.06, 0 })
	pen.cylinder("Head", SILVER, { 1.66, 0.07 }, { 0, 5.46, 0 })
	-- Sept pointes évasées. Un cristal coiffe chacune, le plus haut devant.
	for index = 0, 6 do
		local degrees = index * 360 / 7
		local x, z = math.sin(math.rad(degrees)), -math.cos(math.rad(degrees))
		local isFront, isMiddle = index <= 1 or index == 6, index == 0
		local height = if isMiddle then 0.62 elseif isFront then 0.42 else 0.34
		local base, turn = { x * 0.74, 5.44, z * 0.74 }, OutfitPen.face(degrees, -11)
		local width = if isMiddle then 0.56 else 0.42
		pen.spike("Head", SILVER, STEEL, { width, height + 0.12, 0.14 }, base, turn)
		pen.crystal(
			"Head",
			ICE_LIGHT,
			ICE,
			if isMiddle then { 0.4, 0.86, 0 } else { 0.26, 0.56, 0 },
			OutfitPen.along(base, turn, 0, height * 0.72),
			turn
		)
	end

	-- Gemme du milieu, sur une plaque en pointe qui descend entre les sourcils.
	pen.name("CrownGem")
	addDiamond(pen, "Head", SILVER, { 0.44, 0.1 }, { 0, 5.28, -0.8 })
	addDiamond(pen, "Head", DARK_STEEL, { 0.36, 0.12 }, { 0, 5.28, -0.81 })
	pen.glow(function()
		pen.gem("Head", GLOW, ICE_DEEP, { 0.38, 0.12 }, { 0, 5.28, -0.86 })
		for _, side in { -1, 1 } do
			pen.block(
				"Head",
				GLOW,
				{ 0.15, 0.15, 0.1 },
				{ side * 0.5, 5.26, -0.65 },
				{ 0, side * -38, 45 }
			)
		end
	end)
end

local function drawFace(pen: OutfitPen.Pen)
	-- Les yeux cyan se posent sur ceux de l'avatar.
	pen.name("GlowingEye")
	pen.glow(function()
		for _, side in { -1, 1 } do
			pen.ball("Head", EYE_RIM, { 0.24, 0.35, 0.08 }, { side * 0.23, 4.7, -0.6 })
			pen.ball("Head", EYE, { 0.16, 0.26, 0.08 }, { side * 0.23, 4.7, -0.63 })
		end
	end)

	pen.name("Hair")
	pen.ball("Head", HAIR, { 1.54, 1.5, 1.34 }, { 0, 4.54, 0.16 })
	for _, side in { -1, 1 } do
		pen.ball("Head", HAIR, { 0.32, 1.16, 0.52 }, { side * 0.66, 4.34, -0.32 })
		-- Une mèche à facettes sur chaque tempe.
		pen.spike(
			"Head",
			HAIR,
			HAIR_SHADE,
			{ 0.24, 0.9, 0.2 },
			{ side * 0.63, 4.6, -0.5 },
			{ 0, 0, 180 }
		)
	end

	pen.name("Beard")
	pen.ball("Head", HAIR, { 1.2, 0.58, 0.54 }, { 0, 3.97, -0.46 })
	-- Mèches de glace, de plus en plus courtes vers les joues.
	for index = -2, 2 do
		local away = math.abs(index)
		pen.crystal(
			"Head",
			HAIR,
			HAIR_SHADE,
			{ 0.5 - away * 0.05, 0.98 - away * 0.17, 0 },
			{ index * 0.25, 4.08 + away * 0.02, -0.7 + away * 0.08 },
			{ 0, 0, 180 + index * 5 },
			true
		)
	end

	pen.name("Mustache")
	for _, side in { -1, 1 } do
		pen.ball(
			"Head",
			HAIR,
			{ 0.4, 0.17, 0.2 },
			{ side * 0.16, 4.37, -0.63 },
			{ 0, 0, side * -14 }
		)
		pen.spike(
			"Head",
			HAIR,
			HAIR_SHADE,
			{ 0.15, 0.36, 0.14 },
			{ side * 0.28, 4.36, -0.64 },
			{ 0, 0, side * -118 }
		)
	end
	pen.name("Eyebrow")
	for _, side in { -1, 1 } do
		pen.block(
			"Head",
			HAIR,
			{ 0.38, 0.13, 0.18 },
			{ side * 0.25, 4.96, -0.61 },
			{ 0, 0, side * 16 }
		)
	end
end

local function drawChest(pen: OutfitPen.Pen)
	pen.name("Breastplate")
	pen.slab("UpperTorso", STEEL, { 2.06, 1.66, 1.14 }, { 0, 3.2, 0 })
	pen.block("UpperTorso", DARK_STEEL, { 1.36, 0.8, 0.1 }, { 0, 2.76, -0.55 })
	pen.cylinder("UpperTorso", SILVER, { 1.1, 0.2 }, { 0, 3.98, -0.06 })
	for _, side in { -1, 1 } do
		-- Plaque de poitrine, puis les lames du ventre, toutes en pointe vers le bas.
		pen.block(
			"UpperTorso",
			STEEL,
			{ 0.98, 0.62, 0.16 },
			{ side * 0.46, 3.5, -0.56 },
			{ 0, 0, side * 20 }
		)
		for index, y in { 3, 2.74, 2.52 } do
			pen.block(
				"UpperTorso",
				SILVER,
				{ 1.06 - index * 0.14, 0.08, 0.14 },
				{ side * (0.52 - index * 0.06), y + 0.02, if index == 1 then -0.61 else -0.58 },
				{ 0, 0, side * 22 }
			)
		end
	end

	pen.name("ChestGem")
	pen.spike("UpperTorso", SILVER, STEEL, { 0.62, 0.52, 0.16 }, { 0, 3.06, -0.62 })
	pen.spike("UpperTorso", STEEL, SILVER, { 0.62, 0.56, 0.16 }, { 0, 3.06, -0.62 }, { 0, 0, 180 })
	pen.glow(function()
		pen.crystal("UpperTorso", GLOW, ICE_DEEP, { 0.4, 0.38, 0.42 }, { 0, 3.06, -0.6 }, nil, true)
	end)

	pen.name("Rune")
	pen.glow(function()
		for _, side in { -1, 1 } do
			for _, rune in
				{
					{ 0.34, 0.56, 3.36, 24 },
					{ 0.28, 0.66, 3.2, 24 },
					{ 0.16, 0.42, 3.5, -52 },
				}
			do
				pen.block(
					"UpperTorso",
					GLOW,
					{ rune[1], 0.06, 0.06 },
					{ side * rune[2], rune[3], -0.63 },
					{ 0, 0, side * rune[4] }
				)
			end
		end
	end)

	pen.name("Brooch")
	for _, side in { -1, 1 } do
		-- Deux carrés croisés font une étoile à huit branches.
		for _, degrees in { 0, 45 } do
			pen.block(
				"UpperTorso",
				SILVER,
				{ 0.34, 0.34, 0.12 },
				{ side * 0.72, 3.78, -0.7 },
				{ 0, 0, degrees }
			)
		end
		pen.glow(function()
			addDiamond(pen, "UpperTorso", GLOW, { 0.17, 0.1 }, { side * 0.72, 3.78, -0.75 })
		end)
	end
end

local function drawBelt(pen: OutfitPen.Pen)
	pen.name("Belt")
	pen.block("LowerTorso", CLOTH, { 2, 0.7, 1.08 }, { 0, 2, 0 })
	pen.slab("LowerTorso", LEATHER, { 2.12, 0.26, 1.22 }, { 0, 2.36, 0 })
	for _, side in { -1, 1 } do
		addDiamond(pen, "LowerTorso", SILVER, { 0.16, 0.1 }, { side * 0.5, 2.36, -0.62 })
	end

	-- Pan de tissu à la couleur du joueur, au bas déchiré.
	pen.name("Tabard")
	pen.block("LowerTorso", "player", { 1, 0.96, 0.08 }, { 0, 1.82, -0.6 })
	for _, strip in { { -0.3, 0.44 }, { 0.02, 0.62 }, { 0.32, 0.36 } } do
		pen.spike(
			"LowerTorso",
			"player",
			"player",
			{ 0.34, strip[2], 0.08 },
			{ strip[1], 1.4, -0.6 },
			{ 0, 0, 180 }
		)
	end

	-- Plaque en pointe et boucle en étoile.
	pen.name("BeltBuckle")
	pen.spike("LowerTorso", SILVER, STEEL, { 0.66, 0.54, 0.12 }, { 0, 2.24, -0.66 }, { 0, 0, 180 })
	for _, degrees in { 0, 45 } do
		pen.block("LowerTorso", SILVER, { 0.44, 0.44, 0.14 }, { 0, 2.36, -0.67 }, { 0, 0, degrees })
	end
	pen.glow(function()
		pen.gem("LowerTorso", GLOW, ICE_DEEP, { 0.4, 0.14 }, { 0, 2.36, -0.74 })
	end)

	pen.name("FurTrim")
	for _, side in { -1, 1 } do
		for index, place in { { 0.58, 2.02 }, { 0.68, 1.62 }, { 0.8, 1.2 } } do
			pen.ball(
				"LowerTorso",
				if index % 2 == 0 then FUR_SHADE else FUR,
				{ 0.32, 0.62, 0.34 },
				{ side * place[1], place[2], -0.58 },
				{ 0, 0, side * 14 }
			)
		end
	end
end

local function drawCape(pen: OutfitPen.Pen)
	pen.name("Cape")
	for index = -2, 2 do
		local depth = math.abs(index) * 0.12
		pen.cylinder(
			"UpperTorso",
			if index % 2 == 0 then NIGHT else NIGHT_SHADE,
			{ 0.7, 3.2 },
			{ index * 0.6, 2.3, 0.94 - depth },
			{ -8, 0, index * 5.5 }
		)
	end

	-- Blason à la couleur du joueur, pour le reconnaître de dos.
	pen.name("CapeCrest")
	addDiamond(pen, "UpperTorso", SILVER, { 1.24, 0.1 }, { 0, 2.66, 1.27 }, -8)
	addDiamond(pen, "UpperTorso", "player", { 1.08, 0.12 }, { 0, 2.66, 1.28 }, -8)
	pen.gem("UpperTorso", ICE_LIGHT, ICE_DEEP, { 0.5, 0.16 }, { 0, 2.66, 1.34 }, { -8, 180, 0 })

	pen.name("CapeFur")
	for index = -2, 2 do
		pen.ball(
			"UpperTorso",
			if index % 2 == 0 then FUR else FUR_SHADE,
			{ 0.94, 0.5, 0.78 },
			{ index * 0.76, 0.74, 1.18 - math.abs(index) * 0.12 },
			{ 0, 0, index * 5 }
		)
	end
	for _, side in { -1, 1 } do
		for _, place in { { 1.36, 2.9, 0.62 }, { 1.58, 1.66, 0.76 } } do
			pen.ball(
				"UpperTorso",
				FUR,
				{ 0.4, 1.7, 0.56 },
				{ side * place[1], place[2], place[3] },
				{ -8, 0, side * 11 }
			)
		end
	end

	-- La neige tombe du col.
	pen.name("FurCollar")
	pen.ring(
		"UpperTorso",
		FUR,
		{ count = 8, x = 0.94, z = 0.68, from = 48, to = 312 },
		{ 0.74, 0.66, 0.6 },
		{ 0, 4, 0.06 }
	)
	pen.effect("snow", function()
		pen.block("UpperTorso", FUR, { 1.4, 0.3, 0.3 }, { 0, 3.92, 0.5 })
	end)
end

local function drawArms(pen: OutfitPen.Pen)
	pen.name("Sleeve")
	pen.ball("UpperArm", CLOTH, { 0.98, 1.4, 0.98 }, { 1.5, 3.34, 0 })
	pen.ball("LowerArm", CLOTH, { 0.98, 1.1, 0.98 }, { 1.5, 2.9, 0 })

	-- Épaulière : coque, rebord levé près du cou, et lames qui couvrent le bras.
	pen.name("Pauldron")
	pen.ball("UpperArm", STEEL, { 1.4, 1, 1.42 }, { 1.58, 3.8, 0 })
	pen.spike("UpperArm", SILVER, STEEL, { 1.5, 0.94, 0.14 }, { 1.12, 3.82, 0 }, { 0, 90, 8 })
	pen.cylinder("UpperArm", STEEL, { 1.28, 0.44 }, { 1.55, 3.46, 0 }, { 0, 0, -8 })
	pen.cylinder("UpperArm", SILVER, { 1.4, 0.08 }, { 1.55, 3.5, 0 }, { 0, 0, -8 })
	pen.cylinder("UpperArm", SILVER, { 1.34, 0.08 }, { 1.55, 3.24, 0 }, { 0, 0, -8 })
	pen.block("UpperArm", SILVER, { 0.36, 0.36, 0.12 }, { 1.44, 3.92, -0.66 }, { 10, 0, 45 })
	pen.glow(function()
		pen.block("UpperArm", GLOW, { 0.24, 0.24, 0.12 }, { 1.44, 3.93, -0.69 }, { 10, 0, 45 })
	end)

	pen.name("ShoulderCrystal")
	pen.column("UpperArm", ICE_LIGHT, ICE, { 0.62, 0.66, 0.66 }, { 1.52, 3.94, 0 }, { 0, 0, -14 })
	pen.column("UpperArm", ICE_LIGHT, ICE, { 0.54, 0.6, 0.5 }, { 1.72, 3.9, -0.1 }, { 0, 0, -46 })
	pen.column("UpperArm", ICE, ICE_DEEP, { 0.46, 0.4, 0.42 }, { 1.78, 3.78, 0.12 }, { 0, 0, -80 })
	pen.crystal("UpperArm", ICE, ICE_DEEP, { 0.46, 0.84, 0 }, { 1.66, 3.92, -0.3 }, { -32, 0, -24 })

	pen.name("Bracer")
	pen.ball("LowerArm", FUR, { 1.22, 0.42, 1.22 }, { 1.5, 3, 0 })
	pen.cylinder("LowerArm", STEEL, { 1.04, 0.56 }, { 1.5, 2.66, 0 })
	pen.cylinder("LowerArm", LEATHER, { 1.1, 0.14 }, { 1.5, 2.66, 0 })
	pen.spike("LowerArm", SILVER, STEEL, { 0.7, 0.9, 0.14 }, { 2, 2.44, 0 }, { 0, 90, 0 })
	pen.crystal("LowerArm", ICE_LIGHT, ICE, { 0.38, 0.7, 0 }, { 2.02, 2.6, 0 }, { 0, 0, -10 })

	pen.name("Gauntlet")
	pen.block("Hand", DARK_STEEL, { 0.66, 0.5, 0.72 }, { 1.5, 2.16, 0 })
	pen.block("Hand", STEEL, { 0.8, 0.18, 0.86 }, { 1.5, 2.34, 0 })
	for index = -1, 1 do
		pen.block(
			"LeftHand",
			SILVER,
			{ 0.24, 0.32, 0.22 },
			{ -1.72, 1.94, index * 0.24 },
			{ 0, 0, 12 }
		)
	end
	pen.block("LeftHand", SILVER, { 0.2, 0.34, 0.2 }, { -1.2, 2.04, -0.26 }, { 0, 0, -20 })
end

local function drawLegs(pen: OutfitPen.Pen)
	pen.name("LegCloth")
	pen.ball("UpperLeg", CLOTH, { 1, 1.7, 1 }, { 0.51, 1.64, 0 })
	pen.name("HipPlate")
	for index, y in { 1.98, 1.66 } do
		local x, z = 0.88 + index * 0.05, -0.44 - index * 0.04
		pen.block("UpperLeg", STEEL, { 0.62, 0.4, 0.14 }, { x, y, z }, { -8, -38, 8 })
		pen.block(
			"UpperLeg",
			SILVER,
			{ 0.68, 0.07, 0.18 },
			{ x + 0.02, y - 0.2, z },
			{ -8, -38, 8 }
		)
	end

	pen.name("Greave")
	pen.cylinder("LowerLeg", STEEL, { 1, 0.86 }, { 0.52, 0.66, 0 })
	pen.spike("LowerLeg", SILVER, STEEL, { 0.5, 0.7, 0.14 }, { 0.52, 0.96, -0.48 }, { 0, 0, 180 })
	pen.cylinder("LowerLeg", SILVER, { 1.08, 0.08 }, { 0.52, 0.44, 0 })
	pen.name("KneeCrystal")
	addDiamond(pen, "LowerLeg", SILVER, { 0.54, 0.16 }, { 0.52, 1.12, -0.46 })
	pen.glow(function()
		pen.gem("LowerLeg", GLOW, ICE_DEEP, { 0.58, 0.26 }, { 0.52, 1.12, -0.53 })
	end)

	pen.name("Boot")
	pen.block("Foot", DARK_STEEL, { 0.97, 0.18, 1.62 }, { 0.53, 0.09, -0.28 })
	pen.block("Foot", STEEL, { 0.9, 0.34, 0.9 }, { 0.53, 0.34, 0.02 })
	pen.block("Foot", SILVER, { 0.95, 0.38, 0.1 }, { 0.53, 0.34, -0.36 })
	pen.name("BootIce")
	pen.pyramid("Foot", ICE_LIGHT, ICE, { 0.9, 0.4, 1.36 }, { 0.53, 0.17, -0.4 }, nil, 2)
end

-- Du sol jusqu'au-dessus de la couronne. Les hauteurs se comptent depuis la main.
local function drawStaff(pen: OutfitPen.Pen)
	local hand = "RightHand"
	pen.name("Staff")
	pen.cylinder(hand, DARK_STEEL, { 0.2, 5.4 }, { 0, -0.35, 0 })
	pen.cylinder(hand, DARK_STEEL, { 0.28, 1 }, { 0, 1.7, 0 })
	pen.cylinder(hand, NIGHT, { 0.27, 1.1 }, { 0, 0, 0 })
	-- Ruban d'argent enroulé autour du manche.
	for index, height in { -2.4, -1.7, -1, 0.9, 1.45, 2 } do
		pen.cylinder(
			hand,
			SILVER,
			{ 0.36, 0.09 },
			{ 0, height, 0 },
			{ if index % 2 == 0 then 14 else -14, 0, 26 }
		)
	end
	pen.name("Gauntlet")
	for index = -1, 1 do
		pen.block(hand, SILVER, { 0.62, 0.2, 0.3 }, { 0, index * 0.23, -0.34 })
	end

	pen.name("StaffHorn")
	for _, side in { -1, 1 } do
		pen.block(hand, STEEL, { 0.24, 0.66, 0.24 }, { side * 0.25, 2.42, 0 }, { 0, 0, side * -50 })
		pen.block(hand, STEEL, { 0.24, 0.62, 0.22 }, { side * 0.56, 2.86, 0 }, { 0, 0, side * -8 })
		-- Pointe recourbée vers l'intérieur, barbe vers l'extérieur et glaçon dessous.
		pen.spike(
			hand,
			SILVER,
			STEEL,
			{ 0.32, 0.92, 0.18 },
			{ side * 0.58, 3.08, 0 },
			{ 0, 0, side * 15 }
		)
		pen.spike(
			hand,
			SILVER,
			STEEL,
			{ 0.3, 0.34, 0.16 },
			{ side * 0.62, 2.76, 0 },
			{ 0, 0, side * -75 }
		)
		pen.spike(
			hand,
			ICE_LIGHT,
			ICE,
			{ 0.13, 0.36, 0.13 },
			{ side * 0.48, 2.5, 0 },
			{ 0, 0, 180 }
		)
	end

	-- Gros cristal serti, d'où partent la lumière et les étincelles.
	pen.name("StaffCrystal")
	pen.glow(function()
		pen.effect("magic", function()
			pen.block(hand, ICE_LIGHT, { 0.46, 0.46, 0.46 }, { 0, 2.98, 0 }, { 45, 0, 0 })
		end)
		pen.block(hand, GLOW, { 0.46, 0.46, 0.46 }, { 0, 2.98, 0 }, { 0, 45, 0 })
	end)
	pen.block(hand, ICE, { 0.46, 0.46, 0.46 }, { 0, 2.98, 0 }, { 0, 0, 45 })
	pen.glow(function()
		pen.crystal(hand, GLOW, ICE, { 0.34, 0.5, 0.34 }, { 0, 3.9, 0 })
		addDiamond(pen, hand, GLOW, { 0.17, 0.3 }, { 0, 2.24, 0 })
	end)
	pen.name("StaffPoint")
	pen.cylinder(hand, SILVER, { 0.34, 0.16 }, { 0, -2.98, 0 })
	pen.crystal(hand, ICE_LIGHT, ICE, { 0.36, 0.62, 0 }, { 0, -3.02, 0 }, { 0, 0, 180 })
end

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create(MATERIALS)
	drawCrown(pen)
	drawFace(pen)
	drawChest(pen)
	drawBelt(pen)
	drawCape(pen)
	drawArms(pen)
	drawLegs(pen)
	pen.hold(function()
		drawStaff(pen)
	end)
	return pen.pieces
end
