local Config = require("../src/shared/Config")
local Objective = require("../src/shared/Objective")
local Texts = require("../src/shared/I18n/Texts")

local LOW = Config.fire.low

return {
	["chaque objectif a un texte dans toutes les langues"] = function()
		for _, phase in { "lobby", "intro", "night", "day", "dawn", "result" } do
			for _, fire in { 0, LOW - 1, LOW, 100 } do
				for _, broken in { true, false } do
					local key = Objective.pick(phase, fire, broken, LOW)
					for language, texts in Texts.languages do
						assert(key == nil or texts[key], `{key} manque dans la langue {language}`)
					end
				end
			end
		end
	end,

	["la nuit, l'objectif le plus urgent passe devant"] = function()
		assert(Objective.pick("night", 0, true, LOW) == "goalRelight")
		assert(Objective.pick("night", 100, true, LOW) == "goalRepair")
		assert(Objective.pick("night", LOW - 1, false, LOW) == "goalWood")
		assert(Objective.pick("night", 100, false, LOW) == "goalNight")
	end,

	["la panne ne change rien le jour"] = function()
		assert(Objective.pick("day", 0, true, LOW) == "goalDay")
	end,
}
