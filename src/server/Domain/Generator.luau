--!strict
-- Panne du générateur : une par nuit, à un moment imprévisible.

export type Settings = {
	breakEarliest: number,
	breakLatest: number,
	repairSeconds: number,
	repairSecondsWithPerk: number,
	repairMargin: number,
}

local Generator = {}

-- Moment de la panne, en secondes après le début de la nuit. `roll` va de 0 à 1.
function Generator.pickBreakdown(roll: number, settings: Settings): number
	return settings.breakEarliest + (settings.breakLatest - settings.breakEarliest) * roll
end

function Generator.isBroken(nightTime: number, breakdownAt: number, isRepaired: boolean): boolean
	return nightTime >= breakdownAt and not isRepaired
end

-- `waited` : temps passé au générateur depuis la panne. Le temps d'appui est compté par l'appareil du
-- joueur, donc un tricheur peut mentir : il doit au moins être resté sur place assez longtemps.
function Generator.canRepair(waited: number, hasPerk: boolean, settings: Settings): boolean
	local needed = if hasPerk then settings.repairSecondsWithPerk else settings.repairSeconds
	return waited + settings.repairMargin >= needed
end

return Generator
