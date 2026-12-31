--!strict
-- Point d'entrée du joueur : démarre l'interface.

local RunService = game:GetService("RunService")

local Client = script.Parent
local BodyController = require(Client.Controllers.BodyController)
local StudioTestPanel = require(Client.Ui.StudioTestPanel)
local WeatherController = require(Client.Controllers.WeatherController)

WeatherController.start()
BodyController.start(if RunService:IsStudio() then StudioTestPanel.reportShown else nil)
StudioTestPanel.start()

print("[Remplacé] Joueur prêt")
