local Config = require("../src/shared/Config")

return {
	["le nombre de joueurs est cohérent"] = function()
		assert(Config.players.abortBelow <= Config.players.min, "abortBelow dépasse min")
		assert(Config.players.min <= Config.players.max, "min dépasse max")
	end,

	["une partie dure environ 10 minutes"] = function()
		local match = Config.match
		-- Il y a un jour entre deux nuits, donc une journée de moins que de nuits.
		local total = match.introSeconds
			+ match.nights * match.nightSeconds
			+ (match.nights - 1) * match.daySeconds
			+ match.resultSeconds
		assert(total >= 540 and total <= 660, `durée totale : {total} s`)
	end,
}
