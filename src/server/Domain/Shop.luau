--!strict
-- Objets de la boutique : lequel appartient à quel pass, et qui peut le porter.
-- Un pass donne une apparence, jamais un avantage dans la partie.

export type Pass = {
	-- Numéro du pass sur Roblox. 0 tant qu'il n'est pas en vente.
	passId: number,
	items: { string },
}
export type Passes = { [string]: Pass }
-- Noms des passes d'un joueur.
export type Owned = { [string]: boolean }

local Shop = {}

-- Nom du pass qui a ce numéro sur Roblox.
function Shop.findPass(passes: Passes, passId: number): string?
	for name, pass in passes do
		if pass.passId ~= 0 and pass.passId == passId then
			return name
		end
	end
	return nil
end

function Shop.canUse(passes: Passes, owned: Owned, itemId: string): boolean
	for name, pass in passes do
		if owned[name] and table.find(pass.items, itemId) then
			return true
		end
	end
	return false
end

-- Choix enregistré, ou nil s'il n'y en a pas ou s'il n'est plus permis.
function Shop.getChoice(choice: string?, passes: Passes, owned: Owned): string?
	return if choice and Shop.canUse(passes, owned, choice) then choice else nil
end

return Shop
