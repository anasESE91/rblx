--!strict
-- Remplacement d'un humain par un clone, par la tempête ou par un autre clone. Le rôle reste dans la
-- mémoire du serveur : seuls le joueur concerné et, par `CloneSightService`, les rôdeurs proches
-- reçoivent un message.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Attack = require(ServerScriptService.Server.Domain.Attack)
local Config = require(ReplicatedStorage.Shared.Config)
local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local Isolation = require(ServerScriptService.Server.Domain.Isolation)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local MovementService = require(ServerScriptService.Server.Services.MovementService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local Storm = require(ServerScriptService.Server.Domain.Storm)
local SurvivalService = require(ServerScriptService.Server.Services.SurvivalService)

type Person = PeopleService.Person

local ReplacementService = {}

local roster = MatchService.roster
local random = Random.new()
local aloneSeconds: { [number]: number } = {}
-- Heure à partir de laquelle un joueur peut attaquer.
local readyAt: { [number]: number } = {}
-- Dernier endroit où chaque joueur était dehors.
local lastOutside: { [number]: CFrame } = {}

-- Un joueur sans personnage, en train de réapparaître, n'est ni une cible ni un témoin.
function ReplacementService.listPeople(): { Isolation.Person }
	local people: { Isolation.Person } = {}
	for _, participant in roster.list() do
		local player = PeopleService.get(participant.userId)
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
			if player.Character and not PositionService.isInChalet(player) then
				lastOutside[participant.userId] = player.Character:GetPivot()
			end
		end
	end
	return people
end

-- Informe le joueur, et lui seul, de son rôle et de sa prochaine attaque possible.
function ReplacementService.setCooldown(person: Person, seconds: number)
	local participant = roster.get(person.UserId)
	if participant then
		readyAt[person.UserId] = workspace:GetServerTimeNow() + seconds
		local player = PeopleService.asPlayer(person)
		if player then
			NetService.sendTo(player, "PrivateRole", participant.role, readyAt[person.UserId])
		end
	end
end

function ReplacementService.isReadyToAttack(userId: number): boolean
	return workspace:GetServerTimeNow() >= (readyAt[userId] or 0)
end

-- Joueurs assez proches pour voir un corps apparaître à côté de la victime.
local function getWitnesses(victim: Isolation.Person, people: { Isolation.Person }): { Player }
	local witnesses = {}
	for _, other in people do
		local person = PeopleService.get(other.userId)
		local player = if person then PeopleService.asPlayer(person) else nil
		if
			player
			and other.userId ~= victim.userId
			and Isolation.distance(victim, other) <= Config.isolation.witnessDistance
		then
			table.insert(witnesses, player)
		end
	end
	return witnesses
end

-- Le corps reste à l'endroit exact. Seule exception : une victime prise au chalet devant les
-- autres. Son corps est alors dehors, là où elle est passée en dernier.
local function leaveBody(player: Person, witnesses: { Player })
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local at = character:GetPivot()
	if #witnesses > 0 and PositionService.isInChalet(player) then
		at = lastOutside[player.UserId] or PositionService.getDoorstep()
	end
	InvestigationService.freeze(character, at, witnesses)
end

local function replace(userId: number, witnesses: { Player })
	local player = PeopleService.get(userId)
	if player and roster.replace(userId, MatchService.getState().night) then
		aloneSeconds[userId] = nil
		leaveBody(player, witnesses)
		ReplacementService.setCooldown(player, Config.attack.firstSeconds)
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
function ReplacementService.attack(player: Person, targetUserId: number)
	if not MovementService.isTrusted(player) then
		return
	end
	local attacker, target = roster.get(player.UserId), roster.get(targetUserId)
	local people = ReplacementService.listPeople()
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
		ReplacementService.setCooldown(player, Config.attack.cooldownSeconds)
		-- Sans effet sur un clone. L'attaquant voit le corps apparaître : il sait déjà.
		replace(targetUserId, {})
	end
end

local function updateStorm(elapsed: number)
	local state = MatchService.getState()
	if state.phase ~= "night" or not state.endsAt then
		return
	end
	local people = ReplacementService.listPeople()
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
		playerCount = #roster.listGroup(),
		night = state.night,
		secondsLeft = state.endsAt - workspace:GetServerTimeNow(),
		elapsed = elapsed,
	}, random:NextNumber(), Config.storm, Config.isolation)
	local victimPerson = if victim then findPerson(people, victim) else nil
	if victimPerson then
		replace(victimPerson.userId, getWitnesses(victimPerson, people))
	end
end

function ReplacementService.start()
	NetService.onRequest("RequestFreeze", ReplacementService.attack)
	MatchService.onPhase(function(state)
		table.clear(aloneSeconds)
		if state.phase == "lobby" then
			table.clear(readyAt)
			table.clear(lastOutside)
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
