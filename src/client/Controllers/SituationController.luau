--!strict
-- Situation du joueur de cet appareil : phase, rôle, abri et témoins. Sert au froid et aux
-- silhouettes, et n'est envoyée à personne.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChaletController = require(script.Parent.ChaletController)
local Cold = require(ReplicatedStorage.Shared.Cold)
local NearbyController = require(script.Parent.NearbyController)
local Net = require(ReplicatedStorage.Shared.Net)

local SituationController = {}

local currentPhase = "lobby"
local currentRole: Net.Role = "human"

function SituationController.setPhase(phase: string)
	currentPhase = phase
	-- Une nouvelle partie commence : tout le monde est humain.
	if phase == "lobby" or phase == "intro" then
		currentRole = "human"
	end
end

function SituationController.setRole(role: Net.Role)
	currentRole = role
end

-- Au chalet, avec le feu allumé.
function SituationController.isSheltered(position: Vector3): boolean
	local fireLevel = workspace:GetAttribute("FireLevel")
	local isFireOut = type(fireLevel) == "number" and fireLevel <= 0
	return ChaletController.contains(position) and not isFireOut
end

-- nil tant que le joueur n'a pas de personnage.
function SituationController.get(): Cold.Situation?
	local here = NearbyController.getPosition(Players.LocalPlayer)
	local witnessCount = NearbyController.countWitnesses()
	if not here or not witnessCount then
		return nil
	end
	return {
		phase = currentPhase,
		role = currentRole,
		isSheltered = SituationController.isSheltered(here),
		witnessCount = witnessCount,
	}
end

return SituationController
