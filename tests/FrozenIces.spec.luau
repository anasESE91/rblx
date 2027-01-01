local Config = require("../src/shared/Config")
local FrozenIces = require("../src/shared/FrozenBody/FrozenIces")

local function isColor(text)
	return string.match(text, "^%x%x%x%x%x%x$") ~= nil
end

return {
	["chaque glace vendue existe, et l'inverse"] = function()
		local items = Config.shop.passes.ices.items
		assert(#items == #FrozenIces.ices)
		for _, id in items do
			assert(FrozenIces.find(id), `{id} n'existe pas`)
		end
	end,

	["les couches remplissent le bloc, avec de vraies couleurs"] = function()
		for _, ice in FrozenIces.ices do
			local total = 0
			assert(isColor(ice.frost), `givre de {ice.name}`)
			for _, layer in ice.layers do
				assert(isColor(layer.color) and layer.height > 0, `couche de {ice.name}`)
				total += layer.height
			end
			assert(math.abs(total - 1) < 1e-6, `{ice.name} remplit {total}`)
		end
	end,

	["sans choix, la glace est normale"] = function()
		assert(FrozenIces.find(nil) == nil)
		assert(FrozenIces.find(Config.shop.free.ice) == nil)
	end,

	["la couleur se révèle avant la limite d'affichage du corps"] = function()
		local body = Config.body
		assert(isColor(body.iceColor))
		assert(body.iceRevealFull < body.iceRevealFrom and body.iceRevealFrom < body.showWithin)
	end,
}
