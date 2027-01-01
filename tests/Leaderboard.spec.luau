local Config = require("../src/shared/Config")
local Leaderboard = require("../src/server/Domain/Leaderboard")
local Progression = require("../src/server/Domain/Progression")

return {
	["on compte les victoires des deux camps, pas les points"] = function()
		local profile = Progression.newProfile()
		assert(Leaderboard.countWins(profile) == 0)
		profile.winsHuman = 4
		profile.winsClone = 3
		profile.xp = 9999
		assert(Leaderboard.countWins(profile) == 7)
	end,

	["l'ordre de Roblox est gardé"] = function()
		local entries = Leaderboard.read({ { key = "12", value = 9 }, { key = "7", value = 2 } })
		assert(#entries == 2)
		assert(entries[1].userId == 12 and entries[1].wins == 9)
		assert(entries[2].userId == 7 and entries[2].wins == 2)
	end,

	["une ligne abîmée est ignorée"] = function()
		assert(#Leaderboard.read(nil) == 0)
		local entries = Leaderboard.read({
			{ key = "abc", value = 9 },
			{ key = "3", value = "8" },
			{ key = "4", value = 0 },
			"texte",
			{ key = "5", value = 1 },
		})
		assert(#entries == 1 and entries[1].userId == 5)
	end,

	["un joueur sans nom connu attend, et son numéro ne part pas chez les joueurs"] = function()
		local rows = Leaderboard.describe(
			{ { userId = 1, wins = 5 }, { userId = 2, wins = 4 }, { userId = 3, wins = 1 } },
			{ [1] = "Ana", [3] = "Zed" }
		)
		assert(#rows == 2)
		assert(rows[1].name == "Ana" and rows[1].wins == 5)
		assert(rows[2].name == "Zed" and rows[2].wins == 1)
		for key in rows[1] do
			assert(key == "name" or key == "wins", key)
		end
	end,

	["le classement ne dépasse pas les limites de Roblox"] = function()
		-- 100 lignes au plus par lecture, et au moins 5 lectures par minute.
		assert(Config.leaderboard.size <= 100)
		assert(Config.leaderboard.refreshSeconds >= 30)
	end,
}
