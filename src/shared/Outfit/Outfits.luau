--!strict
-- Tenues des joueurs et corps des rôdeurs. Chaque tenue garde des éléments à la couleur du joueur : deux joueurs qui portent la
-- même restent faciles à distinguer. Chaque dessin est dans son propre fichier.

local ExplorerLook = require("./ExplorerLook")
local IceKingLook = require("./IceKingLook")
local LumberjackLook = require("./LumberjackLook")
local OutfitPen = require("./OutfitPen")
local PenguinLook = require("./PenguinLook")
local ProwlerLook = require("./ProwlerLook")
local SnowmanLook = require("./SnowmanLook")
local TrapperLook = require("./TrapperLook")
local YetiLook = require("./YetiLook")

export type Piece = OutfitPen.Piece
export type Outfit = {
	id: string,
	-- Accessoires de l'avatar qui traverseraient la coiffe, par point d'attache sur la tête.
	hides: { string },
	pieces: { Piece },
}

local HOOD = { "HatAttachment", "HairAttachment" }

local Outfits = {}

-- Tenue gratuite.
Outfits.lumberjack = { id = "lumberjack", hides = HOOD, pieces = LumberjackLook() } :: Outfit

-- Corps des rôdeurs, mis par `DarkBody`. Il remplace tout l'avatar : il ne cache donc rien.
Outfits.prowler = { id = "prowler", hides = {}, pieces = ProwlerLook() } :: Outfit

-- Tenues vendues dans la boutique, dans l'ordre affiché.
Outfits.shop = {
	{ id = "trapper", hides = HOOD, pieces = TrapperLook() },
	{ id = "explorer", hides = HOOD, pieces = ExplorerLook() },
	{ id = "penguin", hides = HOOD, pieces = PenguinLook() },
	{ id = "snowman", hides = HOOD, pieces = SnowmanLook() },
	{ id = "yeti", hides = HOOD, pieces = YetiLook() },
	{ id = "iceKing", hides = HOOD, pieces = IceKingLook() },
} :: { Outfit }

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
