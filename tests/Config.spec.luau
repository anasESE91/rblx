local Config = require("../src/shared/Config")

return {
	["le nombre de joueurs est cohérent"] = function()
		assert(Config.match.abortBelow <= Config.players.min, "abortBelow dépasse min")
		assert(Config.players.min <= Config.players.max, "min dépasse max")
	end,

	["une partie dure environ 10 minutes"] = function()
		local match = Config.match
		-- Il y a un jour entre deux nuits, donc une journée de moins que de nuits.
		local total = match.introSeconds
			+ match.nights * match.nightSeconds
			+ (match.nights - 1) * match.daySeconds
			+ match.dawnSeconds
			+ match.resultSeconds
		assert(total >= 540 and total <= 660, `durée totale : {total} s`)
	end,

	["il y a 5 lampes, dont une dès le départ"] = function()
		local seen = {}
		assert(#Config.cosmetics == 5 and Config.cosmetics[1].level == 1)
		for _, cosmetic in Config.cosmetics do
			assert(not seen[cosmetic.id], `{cosmetic.id} existe deux fois`)
			seen[cosmetic.id] = true
			assert(cosmetic.level <= #Config.progression.levelXp, `{cosmetic.id} inaccessible`)
			assert(string.match(cosmetic.color, "^%x%x%x%x%x%x$"), `couleur de {cosmetic.id}`)
			assert(#cosmetic.id <= Config.requests.maxTextLength)
		end
	end,

	["la nuit cache l'apparition des corps gelés"] = function()
		local weather = Config.weather
		assert(weather.nightViewDistance <= 35, "on voit trop loin la nuit")
		assert(Config.body.showWithin >= weather.nightViewDistance * 0.9, "un corps surgirait")
		assert(weather.dayViewDistance > weather.nightViewDistance)
	end,
}
