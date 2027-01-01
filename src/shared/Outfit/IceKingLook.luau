--!strict
-- Roi des glaces : armure d'acier gelé, couronne et épaulières en cristaux, barbe blanche, cape bordée
-- de fourrure et sceptre.

local OutfitPen = require("./OutfitPen")

local STEEL = "5d6c7e"
local STEEL_DARK = "39444f"
local STEEL_LIGHT = "8b9db0"
local UNDER = "1c2533"
local LEATHER = "4b3529"
local FUR = "aebfd2"
local HAIR = "b4c6da"
local ICE = "45b9f0"
local ICE_LIGHT = "84cbe8"
local ICE_DEEP = "2c86c8"
-- Facettes sombres de la barbe.
local HAIR_SHADE = "8fa6c0"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Losange : un carré posé sur un coin. `size` : côté, puis épaisseur.
	local function diamond(
		limb: string,
		color: string,
		size: { number },
		at: { number },
		degrees: number?
	)
		local turn = { 0, degrees or 0, 45 }
		pen.block(limb, color, { size[1], size[1], size[2] }, at, turn)
	end

	-- Cuirasse, avec une pointe au milieu, une pierre et des runes.
	pen.slab("UpperTorso", STEEL, { 2.06, 1.66, 1.14 }, { 0, 3.2, 0 })
	pen.block("UpperTorso", STEEL_DARK, { 1.5, 0.72, 0.1 }, { 0, 2.74, -0.56 })
	diamond("UpperTorso", STEEL_LIGHT, { 1.12, 0.1 }, { 0, 3.28, -0.58 })
	diamond("UpperTorso", STEEL, { 0.98, 0.12 }, { 0, 3.28, -0.6 })
	diamond("UpperTorso", STEEL_LIGHT, { 0.44, 0.14 }, { 0, 3.3, -0.64 })
	pen.cylinder("UpperTorso", STEEL_LIGHT, { 1.06, 0.2 }, { 0, 3.98, -0.06 })
	for _, side in { -1, 1 } do
		pen.cylinder(
			"UpperTorso",
			STEEL_LIGHT,
			{ 0.44, 0.16 },
			{ side * 0.74, 3.74, -0.64 },
			{ 90, 0, 0 }
		)
	end
	pen.glow(function()
		diamond("UpperTorso", ICE, { 0.3, 0.2 }, { 0, 3.3, -0.66 })
		for _, side in { -1, 1 } do
			diamond("UpperTorso", ICE, { 0.19, 0.1 }, { side * 0.74, 3.74, -0.72 })
			pen.block(
				"UpperTorso",
				ICE,
				{ 0.4, 0.07, 0.08 },
				{ side * 0.52, 3.46, -0.65 },
				{ 0, 0, side * 28 }
			)
			pen.block(
				"UpperTorso",
				ICE,
				{ 0.3, 0.07, 0.08 },
				{ side * 0.66, 3.2, -0.62 },
				{ 0, 0, side * 28 }
			)
		end
	end)
	pen.ring(
		"UpperTorso",
		FUR,
		{ count = 7, x = 0.94, z = 0.66, from = 50, to = 310 },
		{ 0.82, 0.62, 0.56 },
		{ 0, 3.98, 0.06 }
	)

	-- Ceinture, pan de tissu à la couleur du joueur et bords de fourrure.
	pen.block("LowerTorso", UNDER, { 2, 0.7, 1.08 }, { 0, 2, 0 })
	pen.slab("LowerTorso", LEATHER, { 2.12, 0.26, 1.22 }, { 0, 2.36, 0 })
	pen.block("LowerTorso", "player", { 0.44, 1.34, 0.08 }, { -0.2, 1.62, -0.62 }, { 0, 0, 2 })
	pen.block("LowerTorso", "player", { 0.44, 1.12, 0.08 }, { 0.2, 1.72, -0.64 }, { 0, 0, -2 })
	for _, side in { -1, 1 } do
		pen.ball(
			"LowerTorso",
			FUR,
			{ 0.32, 1.5, 0.34 },
			{ side * 0.62, 1.62, -0.6 },
			{ 0, 0, side * 12 }
		)
	end
	diamond("LowerTorso", STEEL_LIGHT, { 0.52, 0.12 }, { 0, 2.06, -0.68 })
	diamond("LowerTorso", STEEL, { 0.42, 0.14 }, { 0, 2.06, -0.69 })
	diamond("LowerTorso", STEEL_LIGHT, { 0.5, 0.14 }, { 0, 2.36, -0.67 })
	pen.glow(function()
		diamond("LowerTorso", ICE, { 0.28, 0.2 }, { 0, 2.36, -0.7 })
	end)

	-- Cape évasée, visible aussi de face, avec un large bord de fourrure.
	for index = -2, 2 do
		local color = if index % 2 == 0 then "player" else "playerShade"
		local depth = math.abs(index) * 0.12
		pen.cylinder(
			"UpperTorso",
			color,
			{ 0.7, 3.2 },
			{ index * 0.6, 2.3, 0.94 - depth },
			{ -8, 0, index * 5.5 }
		)
		pen.ball(
			"UpperTorso",
			FUR,
			{ 0.94, 0.46, 0.76 },
			{ index * 0.76, 0.74, 1.16 - depth },
			{ 0, 0, index * 5 }
		)
	end
	for _, side in { -1, 1 } do
		pen.ball(
			"UpperTorso",
			FUR,
			{ 0.36, 3, 0.5 },
			{ side * 1.52, 2.1, 0.66 },
			{ -8, 0, side * 11 }
		)
	end

	-- Épaulières en cristaux, brassards et gantelets.
	pen.ball("UpperArm", UNDER, { 0.98, 1.4, 0.98 }, { 1.5, 3.34, 0 })
	pen.ball("UpperArm", STEEL, { 1.36, 1.04, 1.38 }, { 1.56, 3.78, 0 })
	pen.cylinder("UpperArm", STEEL_LIGHT, { 1.36, 0.1 }, { 1.56, 3.64, 0 }, { 0, 0, -8 })
	pen.cylinder("UpperArm", STEEL, { 1.2, 0.22 }, { 1.54, 3.42, 0 }, { 0, 0, -6 })
	pen.ball("LowerArm", UNDER, { 0.98, 1.1, 0.98 }, { 1.5, 2.9, 0 })
	pen.ball("LowerArm", FUR, { 1.2, 0.4, 1.2 }, { 1.5, 3, 0 })
	pen.cylinder("LowerArm", STEEL, { 1.04, 0.56 }, { 1.5, 2.66, 0 })
	pen.cylinder("LowerArm", LEATHER, { 1.1, 0.12 }, { 1.5, 2.68, 0 })
	pen.block("Hand", STEEL_DARK, { 0.68, 0.6, 0.72 }, { 1.5, 2.12, 0 })
	pen.block("Hand", STEEL, { 0.78, 0.18, 0.84 }, { 1.5, 2.32, 0 })
	pen.spike("UpperArm", ICE_LIGHT, ICE, { 0.62, 1.2, 0.46 }, { 1.52, 4.04, 0.06 }, { 0, 0, -10 })
	pen.spike("UpperArm", ICE, ICE_DEEP, { 0.54, 1.1, 0.42 }, { 1.78, 3.98, -0.06 }, { 0, 0, -42 })
	pen.spike("UpperArm", ICE_LIGHT, ICE, { 0.44, 0.8, 0.36 }, { 1.92, 3.8, 0.1 }, { 0, 0, -76 })
	pen.spike("UpperArm", ICE, ICE_DEEP, { 0.4, 0.66, 0.3 }, { 1.62, 4, -0.36 }, { -24, 0, -22 })
	pen.spike("LowerArm", ICE_LIGHT, ICE, { 0.34, 0.7, 0.24 }, { 2, 2.6, 0 }, { 0, 0, -12 })

	-- Jambières et bottes, avec des genouillères de glace.
	pen.ball("UpperLeg", UNDER, { 1, 1.7, 1 }, { 0.51, 1.64, 0 })
	pen.block("UpperLeg", STEEL, { 0.6, 0.74, 0.14 }, { 0.92, 1.84, -0.48 }, { -8, -38, 8 })
	pen.block("UpperLeg", STEEL_LIGHT, { 0.66, 0.1, 0.18 }, { 0.97, 1.5, -0.5 }, { -8, -38, 8 })
	pen.cylinder("LowerLeg", STEEL, { 1, 0.86 }, { 0.52, 0.66, 0 })
	pen.cylinder("LowerLeg", STEEL_LIGHT, { 1.08, 0.1 }, { 0.52, 0.58, 0 })
	diamond("LowerLeg", STEEL_LIGHT, { 0.56, 0.2 }, { 0.52, 1.1, -0.46 })
	pen.block("Foot", STEEL_DARK, { 0.97, 0.22, 1.7 }, { 0.53, 0.11, -0.3 })
	pen.block("Foot", STEEL, { 0.9, 0.34, 0.96 }, { 0.53, 0.36, 0 })
	pen.wedge("Foot", ICE_DEEP, { 0.78, 0.34, 0.6 }, { 0.53, 0.38, -0.76 })
	pen.glow(function()
		diamond("LowerLeg", ICE, { 0.34, 0.24 }, { 0.52, 1.1, -0.5 })
	end)

	-- Cheveux, barbe de glace, moustache et sourcils. Le visage de l'avatar reste visible.
	pen.ball("Head", HAIR, { 1.52, 1.5, 1.34 }, { 0, 4.56, 0.16 })
	pen.ball("Head", HAIR, { 1.16, 0.56, 0.5 }, { 0, 3.97, -0.46 })
	pen.spike("Head", HAIR, HAIR_SHADE, { 0.4, 0.94, 0.34 }, { 0, 4.06, -0.6 }, { 0, 0, 180 })
	for _, side in { -1, 1 } do
		pen.ball("Head", HAIR, { 0.32, 1.1, 0.5 }, { side * 0.64, 4.34, -0.34 })
		pen.spike(
			"Head",
			HAIR,
			HAIR_SHADE,
			{ 0.36, 0.76, 0.32 },
			{ side * 0.27, 4.06, -0.56 },
			{ 0, 0, 180 + side * 7 }
		)
		pen.spike(
			"Head",
			HAIR,
			HAIR_SHADE,
			{ 0.34, 0.58, 0.32 },
			{ side * 0.5, 4.08, -0.46 },
			{ 0, 0, 180 + side * 12 }
		)
		pen.ball(
			"Head",
			HAIR,
			{ 0.42, 0.16, 0.16 },
			{ side * 0.17, 4.38, -0.62 },
			{ 0, 0, side * -16 }
		)
		pen.ball(
			"Head",
			HAIR,
			{ 0.36, 0.11, 0.16 },
			{ side * 0.25, 4.94, -0.6 },
			{ 0, 0, side * 16 }
		)
	end

	-- Couronne : bandeau d'acier, pierres et sept pointes de cristal, la plus haute devant.
	pen.cylinder("Head", STEEL_DARK, { 1.6, 0.4 }, { 0, 5.24, 0 })
	pen.cylinder("Head", STEEL_LIGHT, { 1.68, 0.1 }, { 0, 5.07, 0 })
	diamond("Head", STEEL_LIGHT, { 0.44, 0.12 }, { 0, 5.28, -0.8 })
	pen.glow(function()
		diamond("Head", ICE, { 0.28, 0.18 }, { 0, 5.28, -0.82 })
		for _, side in { -1, 1 } do
			diamond("Head", ICE, { 0.18, 0.12 }, { side * 0.5, 5.25, -0.64 }, side * -38)
		end
	end)
	for index = 0, 6 do
		local degrees = index * 360 / 7
		local x, z = math.sin(math.rad(degrees)), -math.cos(math.rad(degrees))
		local isFront = index == 0 or index == 1 or index == 6
		local height = if index == 0 then 1.15 elseif isFront then 0.85 else 0.66
		local turn = OutfitPen.face(degrees, -9)
		pen.spike("Head", ICE_LIGHT, ICE, { 0.3, height, 0.22 }, { x * 0.74, 5.4, z * 0.74 }, turn)
		-- Monture d'acier des trois pointes de devant.
		if isFront then
			pen.spike(
				"Head",
				STEEL_LIGHT,
				STEEL,
				{ 0.56, height * 0.66, 0.16 },
				{ x * 0.74, 5.4, z * 0.74 },
				turn
			)
		end
	end

	-- Sceptre, du sol jusqu'au-dessus de la couronne.
	pen.hold(function()
		pen.cylinder("RightHand", STEEL_DARK, { 0.2, 5.5 }, { 0, -0.4, 0 })
		pen.cylinder("RightHand", "player", { 0.27, 1.2 }, { 0, 0, 0 })
		-- Doigts refermés sur le manche.
		for index = -1, 1 do
			pen.block("RightHand", STEEL, { 0.6, 0.2, 0.3 }, { 0, index * 0.23, -0.34 })
		end
		for index, height in { -2, -1.1, 0.9, 1.7 } do
			pen.cylinder(
				"RightHand",
				STEEL_LIGHT,
				{ 0.34, 0.1 },
				{ 0, height, 0 },
				{ 0, 0, if index % 2 == 0 then 24 else -24 }
			)
		end
		for _, side in { -1, 1 } do
			pen.block(
				"RightHand",
				STEEL,
				{ 0.2, 0.62, 0.2 },
				{ side * 0.24, 2.44, 0 },
				{ 0, 0, side * -48 }
			)
			pen.block(
				"RightHand",
				STEEL,
				{ 0.2, 0.56, 0.18 },
				{ side * 0.5, 2.86, 0 },
				{ 0, 0, side * -6 }
			)
			pen.crystal(
				"RightHand",
				STEEL_LIGHT,
				{ 0.17, 0.34, 0.15 },
				{ side * 0.46, 3.24, 0 },
				{ 0, 0, side * 20 }
			)
		end
		pen.glow(function()
			pen.ball("RightHand", ICE_LIGHT, { 0.56, 0.56, 0.56 }, { 0, 2.86, 0 })
			diamond("RightHand", ICE, { 0.22, 0.2 }, { 0, 3.5, 0 })
			diamond("RightHand", ICE, { 0.2, 0.26 }, { 0, 2.3, 0 })
			pen.crystal("RightHand", ICE, { 0.24, 0.4, 0.22 }, { 0, -3.3, 0 }, { 0, 0, 180 })
		end)
	end)
	return pen.pieces
end
