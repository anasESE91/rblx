--!strict
-- Avantage de la tenue portée dans la partie en cours. Il est le même pour un humain et un clone, et
-- ne change pas au moment d'un remplacement.

local Config = require(script.Parent.Config)

local NONE: Config.OutfitPerk = {}

local OutfitPerks = {}

-- À appeler par le serveur. Chacun voit déjà la tenue : cet attribut n'apprend rien de plus.
function OutfitPerks.setWorn(player: Player, outfitId: string)
	player:SetAttribute("WornOutfit", outfitId)
end

function OutfitPerks.get(player: Player): Config.OutfitPerk
	local outfitId = player:GetAttribute("WornOutfit")
	return if type(outfitId) == "string" then Config.outfitPerks[outfitId] or NONE else NONE
end

-- Bûches qu'un joueur peut porter en même temps. `hasStrongArms` : bonus « Gros bras ».
function OutfitPerks.getLogLimit(player: Player, hasStrongArms: boolean): number
	local limit = if hasStrongArms then Config.wood.carriedWithPerk else Config.wood.carried
	return limit + (OutfitPerks.get(player).extraLogs or 0)
end

return OutfitPerks
