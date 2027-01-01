--!strict
-- Froid ressenti par un joueur seul dehors la nuit, sur son écran seulement. Il est au plus fort
-- quand la tempête peut prendre le joueur, puis retombe vite à l'abri ou près de quelqu'un.

export type Settings = {
	-- Une courte solitude ne se remarque pas.
	graceSeconds: number,
	recoverSeconds: number,
	slowBeatSeconds: number,
	fastBeatSeconds: number,
}

export type Situation = {
	phase: string,
	role: string,
	-- Au chalet, avec le feu allumé.
	isSheltered: boolean,
	-- Joueurs qui protègent, à portée de vue : un rôdeur n'en fait pas partie.
	witnessCount: number,
}

local Cold = {}

-- Dehors la nuit, sans personne à portée de vue.
function Cold.isAlone(situation: Situation): boolean
	return situation.phase == "night" and not situation.isSheltered and situation.witnessCount == 0
end

-- La tempête ne prend que les humains : un clone et un rôdeur n'ont pas froid.
function Cold.isFelt(situation: Situation): boolean
	return situation.role == "human" and Cold.isAlone(situation)
end

-- Nouveau temps passé seul, entre 0 et `fullSeconds`.
function Cold.addTime(
	seconds: number,
	isFelt: boolean,
	elapsed: number,
	fullSeconds: number,
	settings: Settings
): number
	if isFelt then
		return math.min(fullSeconds, seconds + elapsed)
	end
	return math.max(0, seconds - elapsed * fullSeconds / settings.recoverSeconds)
end

-- Force du froid, de 0 à 1.
function Cold.getLevel(seconds: number, fullSeconds: number, settings: Settings): number
	local grace = settings.graceSeconds
	return math.clamp((seconds - grace) / (fullSeconds - grace), 0, 1)
end

-- Temps entre deux battements de cœur.
function Cold.getBeatSeconds(level: number, settings: Settings): number
	return settings.slowBeatSeconds + (settings.fastBeatSeconds - settings.slowBeatSeconds) * level
end

return Cold
