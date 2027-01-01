local Config = require("../src/shared/Config")
local Generator = require("../src/server/Domain/Generator")

local SETTINGS = Config.generator
local NIGHT = Config.match.nightSeconds

return {
	["la panne arrive pendant chaque nuit"] = function()
		for roll = 0, 1, 0.1 do
			local at = Generator.pickBreakdown(roll, SETTINGS)
			assert(at > 0 and at < NIGHT, `panne à {at} s`)
			assert(not Generator.isBroken(0, at, false))
			assert(Generator.isBroken(NIGHT, at, false))
		end
	end,

	["il reste assez de temps pour réparer avant le jour"] = function()
		-- Le générateur est à 121 studs du centre, à 16 studs par seconde.
		local needed = 121 / 16 + Config.generator.repairSeconds
		assert(NIGHT - SETTINGS.breakLatest > 2 * needed)
	end,

	["il faut être resté assez longtemps pour réparer, deux fois moins avec le bonus"] = function()
		assert(SETTINGS.repairSecondsWithPerk == SETTINGS.repairSeconds / 2)
		assert(Generator.canRepair(SETTINGS.repairSeconds, false, SETTINGS))
		assert(Generator.canRepair(SETTINGS.repairSecondsWithPerk, true, SETTINGS))
		assert(not Generator.canRepair(0, false, SETTINGS))
		assert(not Generator.canRepair(0, true, SETTINGS))
		-- Sans le bonus, aller à la vitesse du bonus ne marche pas, même avec la marge.
		assert(not Generator.canRepair(SETTINGS.repairSecondsWithPerk, false, SETTINGS))
	end,

	["une réparation tient jusqu'à la fin de la nuit"] = function()
		local at = Generator.pickBreakdown(0.5, SETTINGS)
		assert(not Generator.isBroken(at + 1, at, true))
		assert(not Generator.isBroken(NIGHT, at, true))
	end,
}
