--!strict
-- Vote d'exil : ouvert le jour, compté à la tombée de la nuit.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local ExileVote = require(ServerScriptService.Server.Domain.ExileVote)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local MovementService = require(ServerScriptService.Server.Services.MovementService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ProwlerService = require(ServerScriptService.Server.Services.ProwlerService)

local VoteService = {}

local roster = MatchService.roster
local vote = ExileVote.new()
local isOpen = false

local function getVoters(): ExileVote.Voters
	local voters: ExileVote.Voters = {}
	for _, participant in roster.listGroup() do
		voters[participant.userId] = true
	end
	return voters
end

-- Message public : qui peut être visé et qui a voté, mais jamais pour qui, ni aucun rôle.
local function broadcast(isFinished: boolean, exiledName: string?)
	local candidates = {}
	for _, participant in roster.listGroup() do
		table.insert(candidates, {
			userId = participant.userId,
			name = participant.name,
			hasVoted = vote.hasVoted(participant.userId),
		})
	end
	NetService.sendToAll("VoteState", {
		isOpen = isOpen,
		candidates = candidates,
		isFinished = isFinished,
		exiledName = exiledName,
	})
end

local function finish()
	local exiledId = vote.getExiled(getVoters())
	local exiled = if exiledId then roster.get(exiledId) else nil
	local person = if exiledId then PeopleService.get(exiledId) else nil
	if person then
		ProwlerService.exile(person, MatchService.getState().night - 1)
	end
	broadcast(true, if exiled then exiled.name else nil)
end

-- Sans `targetUserId`, c'est une abstention.
function VoteService.cast(person: PeopleService.Person, targetUserId: number?)
	if
		isOpen
		and MovementService.isTrusted(person)
		and PositionService.isInChalet(person)
		and vote.cast(person.UserId, targetUserId, getVoters())
	then
		broadcast(false)
	end
end

function VoteService.hasVoted(userId: number): boolean
	return vote.hasVoted(userId)
end

function VoteService.start()
	NetService.onRequest("CastVote", VoteService.cast)

	MatchService.onPhase(function(state)
		local wasOpen = isOpen
		isOpen = state.phase == "day"
		if isOpen then
			vote = ExileVote.new()
			broadcast(false)
		elseif wasOpen then
			-- Une partie arrêtée faute de joueurs n'exile personne.
			if state.phase == "night" then
				finish()
			else
				broadcast(false)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function()
		-- Après MatchService, qui retire d'abord le joueur de la partie.
		task.defer(function()
			if isOpen then
				broadcast(false)
			end
		end)
	end)
end

return VoteService
