--!strict
-- Point d'entrée du serveur : démarre les services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local StudioTestService = require(ServerScriptService.Server.Services.StudioTestService)

NetService.start()
InvestigationService.start()
MatchService.start()
StudioTestService.start()

print(`[Remplacé] Serveur prêt, parties de {Config.players.min} à {Config.players.max} joueurs`)
