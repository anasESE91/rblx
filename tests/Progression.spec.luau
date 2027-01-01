local Config = require("../src/shared/Config")
local Progression = require("../src/server/Domain/Progression")

local settings = Config.progression
local LEVELS = { 0, 100, 250 }

local function getGain(role, winner, isPresent, factor)
	local participant = { userId = 1, name = "Anna", role = role, isPresent = isPresent ~= false }
	return Progression.getGain("m1", participant, winner, factor or 1, settings)
end

local function play(profile, matchId)
	local gain = { matchId = matchId, xp = 50, winsHuman = 1, winsClone = 0 }
	return Progression.add(profile, gain, settings)
end

return {
	["la pose, la glace et la tenue choisies sont relues, un champ abîmé est ignoré"] = function()
		local profile = Progression.read({ pose = "statue", ice = "gold", outfit = "yeti" })
		assert(profile.pose == "statue" and profile.ice == "gold" and profile.outfit == "yeti")
		local damaged = Progression.read({ pose = 12, ice = {}, outfit = true })
		assert(damaged.pose == nil and damaged.ice == nil and damaged.outfit == nil)
	end,

	["humains et clones gagnent autant en cas de victoire"] = function()
		local human, clone = getGain("human", "humans"), getGain("clone", "clones")
		assert(human.xp == settings.matchXp + settings.winXp and clone.xp == human.xp)
		assert(human.winsHuman == 1 and human.winsClone == 0)
		assert(clone.winsHuman == 0 and clone.winsClone == 1)
	end,

	["une défaite rapporte l'expérience de la partie"] = function()
		assert(getGain("human", "clones").xp == settings.matchXp)
		assert(getGain("clone", "humans").xp == settings.matchXp)
	end,

	["un rôdeur n'a pas de bonus"] = function()
		for _, winner in { "humans", "clones" } do
			local gain = getGain("prowler", winner)
			assert(gain.xp == settings.matchXp and gain.winsHuman + gain.winsClone == 0)
		end
	end,

	["« Double points » double tous les points, pas les victoires"] = function()
		for _, role in { "human", "clone", "prowler" } do
			for _, winner in { "humans", "clones" } do
				local gain, doubled =
					getGain(role, winner), getGain(role, winner, true, settings.perkFactor)
				assert(doubled.xp == 2 * gain.xp)
				assert(doubled.winsHuman == gain.winsHuman and doubled.winsClone == gain.winsClone)
			end
		end
		assert(getGain("human", "humans", false, settings.perkFactor) == nil)
	end,

	["quitter avant la fin ne rapporte rien"] = function()
		assert(getGain("human", "humans", false) == nil)
	end,

	["les parties s'additionnent sans modifier l'ancien profil"] = function()
		local before = Progression.newProfile()
		local after = play(play(before, "a"), "b")
		assert(after.xp == 100 and after.gamesPlayed == 2 and after.winsHuman == 2)
		assert(before.xp == 0 and #before.recentMatches == 0)
	end,

	["une même partie n'est comptée qu'une fois"] = function()
		local once = play(Progression.newProfile(), "a")
		assert(play(once, "a") == once)
		assert(play(play(once, "b"), "a").xp == 100)
	end,

	["seules les dernières parties sont retenues"] = function()
		local profile = Progression.newProfile()
		for index = 1, settings.recentMatches + 3 do
			profile = play(profile, `partie {index}`)
		end
		assert(#profile.recentMatches == settings.recentMatches)
		assert(
			profile.recentMatches[settings.recentMatches] == `partie {settings.recentMatches + 3}`
		)
	end,

	["un nouveau joueur part de zéro"] = function()
		assert(Progression.read(nil).xp == 0)
		assert(Progression.read("abîmé").gamesPlayed == 0)
	end,

	["un profil enregistré est relu à l'identique"] = function()
		local profile = play(Progression.newProfile(), "a")
		local again = Progression.read(profile)
		assert(again.xp == 50 and again.gamesPlayed == 1 and again.recentMatches[1] == "a")
		assert(play(again, "a").xp == 50, "partie comptée deux fois")
	end,

	["un profil abîmé ne bloque pas le joueur"] = function()
		local saved = { xp = "beaucoup", gamesPlayed = -3, recentMatches = { 1, "a" }, later = 1 }
		local profile = Progression.read(saved)
		assert(profile.xp == 0 and profile.gamesPlayed == 0 and profile.version == 1)
		assert(#profile.recentMatches == 1)
		assert((profile :: any).later == 1, "champ d'une version plus récente perdu")
	end,

	["le niveau se déduit de l'expérience"] = function()
		for xp, level in { [0] = 1, [99] = 1, [100] = 2, [249] = 2, [250] = 3, [9999] = 3 } do
			assert(Progression.getLevel(xp, LEVELS) == level, `{xp} points`)
		end
	end,

	["le niveau suivant est connu, sauf au dernier"] = function()
		assert(Progression.getNextLevelXp(0, LEVELS) == 100)
		assert(Progression.getNextLevelXp(100, LEVELS) == 250)
		assert(Progression.getNextLevelXp(250, LEVELS) == nil)
	end,

	["une apparence se débloque au bon niveau, une inconnue jamais"] = function()
		local unlocks = { { id = "white", level = 1 }, { id = "blue", level = 2 } }
		assert(Progression.isUnlocked("white", 0, unlocks, LEVELS))
		assert(not Progression.isUnlocked("blue", 99, unlocks, LEVELS))
		assert(Progression.isUnlocked("blue", 100, unlocks, LEVELS))
		assert(not Progression.isUnlocked("gold", 9999, unlocks, LEVELS))
	end,

	["sans choix permis, la première apparence est portée"] = function()
		local cosmetics = Config.cosmetics
		local first = cosmetics[1].id
		assert(Progression.getEquipped(nil, cosmetics, settings.levelXp) == first)
		local profile = Progression.read({ xp = 0, equipped = cosmetics[2].id })
		assert(Progression.getEquipped(profile, cosmetics, settings.levelXp) == first)
		profile.xp = settings.levelXp[cosmetics[2].level]
		assert(Progression.getEquipped(profile, cosmetics, settings.levelXp) == cosmetics[2].id)
		assert(Progression.read({ equipped = 3 }).equipped == nil)
	end,

	["les niveaux demandent de plus en plus d'expérience"] = function()
		assert(settings.levelXp[1] == 0)
		for level = 2, #settings.levelXp do
			assert(settings.levelXp[level] > settings.levelXp[level - 1], `niveau {level}`)
		end
		assert(settings.levelXp[2] <= 2 * settings.matchXp, "niveau 2 trop lent")
	end,
}
