--!strict
-- Classement affiché au salon. Il ne change qu'entre deux parties, une fois les rôles révélés.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Leaderboard = require(ServerScriptService.Server.Domain.Leaderboard)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local ProfileStore = require(ServerScriptService.Server.Services.ProfileStore)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)

local LeaderboardService = {}

local store = ProfileStore.createRanking()
local settings = Config.leaderboard
-- Victoires déjà enregistrées, et celles qui attendent.
local saved: { [number]: number } = {}
local waiting: { [number]: number } = {}
local names: { [number]: string } = {}
-- Dernier classement lu, et dernier classement envoyé aux joueurs.
local latest: { Leaderboard.Row } = {}
local shown: { Leaderboard.Row } = {}
local isBusy = false
local isSoon = false

local function show()
	local phase = MatchService.getPhase()
	if latest ~= shown and (phase == "lobby" or phase == "result") then
		shown = latest
		NetService.sendToAll("Ranking", shown)
	end
end

-- Roblox donne le nom d'un joueur absent à partir de son numéro. Il peut ne pas répondre.
local function findName(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.Name
	elseif not names[userId] then
		local isFound, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if isFound then
			names[userId] = name
		end
	end
end

local function refresh()
	if isBusy then
		return
	end
	isBusy = true
	for userId, wins in table.clone(waiting) do
		if pcall(store.set, userId, wins) then
			saved[userId] = wins
			-- Une victoire arrivée pendant l'échange reste en attente.
			if waiting[userId] == wins then
				waiting[userId] = nil
			end
		end
	end
	local isRead, page = pcall(store.list, settings.size)
	if isRead then
		local entries = Leaderboard.read(page)
		for _, entry in entries do
			findName(entry.userId)
		end
		latest = Leaderboard.describe(entries, names)
	else
		warn(`[Classement] Roblox ne répond pas, nouvel essai plus tard : {page}`)
	end
	isBusy = false
	show()
end

-- Plusieurs joueurs finissent une partie en même temps : une seule lecture pour tous.
local function refreshSoon()
	if not isSoon then
		isSoon = true
		task.delay(settings.soonSeconds, function()
			isSoon = false
			refresh()
		end)
	end
end

function LeaderboardService.start()
	ProgressionService.onSaved(function(userId, profile)
		local wins = Leaderboard.countWins(profile)
		if wins > (saved[userId] or 0) then
			waiting[userId] = wins
			refreshSoon()
		end
	end)
	MatchService.onPhase(show)
	Players.PlayerAdded:Connect(function(player)
		NetService.sendTo(player, "Ranking", shown)
	end)
	task.spawn(function()
		while true do
			-- Dans un fil à part : une erreur ne doit pas arrêter le classement.
			task.spawn(refresh)
			task.wait(settings.refreshSeconds)
		end
	end)
end

return LeaderboardService
