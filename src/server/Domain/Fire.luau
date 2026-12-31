--!strict
-- Règles du feu. Le niveau va de 0, éteint, au maximum.

export type Settings = {
	max: number,
	perLog: number,
	burnPerSecond: number,
	burnPerPlayer: number,
}

local Fire = {}

-- Plus il y a de joueurs, plus le feu brûle vite : il y a aussi plus de bras pour le nourrir.
function Fire.burn(level: number, seconds: number, playerCount: number, settings: Settings): number
	local speed = settings.burnPerSecond + settings.burnPerPlayer * playerCount
	return math.max(0, level - speed * seconds)
end

-- Rallume aussi un feu éteint.
function Fire.addLog(level: number, settings: Settings): number
	return math.min(settings.max, level + settings.perLog)
end

return Fire
