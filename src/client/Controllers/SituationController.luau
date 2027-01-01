--!strict
-- Situation du joueur de cet appareil : phase, rôle, abri et témoins. Sert au froid et aux
-- silhouettes, et n'est envoyée à personne.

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

-- nil tant que le joueur n'a pas de personnage.
function SituationController.get(): Cold.Situation?
	local witnesses = NearbyController.listWitnesses()
	if not witnesses then
		return nil
	end
	local fireLevel = workspace:GetAttribute("FireLevel")
	local isFireOut = type(fireLevel) == "number" and fireLevel <= 0
	return {
		phase = currentPhase,
		role = currentRole,
		isSheltered = ChaletController.isInside() and not isFireOut,
		witnessCount = #witnesses,
	}
end

return SituationController
