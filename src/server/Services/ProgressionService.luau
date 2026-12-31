--!strict
-- Progression : charge l'expérience à l'arrivée et enregistre les gains en fin de partie.
-- Si Roblox ne répond pas, on joue quand même et les gains attendent le prochain essai.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local Outcome = require(ServerScriptService.Server.Domain.Outcome)
local ProfileStore = require(ServerScriptService.Server.Services.ProfileStore)
local Progression = require(ServerScriptService.Server.Domain.Progression)

type Session = {
	-- nil tant que Roblox n'a pas répondu.
	profile: Progression.Profile?,
	-- Gains pas encore enregistrés.
	pending: { Progression.Gain },
	isBusy: boolean,
}

local ProgressionService = {}

local store = ProfileStore.create()
local settings = Config.progression
local sessions: { [number]: Session } = {}

local function addAll(profile: Progression.Profile, gains: { Progression.Gain })
	for _, gain in gains do
		profile = Progression.add(profile, gain, settings)
	end
	return profile
end

local function show(userId: number, gainedXp: number?)
	local player = Players:GetPlayerByUserId(userId)
	local session = sessions[userId]
	if player and session and session.profile then
		local profile = addAll(session.profile, session.pending)
		NetService.sendTo(player, "ProfileChanged", {
			xp = profile.xp,
			level = Progression.getLevel(profile.xp, settings.levelXp),
			nextLevelXp = Progression.getNextLevelXp(profile.xp, settings.levelXp),
			gainedXp = gainedXp,
		})
	end
end

-- Un seul échange avec Roblox : enregistre les gains en attente, ou charge le profil.
local function exchange(userId: number, gains: { Progression.Gain }): Progression.Profile
	local key = `u_{userId}`
	if #gains == 0 then
		return Progression.read(store.get(key))
	end
	return Progression.read(store.update(key, userId, function(saved)
		return addAll(Progression.read(saved), gains)
	end))
end

local function synchronize(userId: number)
	local session = sessions[userId]
	if not session or session.isBusy or (session.profile and #session.pending == 0) then
		return
	end
	session.isBusy = true
	local gains = table.clone(session.pending)
	local ok, result = pcall(exchange, userId, gains)
	session.isBusy = false
	if not ok then
		warn(`[Progression] Roblox ne répond pas, nouvel essai plus tard : {result}`)
		return
	end

	local isFirst = session.profile == nil
	session.profile = result
	-- Un gain arrivé pendant l'échange reste en attente.
	for _ = 1, #gains do
		table.remove(session.pending, 1)
	end
	if isFirst then
		show(userId)
	end
end

-- Récompense les joueurs restés jusqu'à la fin.
function ProgressionService.reward(winner: Outcome.Winner)
	local matchId = HttpService:GenerateGUID(false)
	for _, participant in MatchService.roster.list() do
		local session = sessions[participant.userId]
		local gain = Progression.getGain(matchId, participant, winner, settings)
		if session and gain then
			table.insert(session.pending, gain)
			show(participant.userId, gain.xp)
			task.spawn(synchronize, participant.userId)
		end
	end
end

local function onPlayerAdded(player: Player)
	local session = sessions[player.UserId]
	if session then
		-- De retour : le joueur a pu jouer sur un autre serveur entre-temps.
		session.profile = nil
	else
		sessions[player.UserId] = { profile = nil, pending = {}, isBusy = false }
	end
	synchronize(player.UserId)
end

local function retryAll()
	for userId, session in table.clone(sessions) do
		if #session.pending == 0 and not Players:GetPlayerByUserId(userId) then
			sessions[userId] = nil
		else
			task.spawn(synchronize, userId)
		end
	end
end

local function hasPending(): boolean
	for _, session in sessions do
		if #session.pending > 0 then
			return true
		end
	end
	return false
end

function ProgressionService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	task.spawn(function()
		while true do
			task.wait(settings.retrySeconds)
			retryAll()
		end
	end)

	-- Roblox laisse 30 secondes avant d'éteindre le serveur.
	game:BindToClose(function()
		local limit = os.clock() + settings.closeSeconds
		while hasPending() and os.clock() < limit do
			retryAll()
			task.wait(1)
		end
	end)
end

return ProgressionService
