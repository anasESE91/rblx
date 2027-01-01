--!strict
-- Objets de la boutique : lequel appartient à quel pass, et qui peut le porter.
-- Un pass donne une apparence, ou un bonus en partie.

export type Pass = {
	-- Numéro du pass sur Roblox. 0 tant qu'il n'est pas en vente.
	passId: number,
	-- Champ du profil où ranger le choix du joueur, ou "perk" pour un bonus.
	kind: string,
	items: { string },
}
export type Passes = { [string]: Pass }
export type Packs = { [string]: { passId: number, passes: { string } } }
export type Products = { [string]: { passId: number, gives: { string } } }
-- Noms des passes d'un joueur. Un pack n'y est pas : seulement les passes qu'il donne.
export type Owned = { [string]: boolean }

local Shop = {}

-- Tout ce qui s'achète : chaque pass, et chaque pack avec les passes qu'il donne.
function Shop.listProducts(passes: Passes, packs: Packs): Products
	local products: Products = {}
	for name, pass in passes do
		products[name] = { passId = pass.passId, gives = { name } }
	end
	for name, pack in packs do
		products[name] = { passId = pack.passId, gives = pack.passes }
	end
	return products
end

-- Nom du produit qui a ce numéro sur Roblox.
function Shop.findProduct(products: Products, passId: number): string?
	for name, product in products do
		if product.passId ~= 0 and product.passId == passId then
			return name
		end
	end
	return nil
end

function Shop.hasAll(owned: Owned, passNames: { string }): boolean
	for _, name in passNames do
		if not owned[name] then
			return false
		end
	end
	return true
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
