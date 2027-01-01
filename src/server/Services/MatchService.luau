--!strict
-- Boucle de partie : salon, joueurs prêts, phases et minuteur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Bots = require(ReplicatedStorage.Shared.Bots)
local Config = require(ReplicatedStorage.Shared.Config)
local MatchFlow = require(ServerScriptService.Server.Domain.MatchFlow)
local NetService = require(ServerScriptService.Server.Services.NetService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local PublicMatch = require(ServerScriptService.Server.Domain.PublicMatch)
local Roster = require(ServerScriptService.Server.Domain.Roster)
local WeatherService = require(ServerScriptService.Server.Services.WeatherService)

local MatchService = {
	-- Rôles secrets : à ne jamais envoyer à un autre joueur que la personne concernée.
	roster = Roster.new(),
}

local state = MatchFlow.newLobby()
local settings = table.clone(Config.match)
local phaseHandlers: { (state: MatchFlow.State) -> () } = {}
local readyPlayers: { [Player]: true } = {}
local roster = MatchService.roster

local function getReadyCount(): number
	local total = 0
	for _ in readyPlayers do
		total += 1
	end
	return total
end

-- À moins de 4, il suffit que tous les présents soient prêts : des robots complètent la partie.
local function getNeededCount(): number
	return math.clamp(#Players:GetPlayers(), 1, Config.players.min)
end

local function getBotCount(): number
	local playerCount = #Players:GetPlayers()
	return if playerCount < Config.players.min then Config.bots.fillTo - playerCount else 0
end

local function broadcast()
	local lobby = {
		readyCount = getReadyCount(),
		neededCount = getNeededCount(),
		botCount = getBotCount(),
	}
	NetService.sendToAll("MatchState", PublicMatch.describe(state, lobby))
end

-- Tout le monde au salon entre deux parties, et personne pendant. À vérifier sans arrêt : un
-- personnage qui réapparaît juste au moment du départ resterait enfermé au salon.
local function checkPlaces()
	local isInLobby = state.phase == "lobby"
	for slot, player in Players:GetPlayers() do
		local isInSalon = PositionService.isInSalon(player)
		if isInSalon == false and isInLobby then
			PositionService.sendToSalon(player, slot)
		elseif isInSalon and not isInLobby then
			PositionService.gatherInChalet({ player })
		end
	end
end

local function change(after: MatchFlow.State)
	state = after
	WeatherService.set(if after.phase == "night" then "night" else "day")
	PositionService.setSpawn(after.phase == "lobby")
	if after.phase == "lobby" then
		roster.clear()
	end
	checkPlaces()
	broadcast()
	for _, handler in phaseHandlers do
		handler(after)
	end
end

-- Vrai si des robots jouent la partie en cours.
function MatchService.hasBots(): boolean
	return #PeopleService.listBots() > 0
end

-- Tous les présents jouent, y compris ceux qui n'ont pas appuyé sur « Prêt ».
local function startMatch(now: number)
	local players = Players:GetPlayers()
	PeopleService.addBots(getBotCount())
	for _, person in PeopleService.list() do
		roster.join(person.UserId, person.DisplayName, "human")
	end
	table.clear(readyPlayers)
	-- Avec des robots, un seul vrai joueur suffit pour continuer.
	settings.abortBelow = if MatchService.hasBots() then 1 else Config.match.abortBelow
	PositionService.gatherInChalet(players)
	change(MatchFlow.start(now, settings))
end

local function update()
	checkPlaces()
	local now = workspace:GetServerTimeNow()
	if state.phase == "lobby" then
		if getReadyCount() >= getNeededCount() then
			startMatch(now)
		end
		return
	end
	local playerCount = 0
	for _, participant in roster.list() do
		if not Bots.isBotId(participant.userId) then
			playerCount += 1
		end
	end
	local situation = { playerCount = playerCount, humanCount = #roster.list("human") }
	local after = MatchFlow.step(state, now, situation, settings)
	if after ~= state then
		change(after)
	end
end

function MatchService.getPhase(): MatchFlow.Phase
	return state.phase
end

function MatchService.getState(): MatchFlow.State
	return state
end

-- `handler` est appelé au début de chaque phase. À appeler avant MatchService.start.
function MatchService.onPhase(handler: (state: MatchFlow.State) -> ())
	table.insert(phaseHandlers, handler)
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
		-- Pendant l'écran de fin, « Rejouer » compte déjà pour la partie suivante.
		if state.phase == "lobby" or state.phase == "result" then
			readyPlayers[player] = if isReady then true else nil
			broadcast()
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		-- Avant la première nuit, un retardataire joue normalement. Ensuite : ProwlerService.
		if state.phase == "intro" then
			roster.join(player.UserId, player.DisplayName, "human")
		end
		broadcast()
	end)
	Players.PlayerRemoving:Connect(function(player)
		readyPlayers[player] = nil
		roster.leave(player.UserId)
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
