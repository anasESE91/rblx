local Bots = require("../src/shared/Bots")
local Config = require("../src/shared/Config")
local Lobby = require("../src/server/Domain/Lobby")

local PLAYERS = Config.players

return {
	["en ligne, il faut 6 joueurs prêts et aucun robot ne vient"] = function()
		for count = 1, PLAYERS.max do
			local needs = Lobby.getNeeds(count, false, PLAYERS)
			assert(needs.neededCount == 6, `{needs.neededCount} prêts demandés`)
			assert(needs.botCount == 0, `{needs.botCount} robots`)
			assert(needs.missingCount == math.max(0, 6 - count))
		end
	end,

	["pendant les tests, des robots complètent la partie"] = function()
		for count = 1, PLAYERS.max do
			local needs = Lobby.getNeeds(count, true, PLAYERS)
			assert(needs.neededCount == math.min(count, PLAYERS.min))
			assert(count + needs.botCount == math.max(count, PLAYERS.min))
			assert(needs.missingCount == 0)
		end
	end,

	["il y a assez de robots pour un test seul"] = function()
		assert(PLAYERS.min - 1 <= Bots.maxCount)
	end,
}
