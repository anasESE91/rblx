--!strict
-- Commandes de test. Hors de Studio, rien n'est créé : le vrai jeu n'a pas ce message.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local InvestigationService = require(ServerScriptService.Server.Services.InvestigationService)

local StudioTestService = {}

function StudioTestService.start()
	if not RunService:IsStudio() then
		return
	end

	local freezeMe = Instance.new("RemoteEvent")
	freezeMe.Name = "StudioFreezeMe"
	freezeMe.OnServerEvent:Connect(function(player)
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			InvestigationService.freeze(character)
		end
	end)
	freezeMe.Parent = ReplicatedStorage
end

return StudioTestService
