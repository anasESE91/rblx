--!strict
-- Choisit les textes selon la langue. Pour ajouter une langue : un fichier et une ligne ici.

local En = require("./En")
local Fr = require("./Fr")

export type TextSet = typeof(En)

local languages: { [string]: TextSet } = {
	en = En,
	fr = Fr,
}

local Texts = {
	languages = languages,
}

-- `localeId` vient de Roblox, par exemple "fr-fr" ou "fr-ca". Toute autre langue donne l'anglais.
function Texts.forLocale(localeId: string): TextSet
	local language = string.match(string.lower(localeId), "^%a+")
	return if language then languages[language] or En else En
end

return Texts
