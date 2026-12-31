--!strict
-- Crée les messages de Net et filtre toutes les demandes des joueurs avant les autres services.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local RateLimiter = require(ServerScriptService.Server.Domain.RateLimiter)
local RequestShape = require(ServerScriptService.Server.Domain.RequestShape)

type Handler = (player: Player, ...any) -> ()

local NetService = {}

local limiter = RateLimiter.new(Config.requests.maxPerWindow, Config.requests.windowSeconds)
local handlers: { [string]: Handler } = {}
local publicEvents: { [string]: RemoteEvent } = {}
local allEvents: { [string]: RemoteEvent } = {}

-- Muet hors de Studio : un tricheur ne doit pas pouvoir remplir le journal du serveur.
local function reportRefusal(player: Player, name: string, reason: string)
	if RunService:IsStudio() then
		warn(`[Réseau] {player.Name} : {name} refusé, {reason}`)
	end
end

local function receive(player: Player, name: string, kinds: { string }, ...: any)
	if not limiter.allow(player.UserId, name, os.clock()) then
		reportRefusal(player, name, "trop de demandes")
		return
	end
	if not RequestShape.isValid(kinds, table.pack(...), Config.requests.maxTextLength) then
		reportRefusal(player, name, "demande mal formée")
		return
	end
	local handler = handlers[name]
	if handler then
		handler(player, ...)
	end
end

local function createMessage(name: string, folder: Folder): RemoteEvent
	local message = Instance.new("RemoteEvent")
	message.Name = name
	message.Parent = folder
	return message
end

local function createRequests(requests: { [string]: { string } }, folder: Folder)
	for name, kinds in requests do
		createMessage(name, folder).OnServerEvent:Connect(function(player, ...)
			receive(player, name, kinds, ...)
		end)
	end
end

-- `handler` ne reçoit que des demandes bien formées. Il doit encore vérifier qu'elles sont permises.
function NetService.onRequest(name: Net.RequestName, handler: Handler)
	assert(not handlers[name], `{name} est déjà traité par un service`)
	handlers[name] = handler
end

function NetService.sendTo(
	player: Player,
	name: Net.PublicEventName | Net.PrivateEventName,
	...: any
)
	allEvents[name]:FireClient(player, ...)
end

function NetService.sendToAll(name: Net.PublicEventName, ...: any)
	local event = publicEvents[name]
	assert(event, `{name} est privé : il ne doit pas partir chez tous les joueurs`)
	event:FireAllClients(...)
end

function NetService.start()
	local folder = Instance.new("Folder")
	folder.Name = Net.folderName

	createRequests(Net.requests, folder)
	if RunService:IsStudio() then
		createRequests(Net.studioRequests, folder)
	end
	for _, name in Net.publicEvents do
		local event = createMessage(name, folder)
		publicEvents[name] = event
		allEvents[name] = event
	end
	for _, name in Net.privateEvents do
		allEvents[name] = createMessage(name, folder)
	end

	Players.PlayerRemoving:Connect(function(player)
		limiter.forget(player.UserId)
	end)
	folder.Parent = ReplicatedStorage
end

return NetService
