--!strict
-- Règles du feu. Le niveau va de 0, éteint, au maximum.

export type Settings = {
	max: number,
	perLog: number,
	burnPerSecond: number,
	burnPerPlayer: number,
	breakdownFactor: number,
}

local Fire = {}

-- Plus il y a de joueurs, plus le feu brûle vite : il y a aussi plus de bras pour le nourrir.
function Fire.burn(
	level: number,
	seconds: number,
	playerCount: number,
	isGeneratorBroken: boolean,
	settings: Settings
): number
	local speed = settings.burnPerSecond + settings.burnPerPlayer * playerCount
	if isGeneratorBroken then
		speed *= settings.breakdownFactor
	end
	return math.max(0, level - speed * seconds)
end

-- Une surprise souffle une part du feu, sans jamais l'éteindre à elle seule.
function Fire.dip(level: number, loss: number, floor: number): number
	return math.min(level, math.max(floor, level - loss))
end

-- Rallume aussi un feu éteint. `factor` : avantage de la tenue de celui qui apporte le bois.
function Fire.addLogs(level: number, count: number, factor: number, settings: Settings): number
	return math.min(settings.max, level + count * settings.perLog * factor)
end

return Fire
