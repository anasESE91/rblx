local Config = require("../src/shared/Config")
local Shop = require("../src/server/Domain/Shop")

local PASSES = {
	poses = { passId = 11, kind = "pose", items = { "statue", "dance" } },
	ices = { passId = 0, kind = "ice", items = { "gold" } },
}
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
		assert(Shop.findPass(PASSES, 11) == "poses")
		assert(Shop.findPass(PASSES, 0) == nil)
		assert(Shop.findPass(PASSES, 99) == nil)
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
		for name, pass in Config.shop.passes do
			assert(pass.passId >= 0 and pass.passId % 1 == 0, `numéro du pass {name}`)
			assert(pass.passId == 0 or not passIds[pass.passId], `{name} : numéro déjà pris`)
			passIds[pass.passId] = true
			assert(Config.shop.free[pass.kind], `{name} : pas de choix gratuit`)
		end
	end,
}
