--!strict
-- Choisit la victime de la tempête. Elle garde la menace en vie, les clones font le reste.

local Isolation = require("./Isolation")

export type Candidate = {
	person: Isolation.Person,
	aloneSeconds: number,
}

export type Situation = {
	-- Humains seulement : la tempête ne reprend pas un clone ni un rôdeur.
	candidates: { Candidate },
	-- Tous les joueurs présents, y compris les candidats.
	people: { Isolation.Person },
	cloneCount: number,
	playerCount: number,
	night: number,
	-- Secondes restantes avant le jour, et secondes depuis le dernier contrôle.
	secondsLeft: number,
	elapsed: number,
}

export type Settings = {
	playersPerClone: number,
	strikesPerSecond: number,
	forceBeforeEnd: number,
}

local Storm = {}

local function getMostExposed(situation: Situation, roll: number): number?
	local best: number? = nil
	local bestDistance = -1
	for _, candidate in situation.candidates do
		if candidate.person.isExposed then
			local distance = Isolation.nearestWitness(candidate.person, situation.people)
			if distance > bestDistance then
				best = candidate.person.userId
				bestDistance = distance
			end
		end
	end
	if best or #situation.candidates == 0 then
		return best
	end
	-- Tout le monde est resté au chaud : le hasard décide.
	local index = math.min(#situation.candidates, math.floor(roll * #situation.candidates) + 1)
	return situation.candidates[index].person.userId
end

-- Renvoie le userId du joueur pris, ou nil. `roll` est un nombre au hasard entre 0 et 1.
function Storm.pick(
	situation: Situation,
	roll: number,
	settings: Settings,
	isolation: Isolation.Settings
): number?
	-- La nuit 1 finit toujours avec au moins un clone, sinon il n'y a pas de menace.
	if
		situation.night == 1
		and situation.cloneCount == 0
		and situation.secondsLeft <= settings.forceBeforeEnd
	then
		return getMostExposed(situation, roll)
	end

	local wanted = math.max(1, situation.playerCount // settings.playersPerClone)
	if situation.cloneCount >= wanted then
		return nil
	end

	local isolated: { number } = {}
	for _, candidate in situation.candidates do
		if Isolation.isIsolated(candidate.aloneSeconds, isolation) then
			table.insert(isolated, candidate.person.userId)
		end
	end
	local chance = math.min(1, settings.strikesPerSecond * situation.elapsed)
	if #isolated == 0 or roll >= chance then
		return nil
	end
	-- Sous le seuil, le même tirage désigne aussi la victime.
	return isolated[math.min(#isolated, math.floor(roll / chance * #isolated) + 1)]
end

return Storm
