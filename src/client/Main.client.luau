--!strict
-- Point d'entrée du joueur : démarre l'interface.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent
local BodyController = require(Client.Controllers.BodyController)
local LobbyScreen = require(Client.Ui.LobbyScreen)
local NetController = require(Client.Controllers.NetController)
local PhaseBar = require(Client.Ui.PhaseBar)
local PromptController = require(Client.Controllers.PromptController)
local StudioTestPanel = require(Client.Ui.StudioTestPanel)
local WeatherController = require(Client.Controllers.WeatherController)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

WeatherController.start()
PromptController.start()
BodyController.start(if RunService:IsStudio() then StudioTestPanel.reportShown else nil)
StudioTestPanel.start()

local updateLobby = LobbyScreen.create(playerGui)
local updatePhase = PhaseBar.create(playerGui)
NetController.onEvent("MatchState", function(state)
	updateLobby(state)
	updatePhase(state)
	PromptController.setPhase(state.phase)
end)

print("[Remplacé] Joueur prêt")
