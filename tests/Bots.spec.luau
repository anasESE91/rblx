local Bots = require("../src/shared/Bots")
local Config = require("../src/shared/Config")
local Progression = require("../src/server/Domain/Progression")
local RequestShape = require("../src/server/Domain/RequestShape")

return {
	["il y a assez de robots pour compléter une partie"] = function()
		assert(Config.bots.fillTo - 1 <= Bots.maxCount)
		assert(Config.bots.fillTo >= Config.players.min)
		assert(Config.bots.fillTo <= Config.players.max)
	end,

	["chaque robot a son numéro et son nom"] = function()
		local seen = {}
		for index = 1, Bots.maxCount do
			local userId, name = Bots.getId(index), Bots.getName(index)
			assert(Bots.isBotId(userId))
			assert(string.match(name, "^Bot %S+"), name)
			assert(not seen[userId] and not seen[name], `{name} existe deux fois`)
			seen[userId], seen[name] = true, true
		end
	end,

	["un joueur n'est jamais pris pour un robot"] = function()
		-- Studio donne -1, -2… à ses joueurs simulés.
		for _, userId in { 1, 156, 9_000_000_000, -1, -8 } do
			assert(not Bots.isBotId(userId))
		end
	end,

	["on peut viser un robot"] = function()
		assert(RequestShape.isValid({ "userId" }, { n = 1, Bots.getId(1) }))
	end,

	["une partie avec des robots rapporte moins"] = function()
		local player = { userId = 1, name = "A", role = "human", isPresent = true }
		local settings = Config.progression
		local full = Progression.getGain("m", player, "humans", 1, settings).xp
		local factor = Config.bots.xpFactor
		assert(Progression.getGain("m", player, "humans", factor, settings).xp == full / 2)
	end,
}
