local Cold = require("../src/shared/Cold")
local Config = require("../src/shared/Config")

local SETTINGS = Config.cold
local FULL = Config.isolation.seconds

local function felt(change: { [string]: any })
	local situation: any =
		{ phase = "night", role = "human", isSheltered = false, witnessCount = 0 }
	for name, value in change do
		situation[name] = value
	end
	return Cold.isFelt(situation)
end

return {
	["seul un humain, dehors, la nuit et sans témoin a froid"] = function()
		assert(felt({}))
		assert(not felt({ isSheltered = true }))
		assert(not felt({ witnessCount = 1 }))
		for _, phase in { "lobby", "intro", "day", "dawn", "result" } do
			assert(not felt({ phase = phase }), phase)
		end
		-- La tempête ne reprend ni un clone ni un rôdeur.
		assert(not felt({ role = "clone" }))
		assert(not felt({ role = "prowler" }))
	end,

	["un clone et un rôdeur peuvent être seuls, sans avoir froid"] = function()
		for _, role in { "human", "clone", "prowler" } do
			local situation: any =
				{ phase = "night", role = role, isSheltered = false, witnessCount = 0 }
			assert(Cold.isAlone(situation), role)
			situation.witnessCount = 1
			assert(not Cold.isAlone(situation), role)
		end
	end,

	["le froid est au plus fort quand la tempête peut frapper, pas avant"] = function()
		local function levelAfter(seconds: number)
			local alone = 0
			for _ = 1, seconds * 60 do
				alone = Cold.addTime(alone, true, 1 / 60, FULL, SETTINGS)
			end
			return Cold.getLevel(alone, FULL, SETTINGS)
		end
		assert(levelAfter(1) == 0, "une courte solitude ne se remarque pas")
		assert(levelAfter(FULL / 2) > 0.2 and levelAfter(FULL / 2) < 0.8)
		assert(levelAfter(FULL - 1) < 0.95)
		assert(levelAfter(FULL) > 0.99)
		assert(levelAfter(FULL * 3) == 1)
	end,

	["le froid disparaît vite près de quelqu'un"] = function()
		local alone = Cold.addTime(FULL, false, SETTINGS.recoverSeconds / 2, FULL, SETTINGS)
		assert(math.abs(alone - FULL / 2) < 1e-9)
		assert(Cold.addTime(alone, false, SETTINGS.recoverSeconds, FULL, SETTINGS) == 0)
	end,

	["le cœur accélère, sans dépasser 3 éclats par seconde à l'écran"] = function()
		local previous = math.huge
		for step = 0, 10 do
			local seconds = Cold.getBeatSeconds(step / 10, SETTINGS)
			assert(seconds < previous)
			-- Au-delà, un écran qui clignote peut être dangereux pour certains joueurs.
			assert(seconds > 1 / 3)
			previous = seconds
		end
		assert(SETTINGS.pulseSeconds <= SETTINGS.fastBeatSeconds)
	end,
}
