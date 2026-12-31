--!strict
-- Remplacement d'un humain par un clone. Le rôle reste dans la mémoire du serveur :
-- seul le joueur concerné reçoit un message.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Isolation = require(ServerScriptService.Server.Domain.Isolation)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local Storm = require(ServerScriptService.Server.Domain.Storm)
local SurvivalService = require(ServerScriptService.Server.Services.SurvivalService)

local ReplacementService = {}

local roster = MatchService.roster
local random = Random.new()
local aloneSeconds: { [number]: number } = {}

-- Un joueur sans personnage, en train de réapparaître, n'est ni une cible ni un témoin.
local function getPeople(): { Isolation.Person }
	local people: { Isolation.Person } = {}
	for _, participant in roster.list() do
		local player = Players:GetPlayerByUserId(participant.userId)
		local position = if player then PositionService.getPosition(player) else nil
		if player and position then
			table.insert(people, {
				userId = participant.userId,
				x = position.X,
				z = position.Z,
				isExposed = not PositionService.isInChalet(player)
					or not SurvivalService.isFireBurning(),
				isWitness = participant.role ~= "prowler",
			})
		end
	end
	return people
end

local function replace(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player and roster.replace(userId, MatchService.getState().night) then
		aloneSeconds[userId] = nil
		NetService.sendTo(player, "PrivateRole", "clone")
	end
end

local function updateStorm(elapsed: number)
	local state = MatchService.getState()
	if state.phase ~= "night" or not state.endsAt then
		return
	end
	local people = getPeople()
	local candidates: { Storm.Candidate } = {}
	for _, person in people do
		local participant = roster.get(person.userId)
		if participant and participant.role == "human" then
			local alone = Isolation.addTime(
				aloneSeconds[person.userId] or 0,
				person,
				people,
				elapsed,
				Config.isolation
			)
			aloneSeconds[person.userId] = alone
			table.insert(candidates, { person = person, aloneSeconds = alone })
		end
	end

	local victim = Storm.pick({
		candidates = candidates,
		people = people,
		cloneCount = #roster.list("clone"),
		playerCount = #roster.list(),
		night = state.night,
		secondsLeft = state.endsAt - workspace:GetServerTimeNow(),
		elapsed = elapsed,
	}, random:NextNumber(), Config.storm, Config.isolation)
	if victim then
		replace(victim)
	end
end

function ReplacementService.start()
	MatchService.onPhase(function()
		table.clear(aloneSeconds)
	end)

	task.spawn(function()
		while true do
			local elapsed = task.wait(Config.storm.checkSeconds)
			-- Dans un fil à part : une erreur ne doit pas arrêter la tempête.
			task.spawn(updateStorm, elapsed)
		end
	end)
end

return ReplacementService
