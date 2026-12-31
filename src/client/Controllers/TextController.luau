--!strict
-- Donne les textes dans la langue du compte Roblox du joueur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Texts = require(ReplicatedStorage.Shared.I18n.Texts)

local TextController = {}

-- À appeler à la création de chaque écran : le joueur peut changer de langue en cours de jeu.
function TextController.get(): Texts.TextSet
	return Texts.forLocale(Players.LocalPlayer.LocaleId)
end

return TextController
