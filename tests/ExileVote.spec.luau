local ExileVote = require("../src/server/Domain/ExileVote")

local ANNA, BOB, CHLOE, DAN = 1, 2, 3, 4
local ALL = { [ANNA] = true, [BOB] = true, [CHLOE] = true, [DAN] = true }

-- Joue une journée. `choices` donne la cible de chaque votant, 0 pour une abstention.
local function play(choices, voters)
	local vote = ExileVote.new()
	for voterId, targetId in choices do
		assert(vote.cast(voterId, if targetId == 0 then nil else targetId, ALL))
	end
	return vote.getExiled(voters or ALL)
end

return {
	["le joueur le plus visé est exilé"] = function()
		assert(play({ [ANNA] = BOB, [CHLOE] = BOB, [DAN] = ANNA }) == BOB)
	end,

	["une égalité n'exile personne"] = function()
		assert(play({ [ANNA] = BOB, [BOB] = ANNA }) == nil)
		assert(play({ [ANNA] = BOB, [CHLOE] = BOB, [BOB] = DAN, [DAN] = 0 }) == BOB)
	end,

	["l'absence de vote n'exile personne"] = function()
		assert(play({}) == nil)
		assert(play({ [ANNA] = 0, [BOB] = 0 }) == nil)
	end,

	["l'abstention compte comme un choix"] = function()
		assert(play({ [ANNA] = BOB, [CHLOE] = 0 }) == nil, "égalité avec l'abstention")
		assert(play({ [ANNA] = BOB, [CHLOE] = 0, [DAN] = 0 }) == nil)
	end,

	["un seul vote par joueur et par jour"] = function()
		local vote = ExileVote.new()
		assert(not vote.hasVoted(ANNA))
		assert(vote.cast(ANNA, BOB, ALL))
		assert(vote.hasVoted(ANNA))
		assert(not vote.cast(ANNA, CHLOE, ALL))
		assert(not vote.cast(ANNA, nil, ALL))
		assert(vote.getExiled(ALL) == BOB)
	end,

	["un rôdeur ne vote pas et ne peut pas être visé"] = function()
		local withoutDan = { [ANNA] = true, [BOB] = true, [CHLOE] = true }
		local vote = ExileVote.new()
		assert(not vote.cast(DAN, ANNA, withoutDan))
		assert(not vote.cast(ANNA, DAN, withoutDan))
		assert(vote.cast(ANNA, BOB, withoutDan), "un refus ne consomme pas le vote")
	end,

	["on ne peut pas voter contre soi-même"] = function()
		assert(not ExileVote.new().cast(ANNA, ANNA, ALL))
	end,

	["le vote d'un joueur parti ne compte plus"] = function()
		local afterChloeLeft = { [ANNA] = true, [BOB] = true, [DAN] = true }
		local choices = { [ANNA] = DAN, [BOB] = ANNA, [CHLOE] = ANNA }
		assert(play(choices) == ANNA)
		assert(play(choices, afterChloeLeft) == nil, "il reste une égalité")
	end,

	["un joueur visé qui part n'est pas exilé"] = function()
		local afterBobLeft = { [ANNA] = true, [CHLOE] = true, [DAN] = true }
		assert(play({ [ANNA] = BOB, [CHLOE] = BOB, [DAN] = ANNA }, afterBobLeft) == ANNA)
	end,
}
