--!strict
-- Fin de partie : le résultat est fixé à l'aube, puis toute l'histoire est révélée.

local ServerScriptService = game:GetService("ServerScriptService")

local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local Outcome = require(ServerScriptService.Server.Domain.Outcome)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local SurvivalService = require(ServerScriptService.Server.Services.SurvivalService)

local ResultService = {}

local roster = MatchService.roster

local function describe()
	local isFireBurning = SurvivalService.isFireBurning()
	local humanCount, cloneCount = #roster.list("human"), #roster.list("clone")
	return {
		winner = Outcome.getWinner(isFireBurning, humanCount, cloneCount),
		isFireBurning = isFireBurning,
		humanCount = humanCount,
		cloneCount = cloneCount,
		stories = Outcome.tell(roster.listAll()),
	}
end

function ResultService.start()
	local result = nil
	MatchService.onPhase(function(state)
		if state.phase == "dawn" then
			-- Un départ après l'aube ne change plus le gagnant.
			result = describe()
		elseif state.phase == "result" and result then
			-- Les rôles deviennent publics ici, et seulement ici.
			NetService.sendToAll("MatchResult", result)
			ProgressionService.reward(result.winner)
		end
	end)
end

return ResultService
