--!strict
-- Boucle de partie : salon, joueurs prêts, phases et minuteur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local MatchFlow = require(ServerScriptService.Server.Domain.MatchFlow)
local NetService = require(ServerScriptService.Server.Services.NetService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local PublicMatch = require(ServerScriptService.Server.Domain.PublicMatch)
local WeatherService = require(ServerScriptService.Server.Services.WeatherService)

local MatchService = {}

local state = MatchFlow.newLobby()
local settings = table.clone(Config.match)
local readyPlayers: { [Player]: true } = {}
local participants: { [Player]: true } = {}

local function count(players: { [Player]: true }): number
	local total = 0
	for _ in players do
		total += 1
	end
	return total
end

-- Dans Studio, on peut lancer une partie à moins de 4 : il suffit que tous soient prêts.
local function getNeededCount(): number
	if RunService:IsStudio() then
		return math.clamp(#Players:GetPlayers(), 1, Config.players.min)
	end
	return Config.players.min
end

local function broadcast()
	local lobby = { readyCount = count(readyPlayers), neededCount = getNeededCount() }
	NetService.sendToAll("MatchState", PublicMatch.describe(state, lobby))
end

local function change(after: MatchFlow.State)
	state = after
	WeatherService.set(if after.phase == "night" then "night" else "day")
	if after.phase == "lobby" then
		table.clear(participants)
		PositionService.gatherInChalet(Players:GetPlayers())
	end
	broadcast()
end

-- Tous les présents jouent, y compris ceux qui n'ont pas appuyé sur « Prêt ».
local function startMatch(now: number)
	local players = Players:GetPlayers()
	for _, player in players do
		participants[player] = true
	end
	table.clear(readyPlayers)
	-- Une partie de test à un seul joueur ne doit pas s'arrêter aussitôt.
	settings.abortBelow = math.min(Config.match.abortBelow, #players)
	PositionService.gatherInChalet(players)
	change(MatchFlow.start(now, settings))
end

local function update()
	local now = workspace:GetServerTimeNow()
	if state.phase == "lobby" then
		if count(readyPlayers) >= getNeededCount() then
			startMatch(now)
		end
		return
	end
	local playerCount = count(participants)
	local situation = { playerCount = playerCount, humanCount = playerCount }
	local after = MatchFlow.step(state, now, situation, settings)
	if after ~= state then
		change(after)
	end
end

-- Termine la phase tout de suite. Sert aux tests dans Studio.
function MatchService.endPhase()
	if state.endsAt then
		state = table.clone(state)
		state.endsAt = 0
	end
end

function MatchService.start()
	NetService.onRequest("SetReady", function(player, isReady: boolean)
		if state.phase == "lobby" then
			readyPlayers[player] = if isReady then true else nil
			broadcast()
		end
	end)

	Players.PlayerAdded:Connect(broadcast)
	Players.PlayerRemoving:Connect(function(player)
		readyPlayers[player] = nil
		participants[player] = nil
		-- Le joueur est encore dans la liste pendant cet événement.
		task.defer(broadcast)
	end)

	change(state)
	task.spawn(function()
		while true do
			-- Dans un fil à part : une erreur ne doit pas arrêter la partie.
			task.spawn(update)
			task.wait(Config.match.checkSeconds)
		end
	end)
end

return MatchService
