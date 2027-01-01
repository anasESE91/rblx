--!strict
-- Point d'entrée du serveur : démarre les services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticService = require(ServerScriptService.Server.Services.CosmeticService)
local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local OutfitService = require(ServerScriptService.Server.Services.OutfitService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local ProwlerService = require(ServerScriptService.Server.Services.ProwlerService)
local ReplacementService = require(ServerScriptService.Server.Services.ReplacementService)
local ResultService = require(ServerScriptService.Server.Services.ResultService)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local StudioTestService = require(ServerScriptService.Server.Services.StudioTestService)
local SurpriseService = require(ServerScriptService.Server.Services.SurpriseService)
local SurvivalService = require(ServerScriptService.Server.Services.SurvivalService)
local VoteService = require(ServerScriptService.Server.Services.VoteService)

NetService.start()
InvestigationService.start()
SurvivalService.start()
SurpriseService.start(SurvivalService.canFireDip)
ReplacementService.start()
ProwlerService.start()
VoteService.start()
OutfitService.start()
CosmeticService.start()
ShopService.start()
ProgressionService.start()
ResultService.start()
-- En dernier parmi les règles : les autres services écoutent déjà les phases.
MatchService.start()
StudioTestService.start()

print(`[Remplacé] Serveur prêt, parties de {Config.players.min} à {Config.players.max} joueurs`)
