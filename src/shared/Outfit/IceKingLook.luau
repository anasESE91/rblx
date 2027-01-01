--!strict
-- Roi des glaces : habit royal bordé d'or, cape à plis, col d'hermine, couronne et épaules en cristal.

local OutfitPen = require("./OutfitPen")

local ROYAL = "2c4a9c"
local NIGHT = "1b2a58"
local GOLD = "e2ae1c"
local ERMINE = "b4c6da"
local SPOT = "22252e"
local ICE = "6cc4ea"
local ICE_LIGHT = "9ccadb"
local ICE_DEEP = "3d8fc8"

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create()

	-- Habit, avec un plastron à la couleur du joueur, des galons et une pierre de glace.
	pen.slab("UpperTorso", ROYAL, { 2.04, 1.66, 1.12 }, { 0, 3.2, 0 })
	pen.block("UpperTorso", "player", { 0.84, 1.6, 0.1 }, { 0, 3.2, -0.56 })
	for _, side in { -1, 1 } do
		pen.block("UpperTorso", GOLD, { 0.09, 1.6, 0.14 }, { side * 0.45, 3.2, -0.57 })
		pen.ball("UpperTorso", GOLD, { 0.17, 0.17, 0.1 }, { side * 0.22, 2.8, -0.63 })
	end
	pen.ball("UpperTorso", GOLD, { 0.5, 0.58, 0.14 }, { 0, 3.4, -0.64 })
	pen.ball("UpperTorso", ICE, { 0.34, 0.42, 0.2 }, { 0, 3.4, -0.68 })
	pen.slab("LowerTorso", ROYAL, { 2.16, 0.9, 1.22 }, { 0, 1.94, 0 })
	pen.block("LowerTorso", NIGHT, { 0.5, 0.84, 0.1 }, { 0, 1.94, -0.6 })
	pen.slab("LowerTorso", GOLD, { 2.2, 0.1, 1.27 }, { 0, 1.52, 0 })
	pen.slab("LowerTorso", GOLD, { 2.18, 0.24, 1.26 }, { 0, 2.4, 0 })
	pen.ball("LowerTorso", ICE, { 0.4, 0.34, 0.2 }, { 0, 2.4, -0.64 })

	-- Cape : cinq plis, clairs et sombres, et un bord d'hermine.
	for index = -2, 2 do
		local color = if index % 2 == 0 then "player" else "playerShade"
		local depth = math.abs(index) * 0.1
		pen.cylinder(
			"UpperTorso",
			color,
			{ 0.62, 3.1 },
			{ index * 0.5, 2.36, 0.9 - depth },
			{ -7, 0, index * 3.5 }
		)
		pen.ball("UpperTorso", ERMINE, { 0.8, 0.44, 0.7 }, { index * 0.6, 0.84, 1.1 - depth })
	end

	-- Col d'hermine tacheté.
	pen.ring(
		"UpperTorso",
		ERMINE,
		{ count = 11, x = 0.98, z = 0.68 },
		{ 0.72, 0.6, 0.54 },
		{ 0, 3.96, 0.02 }
	)
	pen.ring(
		"UpperTorso",
		SPOT,
		-- Jamais devant : deux points noirs y feraient des yeux.
		{ count = 5, x = 1.2, z = 0.92, from = 75, to = 285 },
		{ 0.09, 0.18, 0.1 },
		{ 0, 3.96, 0.02 }
	)

	-- Épaules en cristal, manches et gants.
	pen.ball("UpperArm", ROYAL, { 1.1, 1, 1.12 }, { 1.48, 3.62, 0 })
	pen.cylinder("UpperArm", ROYAL, { 1, 0.74 }, { 1.5, 3.26, 0 })
	pen.cylinder("UpperArm", GOLD, { 1.06, 0.1 }, { 1.5, 3.3, 0 })
	pen.crystal("UpperArm", ICE, { 0.34, 0.62, 0.3 }, { 1.6, 4.14, 0 }, { 0, 0, -16 })
	pen.crystal("UpperArm", ICE_DEEP, { 0.28, 0.5, 0.26 }, { 1.92, 3.94, -0.14 }, { 0, 0, -48 })
	pen.ball("LowerArm", ROYAL, { 1.02, 1.16, 1.02 }, { 1.5, 2.86, 0 })
	pen.cylinder("LowerArm", GOLD, { 1.08, 0.1 }, { 1.5, 2.66, 0 })
	pen.ball("LowerArm", ERMINE, { 1.2, 0.46, 1.2 }, { 1.5, 2.44, 0 })
	pen.ball("Hand", ERMINE, { 0.78, 0.76, 0.88 }, { 1.5, 2.04, -0.02 })
	pen.ball("Hand", ERMINE, { 0.28, 0.46, 0.32 }, { 1.21, 2.12, -0.3 }, { 0, 0, 24 })
	pen.ball("Hand", "player", { 0.22, 0.24, 0.14 }, { 1.56, 2.1, -0.44 })

	-- Bottes de glace.
	pen.cylinder("UpperLeg", NIGHT, { 0.98, 1.2 }, { 0.51, 1.5, 0 })
	pen.ball("LowerLeg", NIGHT, { 0.98, 0.9, 0.98 }, { 0.51, 1.16, 0 })
	pen.cylinder("LowerLeg", ICE_DEEP, { 0.98, 0.72 }, { 0.52, 0.58, 0 })
	pen.cylinder("LowerLeg", GOLD, { 1.06, 0.12 }, { 0.52, 0.94, 0 })
	pen.crystal("LowerLeg", ICE, { 0.3, 0.4, 0.14 }, { 0.52, 0.72, -0.48 })
	pen.ball("Foot", ICE_DEEP, { 0.98, 0.62, 1.46 }, { 0.53, 0.28, -0.2 })
	pen.ball("Foot", GOLD, { 1.06, 0.32, 1.54 }, { 0.53, 0.12, -0.2 })

	-- Couronne : bandeau d'or et sept cristaux, le plus haut devant.
	pen.cylinder("Head", GOLD, { 1.56, 0.3 }, { 0, 5.12, 0 })
	pen.cylinder("Head", NIGHT, { 1.44, 0.34 }, { 0, 5.13, 0 })
	for index = 0, 6 do
		local angle = math.rad(index * 360 / 7)
		local x, z = math.sin(angle), -math.cos(angle)
		local height = if index == 0 then 0.9 elseif index % 2 == 0 then 0.44 else 0.6
		local color = if index == 0 then ICE elseif index % 2 == 0 then ICE_LIGHT else ICE
		pen.crystal(
			"Head",
			color,
			{ 0.34, height, 0.2 },
			{ x * 0.72, 5.2 + height / 2, z * 0.72 },
			{ z * 12, 0, x * -12 }
		)
	end
	pen.ball("Head", "player", { 0.26, 0.26, 0.14 }, { 0, 5.12, -0.8 })
	for _, side in { -1, 1 } do
		pen.ball("Head", ICE, { 0.16, 0.18, 0.12 }, { side * 0.42, 5.12, -0.68 })
	end
	return pen.pieces
end
