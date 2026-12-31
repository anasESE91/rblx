--!strict
-- Vote d'exil d'une journée. `voters` contient les joueurs qui peuvent voter et être visés :
-- présents, et pas rôdeurs. Il est donné à chaque appel, car un joueur peut partir.

export type Voters = { [number]: true }

local ExileVote = {}

function ExileVote.new()
	-- Cible de chaque votant. 0 veut dire abstention.
	local choices: { [number]: number } = {}
	local vote = {}

	-- Renvoie faux si le vote est refusé. `targetId` vide : abstention.
	function vote.cast(voterId: number, targetId: number?, voters: Voters): boolean
		if not voters[voterId] or choices[voterId] then
			return false
		end
		if targetId and (targetId == voterId or not voters[targetId]) then
			return false
		end
		choices[voterId] = targetId or 0
		return true
	end

	function vote.count(voters: Voters): number
		local total = 0
		for voterId in choices do
			if voters[voterId] then
				total += 1
			end
		end
		return total
	end

	-- Renvoie le joueur exilé, ou nil. Une égalité n'exile personne, y compris avec l'abstention.
	-- Les votes des joueurs partis, ou contre eux, ne comptent plus.
	function vote.getExiled(voters: Voters): number?
		local totals: { [number]: number } = {}
		for voterId, targetId in choices do
			if voters[voterId] and (targetId == 0 or voters[targetId]) then
				totals[targetId] = (totals[targetId] or 0) + 1
			end
		end

		local best, bestTotal, isTie = 0, 0, false
		for targetId, total in totals do
			if total > bestTotal then
				best, bestTotal, isTie = targetId, total, false
			elseif total == bestTotal then
				isTie = true
			end
		end
		return if isTie or best == 0 then nil else best
	end

	return vote
end

return ExileVote
