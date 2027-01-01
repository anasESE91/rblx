--!strict
-- Tenues des joueurs, décrites en petits blocs posés sur les membres.

-- Un bloc posé sur un membre. `size` et `at` sont des parts de la taille du membre : 1 = aussi
-- grand que lui, 0 = au milieu. L'avant du joueur est vers -Z.
export type Piece = {
	limb: string,
	size: { x: number, y: number, z: number },
	at: { x: number, y: number, z: number }?,
	-- Couleur, ou "shirt" et "shade" pour la chemise du joueur et ses carreaux plus sombres.
	color: string,
}
export type Outfit = {
	id: string,
	-- Couleur des jambes. Le torse et les bras ont celle de la chemise.
	legs: string,
	pieces: { Piece },
}

local LEATHER = "5a3a22"
local BOOTS = "3b2618"
local GLOVES = "c9a063"
local JEANS = "2f3d5c"

local Outfits = {}

-- Le même bloc à gauche et à droite.
local function addPair(pieces: { Piece }, piece: Piece)
	for _, side in { "Left", "Right" } do
		local copy = table.clone(piece)
		copy.limb = side .. piece.limb
		table.insert(pieces, copy)
	end
end

local function createLumberjack(): Outfit
	local pieces: { Piece } = {
		-- Chemise à carreaux.
		{
			limb = "UpperTorso",
			size = { x = 1.02, y = 0.13, z = 1.04 },
			at = { x = 0, y = 0.22, z = 0 },
			color = "shade",
		},
		{
			limb = "UpperTorso",
			size = { x = 1.02, y = 0.13, z = 1.04 },
			at = { x = 0, y = -0.2, z = 0 },
			color = "shade",
		},
		{ limb = "UpperTorso", size = { x = 0.08, y = 1.01, z = 1.03 }, color = "shade" },
		-- Bretelles.
		{
			limb = "UpperTorso",
			size = { x = 0.1, y = 1.02, z = 1.08 },
			at = { x = -0.27, y = 0, z = 0 },
			color = LEATHER,
		},
		{
			limb = "UpperTorso",
			size = { x = 0.1, y = 1.02, z = 1.08 },
			at = { x = 0.27, y = 0, z = 0 },
			color = LEATHER,
		},
		-- Roblox donne au bassin la couleur du torse : ce bloc prolonge le pantalon.
		{ limb = "LowerTorso", size = { x = 1.03, y = 1.04, z = 1.05 }, color = JEANS },
		{
			limb = "LowerTorso",
			size = { x = 1.05, y = 0.5, z = 1.09 },
			at = { x = 0, y = 0.28, z = 0 },
			color = LEATHER,
		},
		{
			limb = "LowerTorso",
			size = { x = 0.16, y = 0.55, z = 0.1 },
			at = { x = 0, y = 0.28, z = -0.53 },
			color = "e0b04a",
		},
	}
	addPair(pieces, {
		limb = "UpperArm",
		size = { x = 1.03, y = 0.2, z = 1.03 },
		at = { x = 0, y = -0.1, z = 0 },
		color = "shade",
	})
	addPair(pieces, {
		limb = "LowerArm",
		size = { x = 1.03, y = 0.2, z = 1.03 },
		at = { x = 0, y = 0, z = 0 },
		color = "shade",
	})
	addPair(pieces, { limb = "Hand", size = { x = 1.06, y = 1.2, z = 1.06 }, color = GLOVES })
	addPair(pieces, {
		limb = "LowerLeg",
		size = { x = 1.06, y = 0.45, z = 1.08 },
		at = { x = 0, y = -0.3, z = 0 },
		color = BOOTS,
	})
	addPair(pieces, { limb = "Foot", size = { x = 1.08, y = 1.1, z = 1.14 }, color = BOOTS })
	return { id = "lumberjack", legs = JEANS, pieces = pieces }
end

-- Tenue de départ, gratuite.
Outfits.lumberjack = createLumberjack()

-- Première couleur de chemise que personne ne porte. nil si elles sont toutes prises.
function Outfits.pickShirt(shirtCount: number, isWorn: (index: number) -> boolean): number?
	for index = 1, shirtCount do
		if not isWorn(index) then
			return index
		end
	end
	return nil
end

return Outfits
