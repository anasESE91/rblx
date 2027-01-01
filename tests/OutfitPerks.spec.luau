local Compass = require("../src/shared/Compass")
local Config = require("../src/shared/Config")
local Fire = require("../src/server/Domain/Fire")
local Outfits = require("../src/shared/Outfit/Outfits")
local Progression = require("../src/server/Domain/Progression")
local Texts = require("../src/shared/I18n/Texts")

local PERKS = Config.outfitPerks

local function isNear(value: number, expected: number): boolean
	return math.abs(value - expected) < 1e-6
end

return {
	["chaque tenue payante a un seul avantage, expliqué dans chaque langue"] = function()
		for _, outfit in Outfits.shop do
			local count = 0
			for _ in PERKS[outfit.id] or {} do
				count += 1
			end
			assert(count == 1, outfit.id)
			local key =
				`outfitPerk{string.upper(string.sub(outfit.id, 1, 1))}{string.sub(outfit.id, 2)}`
			for language, texts in Texts.languages do
				assert(texts[key], `{key} manque dans la langue {language}`)
			end
		end
		local total = 0
		for _ in PERKS do
			total += 1
		end
		assert(total == #Outfits.shop)
		assert(PERKS[Outfits.lumberjack.id] == nil, "la tenue gratuite n'a pas d'avantage")
	end,

	["les avantages tiennent ce que disent les textes"] = function()
		assert(PERKS.trapper.woodHoldFactor == 1 / 2)
		assert(PERKS.explorer.hasCompass)
		assert(PERKS.penguin.xpFactor == 1.25)
		assert(PERKS.snowman.logFactor == 1.25)
		assert(PERKS.yeti.extraLogs == 1)
		assert(PERKS.iceKing.lightFactor == 2)
	end,

	["les points du Pingouin s'arrondissent en sa faveur et s'ajoutent à « Double points »"] = function()
		local participant = { userId = 1, name = "Anna", role = "human", isPresent = true }
		local settings = Config.progression
		local function getXp(winner: string, factor: number): number
			return Progression.getGain("m1", participant, winner, factor, settings).xp
		end
		local factor = PERKS.penguin.xpFactor
		assert(getXp("clones", factor) == math.ceil(settings.matchXp * 1.25))
		assert(getXp("humans", factor) == (settings.matchXp + settings.winXp) * 1.25)
		local both = factor * settings.perkFactor
		assert(getXp("humans", both) == (settings.matchXp + settings.winXp) * 2.5)
	end,

	["une bûche du Bonhomme de neige chauffe plus, sans dépasser le maximum"] = function()
		local factor = PERKS.snowman.logFactor
		assert(isNear(Fire.addLogs(10, 1, factor, Config.fire), 10 + 1.25 * Config.fire.perLog))
		assert(Fire.addLogs(Config.fire.max - 1, 3, factor, Config.fire) == Config.fire.max)
	end,

	["le bâton du Roi des glaces reste dans les limites de Roblox et du brouillard"] = function()
		local range = Config.lamp.range * PERKS.iceKing.lightFactor
		assert(range <= 60, "Roblox s'arrête à 60")
		assert(range <= Config.weather.nightViewDistance, "éclairer plus loin ne sert à rien")
	end,

	["la boussole montre le tas le plus proche"] = function()
		local here = { x = 10, z = 10 }
		local near, far = { x = 10, z = 4 }, { x = 60, z = 10 }
		local target, distance = Compass.findNearest(here, { far, near })
		assert(target == near and distance == 6)
		assert(Compass.findNearest(here, {}) == nil)
	end,

	["l'aiguille tourne avec la caméra"] = function()
		local here, north = { x = 0, z = 0 }, { x = 0, z = -10 }
		-- Comme dans Roblox : sans tourner, on regarde vers -Z, et +X est à droite.
		local ahead, right, left = { x = 0, z = -1 }, { x = 1, z = 0 }, { x = -1, z = 0 }
		assert(isNear(Compass.getTurn(here, north, ahead), 0))
		assert(isNear(Compass.getTurn(here, { x = 10, z = 0 }, ahead), 90))
		assert(isNear(Compass.getTurn(here, north, right), -90))
		assert(isNear(Compass.getTurn(here, north, left), 90))
		assert(isNear(math.abs(Compass.getTurn(here, { x = 0, z = 10 }, ahead)), 180))
	end,
}
