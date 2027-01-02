--!strict
-- Rôdeur : chasseur squelette pris par la glace. Crâne aux yeux lumineux sous une capuche déchirée,
-- cornes et pointes de glace, armure de pierre gravée de runes, chaînes, cape en lambeaux, carquois
-- et arc de glace. Aucune partie ne dépend du joueur : tous les rôdeurs sont identiques.

local OutfitPen = require("./OutfitPen")

local BONE = "b8c6cf"
local BONE_SHADE = "93a6b2"
local VOID = "0b0f16"
local HOOD = "4d443e"
local HOOD_LIGHT = "63574f"
local HOOD_SHADE = "342e2b"
local CLOTH = "1f2126"
local FUR = "c2c0bb"
local FUR_SHADE = "8d8f8f"
local STONE = "5d6a75"
local STONE_LIGHT = "8b98a3"
local STONE_DARK = "3a444e"
local LEATHER = "4b3529"
local CHAIN = "7d858c"
local ICE = "74bce0"
local ICE_LIGHT = "9dcbe0"
local ICE_DEEP = "3f95cc"
local GLOW = "67d0f0"
local EYE = "97c9e0"

local MATERIALS = {
	[STONE] = "Metal",
	[STONE_LIGHT] = "Metal",
	[STONE_DARK] = "Metal",
	[CHAIN] = "Metal",
	[LEATHER] = "Leather",
}

type Triple = { number }
type Pen = OutfitPen.Pen

-- Pointe de glace plate. `size` : largeur, puis hauteur.
local function addShard(pen: Pen, limb: string, size: Triple, at: Triple, turn: Triple)
	pen.spike(limb, ICE_LIGHT, ICE, { size[1], size[2], size[1] * 0.55 }, at, turn)
end

-- Gros cristal, dont une facette sur deux brille.
local function addCrystal(pen: Pen, limb: string, size: Triple, at: Triple, turn: Triple)
	pen.glow(function()
		pen.crystal(limb, GLOW, ICE_DEEP, { size[1], size[2], 0 }, at, turn)
	end)
end

-- Lambeau de tissu qui pend, en pointe en bas. `size` : largeur, hauteur du tissu, puis de la pointe.
local function addRag(pen: Pen, limb: string, color: string, size: Triple, at: Triple, turn: Triple)
	pen.block(limb, color, { size[1], size[2], 0.08 }, at, turn)
	local bottom = OutfitPen.along(at, turn, 0, -size[2] / 2)
	pen.spike(
		limb,
		color,
		color,
		{ size[1], size[3], 0.08 },
		bottom,
		{ turn[1], turn[2], turn[3] + 180 }
	)
end

-- Anneaux vus de face, séparés par des maillons vus de côté.
local function addChain(pen: Pen, limb: string, points: { Triple })
	for index, from in points do
		local to = points[index + 1]
		if to then
			pen.bar(limb, CHAIN, 0.07, from, to)
		end
		pen.cylinder(limb, CHAIN, { 0.21, 0.06 }, from, { 90, 0, 0 })
		pen.cylinder(limb, VOID, { 0.1, 0.07 }, from, { 90, 0, 0 })
	end
end

local function drawSkull(pen: Pen)
	pen.name("Skull")
	pen.ball("Head", VOID, { 1.3, 1.44, 1.16 }, { 0, 4.56, 0.08 })
	pen.ball("Head", BONE, { 1.14, 0.84, 1.06 }, { 0, 4.9, -0.18 })
	pen.ball("Head", BONE_SHADE, { 1.14, 0.94, 1 }, { 0, 4.62, -0.15 })
	-- Fêlure du front.
	pen.block("Head", VOID, { 0.03, 0.2, 0.05 }, { 0.16, 5.1, -0.63 }, { -28, 0, 24 })
	pen.block("Head", VOID, { 0.03, 0.15, 0.05 }, { 0.15, 4.98, -0.68 }, { -14, 0, -32 })

	-- Arcades froncées, pommettes et mâchoire du haut.
	for _, side in { -1, 1 } do
		pen.ball(
			"Head",
			BONE,
			{ 0.56, 0.2, 0.34 },
			{ side * 0.28, 4.86, -0.58 },
			{ 0, side * -14, side * 24 }
		)
		pen.ball(
			"Head",
			BONE,
			{ 0.4, 0.2, 0.34 },
			{ side * 0.38, 4.45, -0.5 },
			{ 0, side * -24, side * 22 }
		)
	end
	pen.block("Head", BONE, { 0.15, 0.34, 0.16 }, { 0, 4.72, -0.63 }, { 10, 0, 0 })
	pen.block("Head", BONE, { 0.56, 0.22, 0.34 }, { 0, 4.34, -0.52 })
	pen.spike("Head", VOID, VOID, { 0.2, 0.22, 0.08 }, { 0, 4.4, -0.68 })

	pen.name("SkullEye")
	for _, side in { -1, 1 } do
		pen.ball(
			"Head",
			VOID,
			{ 0.4, 0.32, 0.2 },
			{ side * 0.25, 4.67, -0.57 },
			{ 0, 0, side * 16 }
		)
	end
	pen.glow(function()
		for _, side in { -1, 1 } do
			pen.ball(
				"Head",
				GLOW,
				{ 0.28, 0.2, 0.14 },
				{ side * 0.25, 4.67, -0.62 },
				{ 0, 0, side * 16 }
			)
			pen.ball("Head", EYE, { 0.13, 0.12, 0.1 }, { side * 0.24, 4.67, -0.67 })
		end
	end)

	-- Gueule ouverte : deux rangées de dents, quatre crocs, et la buée qui en sort.
	pen.name("Jaw")
	pen.effect("mist", function()
		pen.block("Head", VOID, { 0.58, 0.5, 0.26 }, { 0, 4.06, -0.46 })
	end)
	pen.block("Head", BONE, { 0.58, 0.18, 0.4 }, { 0, 3.76, -0.54 })
	pen.ball("Head", BONE, { 0.44, 0.26, 0.34 }, { 0, 3.7, -0.64 })
	for _, side in { -1, 1 } do
		pen.block(
			"Head",
			BONE_SHADE,
			{ 0.12, 0.56, 0.3 },
			{ side * 0.35, 4.1, -0.38 },
			{ 0, 0, side * -8 }
		)
	end
	pen.name("Tooth")
	for _, side in { -1, 1 } do
		for _, x in { 0.06, 0.16 } do
			pen.block("Head", BONE, { 0.08, 0.12, 0.07 }, { side * x, 4.2, -0.66 })
			pen.block("Head", BONE, { 0.08, 0.1, 0.07 }, { side * x, 3.88, -0.7 })
		end
		pen.spike(
			"Head",
			BONE,
			BONE_SHADE,
			{ 0.12, 0.34, 0.11 },
			{ side * 0.26, 4.27, -0.66 },
			{ 0, 0, 180 }
		)
		pen.spike(
			"Head",
			BONE,
			BONE_SHADE,
			{ 0.1, 0.24, 0.1 },
			{ side * 0.24, 3.82, -0.7 },
			{ 0, 0, 0 }
		)
	end
	pen.name("Icicle")
	addShard(pen, "Head", { 0.12, 0.34 }, { -0.14, 3.64, -0.66 }, { 0, 0, 176 })
	addShard(pen, "Head", { 0.1, 0.22 }, { 0.1, 3.62, -0.66 }, { 0, 0, 184 })
end

local function drawHood(pen: Pen)
	pen.name("Hood")
	pen.ball("Head", HOOD_SHADE, { 1.74, 1.76, 1.5 }, { 0, 4.72, 0.26 })
	pen.ball("Head", HOOD, { 1.3, 1, 1.5 }, { 0, 5.22, 0.16 })
	pen.pyramid("Head", HOOD_LIGHT, HOOD, { 1.24, 0.5, 1.5 }, { 0, 5.44, 0.04 })
	-- Bord épais autour du crâne, puis ses déchirures.
	local rim: { Triple } = {
		{ -0.6, 3.98, -0.42 },
		{ -0.8, 4.4, -0.46 },
		{ -0.8, 4.9, -0.5 },
		{ -0.56, 5.34, -0.56 },
		{ 0, 5.58, -0.62 },
	}
	for index = 1, #rim - 1 do
		local from, to = rim[index], rim[index + 1]
		for _, side in { -1, 1 } do
			pen.bar(
				"Head",
				if index % 2 == 0 then HOOD_LIGHT else HOOD,
				0.34,
				{ side * from[1], from[2], from[3] },
				{ side * to[1], to[2], to[3] }
			)
		end
	end
	for _, rag in
		{
			{ -0.42, 5.34, 0.24, 0.28, 24 },
			{ -0.14, 5.46, 0.2, 0.2, 6 },
			{ 0.12, 5.46, 0.26, 0.34, -6 },
			{ 0.44, 5.32, 0.22, 0.24, -26 },
		}
	do
		pen.spike(
			"Head",
			HOOD_LIGHT,
			HOOD,
			{ rag[3], rag[4], 0.1 },
			{ rag[1], rag[2], -0.64 },
			{ 0, 0, 180 + rag[5] }
		)
	end
	-- Pointe de la capuche, qui retombe dans le dos.
	pen.spike("Head", HOOD_LIGHT, HOOD, { 0.9, 0.95, 0.5 }, { 0, 5.24, 0.66 }, { 128, 0, 0 })
	for _, side in { -1, 1 } do
		addRag(
			pen,
			"Head",
			HOOD,
			{ 0.34, 0.4, 0.34 },
			{ side * 0.66, 4.16, -0.5 },
			{ 0, side * -30, side * -8 }
		)
	end
end

local function drawHorns(pen: Pen)
	pen.name("Horn")
	for _, side in { -1, 1 } do
		local path: { Triple } = {
			{ side * 0.6, 5.1, 0.02 },
			{ side * 1, 5.22, -0.06 },
			{ side * 1.28, 5.52, -0.12 },
			{ side * 1.38, 5.9, -0.14 },
		}
		for index, width in { 0.5, 0.44, 0.36 } do
			pen.bar(
				"Head",
				if index == 3 then ICE_LIGHT else ICE,
				width,
				path[index],
				path[index + 1]
			)
		end
		addCrystal(pen, "Head", { 0.44, 0.94 }, { side * 1.38, 5.8, -0.14 }, { 0, 0, side * 20 })
		-- Arêtes dehors, glaçons dessous.
		addShard(pen, "Head", { 0.3, 0.5 }, { side * 1.36, 5.62, -0.12 }, { 0, 0, side * -52 })
		addShard(pen, "Head", { 0.26, 0.4 }, { side * 1.2, 5.4, -0.1 }, { 0, 0, side * -88 })
		addShard(pen, "Head", { 0.22, 0.52 }, { side * 1.16, 5.24, -0.08 }, { 0, 0, 180 })
		addShard(pen, "Head", { 0.18, 0.34 }, { side * 0.94, 5.08, -0.06 }, { 0, 0, 180 })
		addShard(pen, "Head", { 0.26, 0.48 }, { side * 0.62, 5.34, -0.08 }, { 0, 0, side * -10 })
	end
end

local function drawCollar(pen: Pen)
	pen.name("Scarf")
	pen.ring(
		"UpperTorso",
		HOOD_SHADE,
		{ count = 6, x = 0.6, z = 0.4, from = 62, to = 298 },
		{ 0.7, 0.5, 0.5 },
		{ 0, 3.96, -0.06 },
		12
	)
	pen.spike("UpperTorso", HOOD, HOOD_SHADE, { 1, 0.46, 0.2 }, { 0, 3.9, -0.6 }, { -6, 0, 180 })

	pen.name("FurCollar")
	for offset, color in { FUR, FUR_SHADE } do
		pen.ring(
			"UpperTorso",
			color,
			{ count = 6, x = 1.02, z = 0.7, from = 22 + offset * 23, to = 269 + offset * 23 },
			{ 0.6, 0.66, 0.54 },
			{ 0, 4.04, 0.02 },
			10
		)
	end
	for _, side in { -1, 1 } do
		for index, tuft in { { 0.6, 4.06, 6 }, { 0.84, 4.06, 26 }, { 1, 3.92, 50 } } do
			pen.spike(
				"UpperTorso",
				FUR,
				FUR_SHADE,
				{ 0.38, 0.5, 0.34 },
				{ side * tuft[1], tuft[2], -0.76 + index * 0.05 },
				{ -4, 0, 180 - side * tuft[3] }
			)
		end
	end
end

-- Traits d'une rune : milieu, longueur et angle.
local RUNES: { { Triple } } = {
	{ { -0.05, 0.07, 0.2, 40 }, { -0.05, -0.07, 0.2, -40 } },
	{ { 0.04, 0, 0.3, 0 }, { -0.04, 0.1, 0.16, 60 }, { -0.04, -0.06, 0.16, 60 } },
	{ { -0.06, 0, 0.3, 0 }, { 0.03, 0.05, 0.24, -38 }, { 0.08, -0.06, 0.16, 20 } },
}

local function drawChest(pen: Pen)
	pen.name("Breastplate")
	pen.slab("UpperTorso", STONE_DARK, { 2.04, 1.66, 1.1 }, { 0, 3.2, 0 })
	for _, side in { -1, 1 } do
		pen.block(
			"UpperTorso",
			STONE,
			{ 0.96, 0.78, 0.18 },
			{ side * 0.48, 3.42, -0.55 },
			{ 0, 0, side * 7 }
		)
		pen.block(
			"UpperTorso",
			STONE_LIGHT,
			{ 0.98, 0.07, 0.2 },
			{ side * 0.47, 3.03, -0.56 },
			{ 0, 0, side * 7 }
		)
		for _, y in { 2.84, 2.6 } do
			pen.block(
				"UpperTorso",
				if y > 2.7 then STONE else STONE_DARK,
				{ 0.72, 0.2, 0.16 },
				{ side * 0.34, y, -0.54 },
				{ 0, 0, side * 12 }
			)
		end
	end

	-- Deux runes à gauche du joueur, une sous le médaillon.
	pen.name("Rune")
	pen.glow(function()
		for index, place in { { 0.22, 3.3 }, { -0.26, 3.34 }, { -0.62, 3.36 } } do
			for _, line in RUNES[index] do
				pen.block(
					"UpperTorso",
					GLOW,
					{ 0.055, line[3], 0.06 },
					{ place[1] + line[1], place[2] + line[2], -0.64 },
					{ 0, 0, line[4] }
				)
			end
		end
	end)

	-- Hexagone de pierre et son étoile, d'où part la chaîne.
	pen.name("Medallion")
	for _, degrees in { 0, 60, 120 } do
		pen.block(
			"UpperTorso",
			STONE_LIGHT,
			{ 0.26, 0.46, 0.14 },
			{ 0.66, 3.5, -0.68 },
			{ 0, 0, degrees }
		)
	end
	pen.glow(function()
		for _, degrees in { 0, 60, 120 } do
			pen.block(
				"UpperTorso",
				GLOW,
				{ 0.05, 0.3, 0.06 },
				{ 0.66, 3.5, -0.75 },
				{ 0, 0, degrees }
			)
		end
	end)
	pen.name("Chain")
	addChain(pen, "UpperTorso", {
		{ 0.48, 3.26, -0.7 },
		{ 0.2, 3.08, -0.7 },
		{ -0.1, 2.92, -0.7 },
		{ -0.4, 2.8, -0.7 },
		{ -0.76, 2.7, -0.66 },
	})
end

local function drawBelt(pen: Pen)
	pen.name("Belt")
	pen.block("LowerTorso", CLOTH, { 2, 0.72, 1.06 }, { 0, 2.04, 0 })
	pen.slab("LowerTorso", LEATHER, { 2.12, 0.26, 1.2 }, { 0, 2.4, 0 })
	pen.name("BeltChain")
	for _, side in { -1, 1 } do
		addChain(pen, "LowerTorso", {
			{ side * 0.42, 2.26, -0.68 },
			{ side * 0.68, 2.14, -0.66 },
			{ side * 0.94, 2.24, -0.6 },
		})
	end
	pen.name("BeltBuckle")
	pen.block("LowerTorso", STONE_LIGHT, { 0.46, 0.46, 0.14 }, { 0, 2.38, -0.68 }, { 0, 0, 45 })
	pen.gem("LowerTorso", STONE_LIGHT, STONE_DARK, { 0.5, 0.18 }, { 0, 2.38, -0.74 })

	pen.name("Rag")
	for _, rag in
		{
			{ -0.66, 1.84, 0.5, 0.4, -6 },
			{ -0.24, 1.7, 0.76, 0.52, -2 },
			{ 0.2, 1.76, 0.64, 0.66, 3 },
			{ 0.62, 1.86, 0.46, 0.36, 7 },
		}
	do
		addRag(
			pen,
			"LowerTorso",
			if rag[1] < 0 then HOOD else HOOD_LIGHT,
			{ 0.44, rag[3], rag[4] },
			{ rag[1], rag[2], -0.6 },
			{ 0, 0, rag[5] }
		)
	end
end

local function drawBack(pen: Pen)
	-- Lambeaux de plus en plus écartés, de longueurs inégales.
	pen.name("Cape")
	for index, length in { 2.5, 2.9, 2.6, 3, 2.7, 2.4 } do
		local away = index - 3.5
		addRag(
			pen,
			"UpperTorso",
			if index % 2 == 0 then HOOD else HOOD_SHADE,
			{ 0.74, length, 0.5 + (index % 3) * 0.14 },
			{ away * 0.56, 3.9 - length / 2, 0.96 - math.abs(away) * 0.08 },
			{ -9, 0, away * 7 }
		)
		if index % 2 == 0 then
			pen.spike(
				"UpperTorso",
				HOOD_LIGHT,
				HOOD,
				{ 0.32, 0.6, 0.06 },
				{ away * 0.66, 1.5 + (index % 2) * 0.3, 1.18 - math.abs(away) * 0.08 },
				{ -9, 0, 180 + away * 9 }
			)
		end
	end

	-- Carquois en travers du dos, flèches vers l'épaule droite.
	local at, turn = { 0.5, 3.3, 1.2 }, { 0, 0, -24 }
	local function place(x: number, y: number, z: number?): Triple
		return OutfitPen.along(at, turn, x, y, z)
	end
	pen.name("Quiver")
	pen.cylinder("UpperTorso", LEATHER, { 0.66, 1.7 }, at, turn)
	for _, y in { -0.8, 0.1, 0.82 } do
		pen.cylinder("UpperTorso", STONE_LIGHT, { 0.74, 0.12 }, place(0, y), turn)
	end
	pen.name("QuiverArrow")
	for _, arrow in { { -0.18, 1.74, 0.06 }, { 0.06, 1.98, -0.1 }, { 0.22, 1.66, 0.1 } } do
		local x, top, z = arrow[1], arrow[2], arrow[3]
		pen.cylinder("UpperTorso", BONE_SHADE, { 0.07, 1.2 }, place(x, top - 0.6, z), turn)
		pen.glow(function()
			for _, side in { -1, 1 } do
				pen.block(
					"UpperTorso",
					if side < 0 then GLOW else ICE_LIGHT,
					{ 0.16, 0.46, 0.04 },
					place(x + side * 0.09, top - 0.14, z),
					{ 0, 0, turn[3] + side * -16 }
				)
			end
		end)
	end
end

local function drawArms(pen: Pen)
	pen.name("Sleeve")
	pen.ball("UpperArm", CLOTH, { 1, 1.4, 1 }, { 1.5, 3.34, 0 })
	pen.ball("LowerArm", CLOTH, { 1, 1.1, 1 }, { 1.5, 2.9, 0 })

	-- Trois plaques de pierre ébréchées, l'une sur l'autre.
	pen.name("Pauldron")
	pen.pyramid(
		"UpperArm",
		STONE_LIGHT,
		STONE,
		{ 1.5, 0.62, 1.56 },
		{ 1.56, 3.84, 0 },
		{ 0, 0, -10 }
	)
	pen.block("UpperArm", STONE, { 1.38, 0.26, 1.42 }, { 1.58, 3.74, 0 }, { 0, 0, -10 })
	pen.block("UpperArm", STONE_LIGHT, { 1.3, 0.08, 1.46 }, { 1.62, 3.6, 0 }, { 0, 0, -12 })
	pen.block("UpperArm", STONE, { 1.22, 0.24, 1.34 }, { 1.6, 3.48, 0 }, { 0, 0, -14 })
	pen.block("UpperArm", STONE_LIGHT, { 1.16, 0.08, 1.3 }, { 1.58, 3.34, 0 }, { 0, 0, -12 })
	pen.block("UpperArm", STONE_DARK, { 1.1, 0.22, 1.22 }, { 1.56, 3.22, 0 }, { 0, 0, -12 })
	pen.spike(
		"UpperArm",
		STONE_LIGHT,
		STONE,
		{ 0.5, 0.42, 0.14 },
		{ 1.56, 3.56, -0.7 },
		{ 0, 0, 172 }
	)

	pen.name("ShoulderIce")
	addCrystal(pen, "UpperArm", { 0.5, 1.06 }, { 1.46, 4.06, 0.1 }, { 0, 0, 2 })
	addCrystal(pen, "UpperArm", { 0.46, 1 }, { 1.78, 3.94, -0.04 }, { 0, 0, -32 })
	addShard(pen, "UpperArm", { 0.36, 0.76 }, { 1.98, 3.8, 0 }, { 0, 0, -62 })
	addShard(pen, "UpperArm", { 0.32, 0.66 }, { 1.24, 4.06, -0.1 }, { 0, 0, 22 })
	addShard(pen, "UpperArm", { 0.34, 0.66 }, { 1.56, 4, -0.4 }, { -38, 0, -14 })
	addShard(pen, "UpperArm", { 0.28, 0.5 }, { 1.86, 3.84, -0.42 }, { -40, 0, -48 })

	pen.name("Bracer")
	pen.cylinder("UpperArm", LEATHER, { 1.08, 0.12 }, { 1.5, 3.06, 0 })
	pen.ball("LowerArm", FUR, { 1.26, 0.4, 1.26 }, { 1.5, 2.96, 0 })
	pen.block("LowerArm", STONE, { 1.04, 0.62, 1.04 }, { 1.5, 2.62, 0 })
	pen.block("LowerArm", STONE_LIGHT, { 1.12, 0.1, 1.12 }, { 1.5, 2.88, 0 })
	pen.block("LowerArm", STONE_DARK, { 1.1, 0.1, 1.1 }, { 1.5, 2.36, 0 })
	pen.block("LowerArm", STONE_LIGHT, { 0.42, 0.42, 0.1 }, { 1.5, 2.62, -0.52 }, { 0, 0, 45 })
	pen.name("BracerIce")
	addShard(pen, "LowerArm", { 0.34, 0.78 }, { 1.98, 2.7, 0 }, { 0, 0, -22 })
	addShard(pen, "LowerArm", { 0.3, 0.62 }, { 2, 2.6, -0.3 }, { -18, 0, -48 })
	addShard(pen, "LowerArm", { 0.3, 0.62 }, { 2, 2.56, 0.24 }, { 18, 0, -56 })

	pen.name("Gauntlet")
	pen.block("Hand", STONE_DARK, { 0.76, 0.46, 0.84 }, { 1.5, 2.16, 0 })
	pen.block("Hand", STONE, { 0.24, 0.4, 0.9 }, { 1.84, 2.12, 0 })
	for index = -1, 1 do
		pen.block(
			"LeftHand",
			STONE,
			{ 0.26, 0.34, 0.24 },
			{ -1.68, 1.92, index * 0.27 },
			{ 0, 0, 14 }
		)
	end
	pen.block("LeftHand", STONE, { 0.22, 0.34, 0.24 }, { -1.18, 2.02, -0.28 }, { 0, 0, -20 })
end

local function drawLegs(pen: Pen)
	pen.name("LegCloth")
	pen.ball("UpperLeg", CLOTH, { 1.02, 1.7, 1.02 }, { 0.51, 1.64, 0 })
	pen.name("HipPlate")
	for index, y in { 1.98, 1.68 } do
		pen.block(
			"UpperLeg",
			if index == 1 then STONE else STONE_DARK,
			{ 0.66, 0.38, 0.14 },
			{ 0.9 + index * 0.04, y, -0.44 - index * 0.04 },
			{ -8, -38, 8 }
		)
	end

	-- Genouillère taillée en losange, pâle comme de la pierre gelée.
	pen.name("KneePlate")
	pen.block("LowerLeg", STONE, { 0.66, 0.66, 0.16 }, { 0.52, 1.14, -0.5 }, { 0, 0, 45 })
	pen.gem("LowerLeg", STONE_LIGHT, STONE, { 0.84, 0.28 }, { 0.52, 1.14, -0.56 })

	pen.name("Greave")
	pen.ball("LowerLeg", FUR, { 1.24, 0.4, 1.24 }, { 0.52, 0.86, 0 })
	pen.block("LowerLeg", STONE, { 1.02, 0.5, 1.04 }, { 0.52, 0.52, 0 })
	pen.block("LowerLeg", STONE_LIGHT, { 1.08, 0.08, 1.1 }, { 0.52, 0.34, 0 })
	pen.name("Boot")
	pen.block("Foot", STONE_DARK, { 1.02, 0.3, 1.56 }, { 0.53, 0.15, -0.24 })
	pen.wedge("Foot", STONE, { 0.9, 0.26, 0.6 }, { 0.53, 0.42, -0.7 })
	pen.spike("Foot", STONE_LIGHT, STONE, { 0.5, 0.5, 0.12 }, { 0.53, 0.3, -0.9 }, { 62, 0, 0 })
	pen.name("BootIce")
	addShard(pen, "LowerLeg", { 0.28, 0.58 }, { 1.02, 0.5, -0.1 }, { 0, 0, -16 })
	addShard(pen, "LowerLeg", { 0.24, 0.42 }, { 1.02, 0.44, -0.38 }, { -12, 0, -34 })
	addShard(pen, "Foot", { 0.22, 0.34 }, { 0.98, 0.24, -0.66 }, { -14, 0, -30 })
end

-- Arc en travers du corps, flèche pointée devant et vers le bas. Les deux directions sont à angle
-- droit, et gardent l'arc loin de la poitrine et du visage.
local ALONG_BOW = { 0.824, 0.566, 0.01 }
local ALONG_ARROW = { 0.3, -0.42, -0.857 }

local function onBow(x: number, y: number): Triple
	return {
		x * ALONG_BOW[1] + y * ALONG_ARROW[1],
		x * ALONG_BOW[2] + y * ALONG_ARROW[2],
		x * ALONG_BOW[3] + y * ALONG_ARROW[3],
	}
end

local function drawBow(pen: Pen)
	local hand = "RightHand"
	-- Pointe de glace qui part d'un point de l'arc vers un autre.
	local function addThorn(width: number, from: Triple, to: Triple)
		local turn, length = OutfitPen.toward(from, to)
		addShard(pen, hand, { width, length }, from, turn)
	end

	pen.name("Bow")
	pen.bar(hand, LEATHER, 0.28, onBow(-0.3, 0), onBow(0.3, 0))
	for _, side in { -1, 1 } do
		local path = { { 0.26, 0 }, { 0.92, 0.1 }, { 1.5, -0.12 }, { 1.92, -0.6 } }
		for index, width in { 0.27, 0.23, 0.18 } do
			local from, to = path[index], path[index + 1]
			pen.bar(
				hand,
				if index == 2 then ICE_LIGHT else ICE,
				width,
				onBow(side * from[1], from[2]),
				onBow(side * to[1], to[2])
			)
		end
		-- Bout recourbé vers l'avant.
		local turn, length = OutfitPen.toward(onBow(side * 1.88, -0.56), onBow(side * 2.46, -0.62))
		addCrystal(pen, hand, { 0.25, length }, onBow(side * 1.88, -0.56), turn)
		addThorn(0.28, onBow(side * 0.56, 0.1), onBow(side * 0.62, 0.56))
		addThorn(0.28, onBow(side * 1.02, 0.1), onBow(side * 1.22, 0.58))
		addThorn(0.24, onBow(side * 1.52, -0.12), onBow(side * 1.88, 0.24))
	end
	local nock = onBow(0, -0.95)
	pen.name("BowString")
	pen.glow(function()
		for _, side in { -1, 1 } do
			pen.bar(hand, ICE_LIGHT, 0.035, onBow(side * 1.94, -0.62), nock)
		end
	end)

	pen.name("Arrow")
	pen.glow(function()
		pen.bar(hand, GLOW, 0.09, nock, onBow(0, 1.6))
	end)
	for _, side in { -1, 1 } do
		addThorn(0.22, onBow(side * 0.05, -0.5), onBow(side * 0.24, -1))
		addThorn(0.2, onBow(side * 0.04, 1.62), onBow(side * 0.3, 1.3))
	end
	local turn = OutfitPen.toward(onBow(0, 1.5), onBow(0, 2.2))
	pen.glow(function()
		pen.crystal(hand, GLOW, ICE, { 0.3, 0.7, 0 }, onBow(0, 1.5), turn)
		pen.effect("magic", function()
			pen.block(hand, EYE, { 0.1, 0.1, 0.1 }, onBow(0, 1.66), turn)
		end)
	end)
	pen.name("Gauntlet")
	for index = -1, 1 do
		pen.block(hand, STONE, { 0.24, 0.2, 0.5 }, { index * 0.26, 0.2, -0.2 })
	end
end

return function(): { OutfitPen.Piece }
	local pen = OutfitPen.create(MATERIALS)
	drawSkull(pen)
	drawHood(pen)
	drawHorns(pen)
	drawCollar(pen)
	drawChest(pen)
	drawBelt(pen)
	drawBack(pen)
	drawArms(pen)
	drawLegs(pen)
	pen.hold(function()
		drawBow(pen)
	end)
	return pen.pieces
end
