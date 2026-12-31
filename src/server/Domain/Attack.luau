--!strict
-- Conditions pour geler un autre joueur. Toute demande passe par ici : un tricheur peut
-- demander n'importe quelle cible, à n'importe quel moment.

local Isolation = require("./Isolation")
local Roster = require("./Roster")

export type Attempt = {
	phase: string,
	attacker: Isolation.Person,
	attackerRole: Roster.Role,
	target: Isolation.Person,
	targetRole: Roster.Role,
	people: { Isolation.Person },
	now: number,
	-- Moment à partir duquel l'attaquant peut de nouveau agir.
	readyAt: number,
}

local Attack = {}

local function isSeen(attempt: Attempt, witnessDistance: number): boolean
	for _, other in attempt.people do
		if
			other.isWitness
			and other.userId ~= attempt.attacker.userId
			and other.userId ~= attempt.target.userId
			and Isolation.distance(other, attempt.target) <= witnessDistance
		then
			return true
		end
	end
	return false
end

function Attack.isAllowed(attempt: Attempt, reach: number, witnessDistance: number): boolean
	return attempt.phase == "night"
		and attempt.attackerRole ~= "human"
		and attempt.targetRole ~= "prowler"
		and attempt.attacker.userId ~= attempt.target.userId
		and attempt.attacker.isExposed
		and attempt.target.isExposed
		and attempt.now >= attempt.readyAt
		and Isolation.distance(attempt.attacker, attempt.target) <= reach
		and not isSeen(attempt, witnessDistance)
end

return Attack
