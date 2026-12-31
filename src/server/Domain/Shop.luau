--!strict
-- Objets de la boutique : lequel appartient à quel pass, et qui peut le porter.
-- Un pass donne une apparence, jamais un avantage dans la partie.

export type Pass = {
	-- Numéro du pass sur Roblox. 0 tant qu'il n'est pas en vente.
	passId: number,
	-- Champ du profil où ranger le choix du joueur.
	kind: string,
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

-- Sorte d'un objet payant si le joueur a son pass, sinon nil.
local function getOwnedKind(passes: Passes, owned: Owned, itemId: string): string?
	for name, pass in passes do
		if owned[name] and table.find(pass.items, itemId) then
			return pass.kind
		end
	end
	return nil
end

-- Sorte de l'objet si le joueur a le droit de le choisir, sinon nil.
-- `free` donne le choix gratuit de chaque sorte.
function Shop.getKind(
	passes: Passes,
	free: { [string]: string },
	owned: Owned,
	itemId: string
): string?
	for kind, freeId in free do
		if freeId == itemId then
			return kind
		end
	end
	return getOwnedKind(passes, owned, itemId)
end

-- Objet payant à porter, ou nil si le choix est gratuit, absent ou plus permis.
function Shop.getChoice(choice: string?, passes: Passes, owned: Owned): string?
	return if choice and getOwnedKind(passes, owned, choice) then choice else nil
end

return Shop
