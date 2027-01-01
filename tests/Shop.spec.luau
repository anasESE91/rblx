local Config = require("../src/shared/Config")
local RareLamps = require("../src/server/Domain/RareLamps")
local Shop = require("../src/server/Domain/Shop")

local PASSES = {
	poses = { passId = 11, kind = "pose", items = { "statue", "dance" } },
	ices = { passId = 0, kind = "ice", items = { "gold" } },
}
local PACKS = { winter = { passId = 12, passes = { "poses", "ices" } } }
local FREE = { pose = "random", ice = "plain" }

return {
	["un objet se choisit seulement avec son pass"] = function()
		assert(Shop.getKind(PASSES, FREE, { poses = true }, "statue") == "pose")
		assert(Shop.getKind(PASSES, FREE, { ices = true }, "gold") == "ice")
		assert(Shop.getKind(PASSES, FREE, {}, "statue") == nil)
		assert(Shop.getKind(PASSES, FREE, { ices = true }, "statue") == nil)
		assert(Shop.getKind(PASSES, FREE, { poses = true }, "inconnu") == nil)
	end,

	["les choix gratuits sont permis à tous"] = function()
		assert(Shop.getKind(PASSES, FREE, {}, "random") == "pose")
		assert(Shop.getKind(PASSES, FREE, {}, "plain") == "ice")
	end,

	["un choix enregistré ne sert plus sans le pass"] = function()
		assert(Shop.getChoice("dance", PASSES, { poses = true }) == "dance")
		assert(Shop.getChoice("dance", PASSES, {}) == nil)
		assert(Shop.getChoice("random", PASSES, { poses = true }) == nil)
		assert(Shop.getChoice(nil, PASSES, { poses = true }) == nil)
	end,

	["un pass pas encore en vente n'est jamais reconnu"] = function()
		local products = Shop.listProducts(PASSES, PACKS)
		assert(Shop.findProduct(products, 11) == "poses")
		assert(Shop.findProduct(products, 12) == "winter")
		assert(Shop.findProduct(products, 0) == nil)
		assert(Shop.findProduct(products, 99) == nil)
	end,

	["un pack donne tous ses passes, un pass seulement lui-même"] = function()
		local products = Shop.listProducts(PASSES, PACKS)
		assert(#products.poses.gives == 1 and products.poses.gives[1] == "poses")
		assert(Shop.hasAll({ poses = true, ices = true }, products.winter.gives))
		assert(not Shop.hasAll({ poses = true }, products.winter.gives))
		assert(Shop.getKind(PASSES, FREE, { winter = true }, "poses") == nil)
	end,

	["le Pack Hiver contient tous les passes, sauf les tenues et les bonus"] = function()
		local count = 0
		for name, pass in Config.shop.passes do
			if pass.kind ~= "outfit" and pass.kind ~= "perk" then
				assert(table.find(Config.shop.packs.winter.passes, name), `{name} n'y est pas`)
				count += 1
			end
		end
		assert(count == #Config.shop.packs.winter.passes)
	end,

	["chaque lampe vendue existe, et l'inverse"] = function()
		local items = Config.shop.passes.lamps.items
		assert(#items == #RareLamps.lamps)
		for _, id in items do
			local lamp = RareLamps.find(id)
			assert(lamp and string.match(lamp.color, "^%x%x%x%x%x%x$"), `{id} n'existe pas`)
		end
		assert(RareLamps.find(Config.cosmetics[1].id) == nil)
	end,

	["chaque apparence a un nom unique"] = function()
		local seen = {}
		local function add(id)
			assert(not seen[id], `{id} existe deux fois`)
			assert(#id <= Config.requests.maxTextLength)
			seen[id] = true
		end
		for _, cosmetic in Config.cosmetics do
			add(cosmetic.id)
		end
		for _, id in Config.shop.free do
			add(id)
		end
		for _, pass in Config.shop.passes do
			for _, id in pass.items do
				add(id)
			end
		end
	end,

	["chaque pass a un numéro à lui et un choix gratuit"] = function()
		local passIds = {}
		for name, product in Shop.listProducts(Config.shop.passes, Config.shop.packs) do
			local passId = product.passId
			assert(passId >= 0 and passId % 1 == 0, `numéro du pass {name}`)
			assert(passId == 0 or not passIds[passId], `{name} : numéro déjà pris`)
			passIds[passId] = true
		end
		for name, pass in Config.shop.passes do
			if pass.kind == "perk" then
				assert(#pass.items == 0, `{name} : un bonus ne se choisit pas`)
			else
				-- Les lampes gratuites sont dans `cosmetics`.
				local isFree = pass.kind == "equipped" or Config.shop.free[pass.kind]
				assert(isFree, `{name} : pas de choix gratuit`)
			end
		end
	end,
}
