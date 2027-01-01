--!strict
-- Tenues des joueurs, décrites en petits blocs posés sur les membres. Chacune garde des éléments à
-- la couleur du joueur : deux joueurs qui portent la même restent faciles à distinguer.

-- Un bloc posé sur un membre. `size` et `at` sont des parts de la taille du membre : 1 = aussi
-- grand que lui, 0 = au milieu. L'avant du joueur est vers -Z.
export type Piece = {
	limb: string,
	size: { x: number, y: number, z: number },
	at: { x: number, y: number, z: number },
	-- Couleur, ou "player" et "playerShade" pour celle du joueur et sa version plus sombre.
	color: string,
}
export type Outfit = {
	id: string,
	-- Couleurs du torse et des bras, puis des jambes.
	top: string,
	legs: string,
	-- Accessoires de l'avatar qui traverseraient la coiffe, par point d'attache sur la tête.
	hides: { string },
	pieces: { Piece },
}

local HAT = { "HatAttachment" }
local HOOD = { "HatAttachment", "HairAttachment" }

-- Membres qui existent à gauche et à droite : un bloc donné une fois est posé des deux côtés.
local PAIRED = {
	UpperArm = true,
	LowerArm = true,
	Hand = true,
	UpperLeg = true,
	LowerLeg = true,
	Foot = true,
}

local Outfits = {}

-- Taille, puis place si le bloc n'est pas au milieu du membre.
local function block(limb: string, color: string, size: { number }, at: { number }?): Piece
	local place = at or { 0, 0, 0 }
	return {
		limb = limb,
		size = { x = size[1], y = size[2], z = size[3] },
		at = { x = place[1], y = place[2], z = place[3] },
		color = color,
	}
end

local function create(
	id: string,
	top: string,
	legs: string,
	hides: { string },
	blocks: { Piece }
): Outfit
	local pieces: { Piece } = {}
	for _, piece in blocks do
		if PAIRED[piece.limb] then
			for _, side in { "Left", "Right" } do
				local copy = table.clone(piece)
				copy.limb = side .. piece.limb
				table.insert(pieces, copy)
			end
		else
			table.insert(pieces, piece)
		end
	end
	return { id = id, top = top, legs = legs, hides = hides, pieces = pieces }
end

-- Tenue gratuite. Roblox donne au bassin la couleur du torse : un bloc y prolonge le pantalon.
Outfits.lumberjack = create("lumberjack", "player", "2f3d5c", {}, {
	-- Carreaux de la chemise.
	block("UpperTorso", "playerShade", { 1.02, 0.13, 1.04 }, { 0, 0.22, 0 }),
	block("UpperTorso", "playerShade", { 1.02, 0.13, 1.04 }, { 0, -0.2, 0 }),
	block("UpperTorso", "playerShade", { 0.08, 1.01, 1.03 }),
	block("UpperArm", "playerShade", { 1.03, 0.2, 1.03 }, { 0, -0.1, 0 }),
	block("LowerArm", "playerShade", { 1.03, 0.2, 1.03 }),
	-- Bretelles et ceinture.
	block("UpperTorso", "5a3a22", { 0.1, 1.02, 1.08 }, { -0.27, 0, 0 }),
	block("UpperTorso", "5a3a22", { 0.1, 1.02, 1.08 }, { 0.27, 0, 0 }),
	block("LowerTorso", "2f3d5c", { 1.03, 1.04, 1.05 }),
	block("LowerTorso", "5a3a22", { 1.05, 0.5, 1.09 }, { 0, 0.28, 0 }),
	block("LowerTorso", "e0b04a", { 0.16, 0.55, 0.1 }, { 0, 0.28, -0.53 }),
	-- Gants et bottes.
	block("Hand", "c9a063", { 1.06, 1.2, 1.06 }),
	block("LowerLeg", "3b2618", { 1.06, 0.45, 1.08 }, { 0, -0.3, 0 }),
	block("Foot", "3b2618", { 1.08, 1.1, 1.14 }),
})

-- Tenues vendues dans la boutique, dans l'ordre affiché.
Outfits.shop = {
	create("trapper", "7a5230", "4b3a2b", HOOD, {
		-- Manteau bordé de fourrure, mitaines et ceinture à la couleur du joueur.
		block("UpperTorso", "d0c1a3", { 0.34, 1.03, 1.06 }),
		block("UpperTorso", "d0c1a3", { 1.06, 0.22, 1.16 }, { 0, 0.44, 0 }),
		block("UpperTorso", "player", { 1.05, 0.2, 1.12 }, { 0, -0.36, 0 }),
		block("LowerTorso", "7a5230", { 1.06, 1.3, 1.1 }),
		block("LowerArm", "d0c1a3", { 1.08, 0.25, 1.1 }, { 0, -0.35, 0 }),
		block("Hand", "player", { 1.08, 1.3, 1.08 }),
		block("UpperLeg", "d0c1a3", { 1.07, 0.2, 1.1 }, { 0, 0.3, 0 }),
		block("LowerLeg", "5a3a22", { 1.08, 0.6, 1.1 }, { 0, -0.2, 0 }),
		block("LowerLeg", "d0c1a3", { 1.14, 0.16, 1.16 }, { 0, 0.12, 0 }),
		block("Foot", "3b2618", { 1.1, 1.1, 1.16 }),
		-- Chapka qui couvre les oreilles et la nuque, avec une queue dans le dos.
		block("Head", "7a5230", { 1.12, 0.4, 1.12 }, { 0, 0.5, 0 }),
		block("Head", "d0c1a3", { 1.18, 0.24, 1.2 }, { 0, 0.3, 0 }),
		block("Head", "7a5230", { 0.14, 0.75, 0.6 }, { -0.56, 0, 0.08 }),
		block("Head", "7a5230", { 0.14, 0.75, 0.6 }, { 0.56, 0, 0.08 }),
		block("Head", "7a5230", { 1.12, 0.75, 0.14 }, { 0, 0, 0.56 }),
		block("Head", "4b3a2b", { 0.28, 0.9, 0.3 }, { 0.3, 0.3, 0.75 }),
	}),
	create("explorer", "f07818", "26282e", HOOD, {
		-- Parka orange. Les bandes et le sac à dos sont à la couleur du joueur.
		block("UpperTorso", "26282e", { 0.06, 1.02, 1.05 }),
		block("UpperTorso", "player", { 1.03, 0.24, 1.07 }, { 0, -0.08, 0 }),
		block("UpperTorso", "player", { 0.8, 0.95, 0.6 }, { 0, 0, 0.8 }),
		block("UpperTorso", "26282e", { 0.5, 0.4, 0.2 }, { 0, -0.15, 1.15 }),
		block("LowerTorso", "f07818", { 1.05, 1.1, 1.08 }),
		block("LowerTorso", "26282e", { 1.07, 0.5, 1.12 }, { 0, -0.1, 0 }),
		block("LowerArm", "player", { 1.03, 0.26, 1.05 }, { 0, 0.1, 0 }),
		block("Hand", "26282e", { 1.1, 1.4, 1.1 }, { 0, 0.1, 0 }),
		block("LowerLeg", "c5c2b9", { 1.1, 0.7, 1.12 }, { 0, -0.2, 0 }),
		block("Foot", "50535c", { 1.14, 1.1, 1.2 }),
		-- Capuche bordée de fourrure, et lunettes relevées sur le front.
		block("Head", "f07818", { 1.2, 0.2, 1.1 }, { 0, 0.55, 0.1 }),
		block("Head", "f07818", { 0.14, 1.1, 1 }, { -0.57, 0, 0.14 }),
		block("Head", "f07818", { 0.14, 1.1, 1 }, { 0.57, 0, 0.14 }),
		block("Head", "f07818", { 1.2, 1.1, 0.14 }, { 0, 0, 0.58 }),
		block("Head", "cac2ae", { 1.34, 0.16, 0.18 }, { 0, 0.56, -0.44 }),
		block("Head", "cac2ae", { 0.16, 1.15, 0.18 }, { -0.6, 0, -0.44 }),
		block("Head", "cac2ae", { 0.16, 1.15, 0.18 }, { 0.6, 0, -0.44 }),
		block("Head", "26282e", { 0.96, 0.24, 0.14 }, { 0, 0.34, -0.54 }),
		block("Head", "5cc8ff", { 0.84, 0.16, 0.1 }, { 0, 0.34, -0.6 }),
	}),
	create("penguin", "1d2230", "1d2230", HOOD, {
		-- Ventre blanc.
		block("UpperTorso", "b8c5d3", { 0.72, 1.01, 0.3 }, { 0, -0.06, -0.4 }),
		block("LowerTorso", "b8c5d3", { 0.72, 1.05, 0.3 }, { 0, 0, -0.42 }),
		block("UpperLeg", "b8c5d3", { 0.7, 0.5, 0.3 }, { 0, 0.26, -0.4 }),
		-- Écharpe à la couleur du joueur, avec un pan devant et un derrière.
		block("UpperTorso", "player", { 1.07, 0.26, 1.22 }, { 0, 0.42, 0 }),
		block("UpperTorso", "player", { 0.24, 0.7, 0.14 }, { 0.25, 0.1, -0.6 }),
		block("UpperTorso", "player", { 0.24, 0.9, 0.14 }, { -0.25, 0, 0.58 }),
		-- Palmes.
		block("LowerLeg", "ff9a1f", { 1.05, 0.2, 1.05 }, { 0, -0.4, 0 }),
		block("Foot", "ff9a1f", { 1.2, 1, 1.5 }, { 0, 0, -0.2 }),
		-- Capuche avec un bec et des yeux.
		block("Head", "1d2230", { 1.14, 0.3, 1.14 }, { 0, 0.5, 0 }),
		block("Head", "1d2230", { 0.14, 1.06, 1.1 }, { -0.54, 0.02, 0.02 }),
		block("Head", "1d2230", { 0.14, 1.06, 1.1 }, { 0.54, 0.02, 0.02 }),
		block("Head", "1d2230", { 1.14, 1.06, 0.14 }, { 0, 0.02, 0.54 }),
		block("Head", "ff9a1f", { 0.4, 0.16, 0.5 }, { 0, 0.42, -0.72 }),
		block("Head", "b8c5d3", { 0.14, 0.14, 0.1 }, { -0.32, 0.5, -0.58 }),
		block("Head", "b8c5d3", { 0.14, 0.14, 0.1 }, { 0.32, 0.5, -0.58 }),
	}),
	create("snowman", "b4c6da", "b4c6da", HOOD, {
		-- Boutons de charbon.
		block("UpperTorso", "26282e", { 0.12, 0.15, 0.1 }, { 0, 0.1, -0.53 }),
		block("UpperTorso", "26282e", { 0.12, 0.15, 0.1 }, { 0, -0.24, -0.53 }),
		block("LowerTorso", "26282e", { 0.12, 0.6, 0.1 }, { 0, 0, -0.53 }),
		-- Écharpe à la couleur du joueur.
		block("UpperTorso", "player", { 1.07, 0.26, 1.22 }, { 0, 0.42, 0 }),
		block("UpperTorso", "player", { 0.24, 0.7, 0.14 }, { -0.25, 0.1, -0.6 }),
		block("UpperTorso", "player", { 0.24, 0.9, 0.14 }, { 0.25, 0, 0.58 }),
		-- Bras en bois, et bottes.
		block("LowerArm", "6b4526", { 1.04, 0.3, 1.04 }, { 0, -0.35, 0 }),
		block("Hand", "6b4526", { 1.04, 1.1, 1.04 }),
		block("LowerLeg", "9ea7b0", { 1.06, 0.14, 1.08 }),
		block("Foot", "26282e", { 1.1, 1.1, 1.16 }),
		-- Chapeau haut de forme et nez en carotte.
		block("Head", "26282e", { 1.5, 0.12, 1.5 }, { 0, 0.5, 0 }),
		block("Head", "26282e", { 1.04, 0.7, 1.04 }, { 0, 0.85, 0 }),
		block("Head", "player", { 1.08, 0.2, 1.08 }, { 0, 0.65, 0 }),
		block("Head", "ff8a1e", { 0.14, 0.14, 0.45 }, { 0, -0.04, -0.68 }),
	}),
	create("yeti", "92acc6", "92acc6", HOOD, {
		-- Ventre bleu et touffes de poils.
		block("UpperTorso", "8fbbdc", { 0.66, 0.8, 0.3 }, { 0, -0.1, -0.4 }),
		block("LowerTorso", "b4c6da", { 1.06, 1.3, 1.14 }),
		block("UpperArm", "b4c6da", { 1.14, 0.45, 1.16 }, { 0, 0.3, 0 }),
		block("LowerArm", "b4c6da", { 1.14, 0.5, 1.16 }, { 0, -0.2, 0 }),
		block("LowerLeg", "b4c6da", { 1.14, 0.5, 1.18 }, { 0, -0.1, 0 }),
		-- Écharpe et ceinture à la couleur du joueur.
		block("UpperTorso", "player", { 1.08, 0.26, 1.22 }, { 0, 0.42, 0 }),
		block("LowerTorso", "player", { 1.1, 0.6, 1.2 }, { 0, 0.35, 0 }),
		-- Pattes bleues et griffes.
		block("Hand", "8fbbdc", { 1.1, 1.3, 1.1 }),
		block("Foot", "8fbbdc", { 1.16, 1.2, 1.3 }, { 0, 0, -0.08 }),
		block("Foot", "2c3442", { 0.9, 0.5, 0.3 }, { 0, -0.2, -0.75 }),
		-- Capuche de fourrure à cornes.
		block("Head", "b4c6da", { 1.26, 0.34, 1.24 }, { 0, 0.5, 0.02 }),
		block("Head", "b4c6da", { 0.2, 1.15, 1.1 }, { -0.57, 0, 0.1 }),
		block("Head", "b4c6da", { 0.2, 1.15, 1.1 }, { 0.57, 0, 0.1 }),
		block("Head", "b4c6da", { 1.2, 1.15, 0.2 }, { 0, 0, 0.57 }),
		block("Head", "5c6f86", { 0.2, 0.4, 0.2 }, { -0.45, 0.85, 0 }),
		block("Head", "5c6f86", { 0.2, 0.4, 0.2 }, { 0.45, 0.85, 0 }),
		block("Head", "a1abb5", { 0.14, 0.25, 0.14 }, { -0.5, 1.15, 0 }),
		block("Head", "a1abb5", { 0.14, 0.25, 0.14 }, { 0.5, 1.15, 0 }),
	}),
	create("iceKing", "2a4590", "1c2c5a", HAT, {
		-- Veste à boutons dorés. Le plastron et la cape sont à la couleur du joueur.
		block("UpperTorso", "player", { 0.44, 1.02, 1.05 }),
		block("UpperTorso", "e7be16", { 0.1, 0.12, 0.1 }, { 0, 0.14, -0.54 }),
		block("UpperTorso", "e7be16", { 0.1, 0.12, 0.1 }, { 0, -0.2, -0.54 }),
		block("UpperTorso", "player", { 1.1, 1.9, 0.14 }, { 0, -0.5, 0.66 }),
		block("UpperTorso", "b4c6da", { 1.3, 0.24, 1.5 }, { 0, 0.44, 0 }),
		block("LowerTorso", "2a4590", { 1.05, 1.1, 1.08 }),
		block("LowerTorso", "e7be16", { 1.07, 0.45, 1.12 }, { 0, 0.3, 0 }),
		block("LowerArm", "e7be16", { 1.08, 0.22, 1.1 }, { 0, -0.35, 0 }),
		block("Hand", "b4c6da", { 1.06, 1.2, 1.06 }),
		block("LowerLeg", "98b0cc", { 1.08, 0.6, 1.1 }, { 0, -0.2, 0 }),
		block("Foot", "98b0cc", { 1.1, 1.1, 1.16 }),
		-- Couronne de glace.
		block("Head", "82cce9", { 1.14, 0.2, 1.14 }, { 0, 0.5, 0 }),
		block("Head", "9dc9d9", { 0.2, 0.5, 0.2 }, { 0, 0.8, -0.47 }),
		block("Head", "82cce9", { 0.18, 0.36, 0.2 }, { -0.45, 0.74, -0.47 }),
		block("Head", "82cce9", { 0.18, 0.36, 0.2 }, { 0.45, 0.74, -0.47 }),
		block("Head", "82cce9", { 0.18, 0.36, 0.2 }, { -0.45, 0.74, 0.45 }),
		block("Head", "82cce9", { 0.18, 0.36, 0.2 }, { 0.45, 0.74, 0.45 }),
	}),
}

-- Tenue de ce nom, ou celle de bûcheron.
function Outfits.find(id: string?): Outfit
	for _, outfit in Outfits.shop do
		if outfit.id == id then
			return outfit
		end
	end
	return Outfits.lumberjack
end

-- Première couleur que personne ne porte. nil si elles sont toutes prises.
function Outfits.pickColor(colorCount: number, isWorn: (index: number) -> boolean): number?
	for index = 1, colorCount do
		if not isWorn(index) then
			return index
		end
	end
	return nil
end

return Outfits
