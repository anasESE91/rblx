--!strict
-- Commandes de test. Hors de Studio, leurs messages n'existent pas.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ProwlerService = require(ServerScriptService.Server.Services.ProwlerService)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local SurpriseService = require(ServerScriptService.Server.Services.SurpriseService)
local WeatherService = require(ServerScriptService.Server.Services.WeatherService)

local StudioTestService = {}

-- Écrit dans Output chaque entrée et chaque sortie du chalet.
local function reportDoors()
	local wasInside: { [Player]: boolean } = {}
	while true do
		for _, player in Players:GetPlayers() do
			local isInside = PositionService.isInChalet(player)
			if isInside ~= nil and isInside ~= wasInside[player] then
				wasInside[player] = isInside
				print(`[Test] {player.Name} est {if isInside then "dedans" else "dehors"}`)
			end
		end
		task.wait(0.25)
	end
end

function StudioTestService.start()
	if not RunService:IsStudio() then
		return
	end

	NetService.onRequest("StudioFreezeMe", function(player)
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			InvestigationService.freeze(character, character:GetPivot(), {})
		end
	end)
	NetService.onRequest("StudioChangeWeather", function()
		WeatherService.set(if WeatherService.get() == "night" then "day" else "night")
	end)
	NetService.onRequest("StudioNextPhase", function()
		MatchService.endPhase()
	end)
	NetService.onRequest("StudioGiveShop", ShopService.giveAll)
	NetService.onRequest("StudioSurprise", SurpriseService.showNext)
	NetService.onRequest("StudioExileMe", function(player)
		-- Un vrai exil a lieu à la fin du vote : en plein jour, l'écran de vote resterait ouvert.
		if MatchService.getPhase() == "night" then
			ProwlerService.exile(player, MatchService.getState().night)
		else
			print("[Test] Devenir rôdeur : attends la nuit")
		end
	end)
	task.spawn(reportDoors)
end

return StudioTestService
