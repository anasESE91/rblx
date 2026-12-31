--!strict
-- Commandes de test. Hors de Studio, leurs messages n'existent pas.

local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)
local NetService = require(ServerScriptService.Server.Services.NetService)

local StudioTestService = {}

function StudioTestService.start()
	if not RunService:IsStudio() then
		return
	end

	NetService.onRequest("StudioFreezeMe", function(player)
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			InvestigationService.freeze(character)
		end
	end)
end

return StudioTestService
