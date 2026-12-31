local Config = require("../src/shared/Config")
local Shop = require("../src/server/Domain/Shop")

local PASSES = {
	poses = { passId = 11, items = { "statue", "dance" } },
	ices = { passId = 0, items = { "gold" } },
}

return {
	["un objet se porte seulement avec son pass"] = function()
		assert(Shop.canUse(PASSES, { poses = true }, "statue"))
		assert(not Shop.canUse(PASSES, {}, "statue"))
		assert(not Shop.canUse(PASSES, { ices = true }, "statue"))
		assert(not Shop.canUse(PASSES, { poses = true }, "inconnu"))
	end,

	["un choix enregistré ne sert plus sans le pass"] = function()
		assert(Shop.getChoice("dance", PASSES, { poses = true }) == "dance")
		assert(Shop.getChoice("dance", PASSES, {}) == nil)
		assert(Shop.getChoice(nil, PASSES, { poses = true }) == nil)
	end,

	["un pass pas encore en vente n'est jamais reconnu"] = function()
		assert(Shop.findPass(PASSES, 11) == "poses")
		assert(Shop.findPass(PASSES, 0) == nil)
		assert(Shop.findPass(PASSES, 99) == nil)
	end,

	["chaque objet vendu a un nom unique, différent des lampes gratuites"] = function()
		local seen = { [Config.shop.randomPose] = true }
		for _, cosmetic in Config.cosmetics do
			seen[cosmetic.id] = true
		end
		local passIds = {}
		for name, pass in Config.shop.passes do
			assert(pass.passId >= 0 and pass.passId % 1 == 0, `numéro du pass {name}`)
			assert(pass.passId == 0 or not passIds[pass.passId], `{name} : numéro déjà pris`)
			passIds[pass.passId] = true
			for _, id in pass.items do
				assert(not seen[id], `{id} existe deux fois`)
				assert(#id <= Config.requests.maxTextLength)
				seen[id] = true
			end
		end
	end,
}
