local Config = require("../src/shared/Config")
local Isolation = require("../src/server/Domain/Isolation")

local SETTINGS = Config.isolation
local NEAR = SETTINGS.witnessDistance - 1
local FAR = SETTINGS.witnessDistance + 1

local function person(userId, x, options)
	options = options or {}
	return {
		userId = userId,
		x = x,
		z = 0,
		isExposed = not options.isSafe,
		isWitness = not options.isProwler,
	}
end

return {
	["seul dehors, le temps s'accumule jusqu'à l'isolement"] = function()
		local anna, bob = person(1, 0), person(2, FAR)
		local alone = 0
		for _ = 1, SETTINGS.seconds do
			assert(not Isolation.isIsolated(alone, SETTINGS))
			alone = Isolation.addTime(alone, anna, { anna, bob }, 1, SETTINGS)
		end
		assert(Isolation.isIsolated(alone, SETTINGS))
	end,

	["un témoin proche remet le temps à zéro"] = function()
		local anna, bob = person(1, 0), person(2, NEAR)
		assert(Isolation.addTime(100, anna, { anna, bob }, 1, SETTINGS) == 0)
	end,

	["à l'abri du chalet, on n'est jamais isolé"] = function()
		local anna = person(1, 0, { isSafe = true })
		assert(Isolation.addTime(100, anna, { anna }, 1, SETTINGS) == 0)
	end,

	["un rôdeur ne protège pas"] = function()
		local anna, prowler = person(1, 0), person(2, 1, { isProwler = true })
		assert(Isolation.addTime(4, anna, { anna, prowler }, 1, SETTINGS) == 5)
	end,

	["un groupe collé n'est jamais isolé"] = function()
		local group = { person(1, 0), person(2, 5), person(3, 10), person(4, 15) }
		for _, member in group do
			assert(Isolation.addTime(100, member, group, 1, SETTINGS) == 0)
		end
	end,

	["un témoin est assez loin pour ne pas voir le corps apparaître"] = function()
		assert(SETTINGS.witnessDistance >= Config.body.hideBeyond)
	end,
}
