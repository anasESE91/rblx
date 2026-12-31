--!strict
-- Point d'entrée du serveur : démarre les services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local StudioTestService = require(ServerScriptService.Server.Services.StudioTestService)
local WeatherService = require(ServerScriptService.Server.Services.WeatherService)

NetService.start()
WeatherService.set("day")
InvestigationService.start()
StudioTestService.start()

print(`[Remplacé] Serveur prêt, parties de {Config.players.min} à {Config.players.max} joueurs`)
