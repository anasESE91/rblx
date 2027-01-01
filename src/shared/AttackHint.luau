--!strict
-- Cible proposée par le bouton « Geler », d'après ce que voit l'appareil du joueur. Mêmes règles que
-- `Domain/Attack` sur le serveur, qui décide seul.

export type Person = {
	userId: number,
	x: number,
	z: number,
	-- Dehors, ou au chalet quand le feu est éteint.
	isExposed: boolean,
	-- Faux pour un rôdeur : on ne peut pas le geler, et il ne protège personne.
	isWitness: boolean,
	-- Vrai si ce joueur sait que c'est déjà un clone. Un clone, lui, ne sait pas qui en est un.
	isKnownClone: boolean,
}

local AttackHint = {}

local function getDistance(a: Person, b: Person): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Quelqu'un d'autre est assez près de la cible pour la protéger. Un clone aussi.
local function isSeen(target: Person, others: { Person }, witnessDistance: number): boolean
	for _, other in others do
		if
			other ~= target
			and other.isWitness
			and getDistance(other, target) <= witnessDistance
		then
			return true
		end
	end
	return false
end

-- `others` ne contient pas `me`. nil si personne ne peut être gelé.
function AttackHint.findTarget(
	me: Person,
	others: { Person },
	reach: number,
	witnessDistance: number
): Person?
	if not me.isExposed then
		return nil
	end
	for _, target in others do
		if
			target.isWitness
			and target.isExposed
			and not target.isKnownClone
			and getDistance(me, target) <= reach
			and not isSeen(target, others, witnessDistance)
		then
			return target
		end
	end
	return nil
end

return AttackHint
