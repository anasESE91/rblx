--!strict
-- Panne du générateur : une par nuit, à un moment imprévisible.

export type Settings = {
	breakEarliest: number,
	breakLatest: number,
}

local Generator = {}

-- Moment de la panne, en secondes après le début de la nuit. `roll` va de 0 à 1.
function Generator.pickBreakdown(roll: number, settings: Settings): number
	return settings.breakEarliest + (settings.breakLatest - settings.breakEarliest) * roll
end

function Generator.isBroken(nightTime: number, breakdownAt: number, isRepaired: boolean): boolean
	return nightTime >= breakdownAt and not isRepaired
end

return Generator
