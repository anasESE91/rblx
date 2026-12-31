--!strict
-- Remplacement d'un humain par un clone, par la tempête ou par un autre clone. Le rôle reste dans la mémoire du serveur :
-- seul le joueur concerné reçoit un message.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Attack = require(ServerScriptService.Server.Domain.Attack)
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
-- Heure à partir de laquelle un joueur peut attaquer.
local readyAt: { [number]: number } = {}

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

-- Informe le joueur, et lui seul, de son rôle et de sa prochaine attaque possible.
local function setCooldown(player: Player, seconds: number)
	local participant = roster.get(player.UserId)
	if participant then
		readyAt[player.UserId] = workspace:GetServerTimeNow() + seconds
		NetService.sendTo(player, "PrivateRole", participant.role, readyAt[player.UserId])
	end
end

local function replace(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player and roster.replace(userId, MatchService.getState().night) then
		aloneSeconds[userId] = nil
		setCooldown(player, Config.attack.firstSeconds)
	end
end

local function findPerson(people: { Isolation.Person }, userId: number): Isolation.Person?
	for _, person in people do
		if person.userId == userId then
			return person
		end
	end
	return nil
end

-- Une demande refusée ne reçoit pas de réponse : elle ne doit rien apprendre à un tricheur.
local function tryFreeze(player: Player, targetUserId: number)
	local attacker, target = roster.get(player.UserId), roster.get(targetUserId)
	local people = getPeople()
	local attackerPerson = findPerson(people, player.UserId)
	local targetPerson = findPerson(people, targetUserId)
	if not attacker or not target or not attackerPerson or not targetPerson then
		return
	end
	local attempt = {
		phase = MatchService.getPhase() :: string,
		attacker = attackerPerson,
		attackerRole = attacker.role,
		target = targetPerson,
		targetRole = target.role,
		people = people,
		now = workspace:GetServerTimeNow(),
		readyAt = readyAt[player.UserId] or 0,
	}
	if Attack.isAllowed(attempt, Config.attack.reach, Config.isolation.witnessDistance) then
		setCooldown(player, Config.attack.cooldownSeconds)
		-- Sans effet sur un clone.
		replace(targetUserId)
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
	NetService.onRequest("RequestFreeze", tryFreeze)
	MatchService.onPhase(function(state)
		table.clear(aloneSeconds)
		if state.phase == "lobby" then
			table.clear(readyAt)
		end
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
