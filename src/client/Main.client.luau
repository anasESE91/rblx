--!strict
-- Point d'entrée du joueur : démarre l'interface.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent
local BodyController = require(Client.Controllers.BodyController)
local LampScreen = require(Client.Ui.LampScreen)
local LobbyScreen = require(Client.Ui.LobbyScreen)
local MatchHud = require(Client.Ui.MatchHud)
local NetController = require(Client.Controllers.NetController)
local ProfileController = require(Client.Controllers.ProfileController)
local PromptController = require(Client.Controllers.PromptController)
local ReadyController = require(Client.Controllers.ReadyController)
local ResultScreen = require(Client.Ui.ResultScreen)
local SecretScreen = require(Client.Ui.SecretScreen)
local SoundController = require(Client.Controllers.SoundController)
local StudioTestPanel = require(Client.Ui.StudioTestPanel)
local VoteScreen = require(Client.Ui.VoteScreen)
local WeatherController = require(Client.Controllers.WeatherController)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

WeatherController.start()
PromptController.start()
SoundController.start()
BodyController.start(function(body, seconds)
	SoundController.onBodyShown(body)
	if RunService:IsStudio() then
		StudioTestPanel.reportShown(body, seconds)
	end
end)
StudioTestPanel.start()

local updateLobby = LobbyScreen.create(playerGui)
local setLampPhase = LampScreen.create(playerGui)
local updateHud = MatchHud.create(playerGui)
NetController.onEvent("VoteState", VoteScreen.create(playerGui))
local result = ResultScreen.create(playerGui)
NetController.onEvent("MatchResult", result.show)
NetController.onEvent("ProfileChanged", ProfileController.set)
local secret = SecretScreen.create(playerGui)
NetController.onEvent("PrivateRole", secret.setRole)
NetController.onEvent("PrivateRole", PromptController.setRole)
NetController.onEvent("MatchState", function(state)
	updateLobby(state)
	updateHud(state)
	setLampPhase(state.phase)
	PromptController.setPhase(state.phase)
	secret.setPhase(state.phase)
	SoundController.setPhase(state.phase)
	ReadyController.setPhase(state.phase)
	result.setPhase(state.phase)
end)

print("[Remplacé] Joueur prêt")
