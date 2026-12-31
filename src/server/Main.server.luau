--!strict
-- Point d'entrée du serveur : démarre les services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

print(`[Remplacé] Serveur prêt, parties de {Config.players.min} à {Config.players.max} joueurs`)
