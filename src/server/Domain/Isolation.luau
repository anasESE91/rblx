--!strict
-- Qui est isolé ? Un joueur exposé à la tempête, sans témoin assez proche, depuis assez longtemps.

export type Person = {
	userId: number,
	x: number,
	z: number,
	-- Vrai dehors, et aussi dans le chalet quand le feu est éteint.
	isExposed: boolean,
	-- Faux pour un rôdeur : sa présence ne protège personne.
	isWitness: boolean,
}

export type Settings = {
	witnessDistance: number,
	seconds: number,
}

local Isolation = {}

function Isolation.distance(a: Person, b: Person): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Distance du témoin le plus proche. Infinie s'il n'y en a aucun.
function Isolation.nearestWitness(person: Person, people: { Person }): number
	local nearest = math.huge
	for _, other in people do
		if other.userId ~= person.userId and other.isWitness then
			nearest = math.min(nearest, Isolation.distance(person, other))
		end
	end
	return nearest
end

-- Nouveau temps passé seul. Il repart de zéro dès que le joueur est à l'abri ou vu.
function Isolation.addTime(
	aloneSeconds: number,
	person: Person,
	people: { Person },
	seconds: number,
	settings: Settings
): number
	local isAlone = person.isExposed
		and Isolation.nearestWitness(person, people) > settings.witnessDistance
	return if isAlone then aloneSeconds + seconds else 0
end

function Isolation.isIsolated(aloneSeconds: number, settings: Settings): boolean
	return aloneSeconds >= settings.seconds
end

return Isolation
