local Config = require("../src/shared/Config")
local Fire = require("../src/server/Domain/Fire")

local FIRE = Config.fire
local NIGHT = Config.match.nightSeconds

return {
	["le feu baisse avec le temps"] = function()
		local after = Fire.burn(100, 10, 4, false, FIRE)
		assert(after < 100)
		assert(math.abs(Fire.burn(100, 5, 4, false, FIRE) - (100 + after) / 2) < 0.001)
	end,

	["le feu baisse plus vite pendant une panne"] = function()
		assert(Fire.burn(100, 10, 4, true, FIRE) < Fire.burn(100, 10, 4, false, FIRE))
	end,

	["le feu ne descend pas sous zéro"] = function()
		assert(Fire.burn(1, 1000, 4, false, FIRE) == 0)
	end,

	["une surprise affaiblit le feu sans jamais l'éteindre"] = function()
		local loss, floor = Config.surprise.fireLoss, Config.surprise.fireFloor
		assert(Fire.dip(FIRE.max, loss, floor) == FIRE.max - loss)
		assert(floor > 0 and Fire.dip(floor + 1, loss, floor) == floor)
		-- Un feu déjà plus bas, ou éteint, ne change pas.
		assert(Fire.dip(floor - 1, loss, floor) == floor - 1)
		assert(Fire.dip(0, loss, floor) == 0)
	end,

	["une bûche rallume un feu éteint"] = function()
		assert(Fire.addLogs(0, 1, 1, FIRE) == FIRE.perLog)
		assert(Fire.addLogs(0, 2, 1, FIRE) == 2 * FIRE.perLog)
	end,

	["une bûche ne dépasse pas le maximum"] = function()
		assert(Fire.addLogs(FIRE.max - 1, 1, 1.25, FIRE) == FIRE.max)
	end,

	["sans bois, le feu ne tient pas une nuit"] = function()
		for players = Config.players.min, Config.players.max do
			assert(Fire.burn(FIRE.max, NIGHT, players, false, FIRE) == 0, `{players} joueurs`)
		end
	end,

	["un seul joueur ne suffit pas à tenir le feu"] = function()
		-- Aller et retour vers la zone la plus proche, environ 90 studs, à 16 studs par seconde.
		local logsPerNight = NIGHT / (2 * 90 / 16 + Config.tasks.holdSeconds)
		local burned = (FIRE.burnPerSecond + FIRE.burnPerPlayer * Config.players.min) * NIGHT
		assert(logsPerNight * FIRE.perLog < burned, "une personne seule suffit")
	end,
}
