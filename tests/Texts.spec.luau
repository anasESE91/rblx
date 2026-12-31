local En = require("../src/shared/I18n/En")
local Fr = require("../src/shared/I18n/Fr")
local Texts = require("../src/shared/I18n/Texts")

-- Emplacements à remplir d'un texte, comme %d.
local function getPlaces(text)
	local places = {}
	for place in string.gmatch(text, "%%%a") do
		table.insert(places, place)
	end
	return places
end

return {
	["chaque texte existe dans toutes les langues"] = function()
		for language, texts in Texts.languages do
			for name in En do
				assert(texts[name] ~= nil, `{name} manque dans la langue {language}`)
			end
			for name in texts do
				assert(En[name] ~= nil, `{name} existe dans la langue {language}, pas en anglais`)
			end
		end
	end,

	["aucun texte n'est vide"] = function()
		for language, texts in Texts.languages do
			for name, text in texts do
				assert(string.find(text, "%S"), `{name} est vide dans la langue {language}`)
			end
		end
	end,

	["les emplacements des nombres sont les mêmes partout"] = function()
		for language, texts in Texts.languages do
			for name, text in texts do
				local expected = table.concat(getPlaces(En[name]), " ")
				local places = table.concat(getPlaces(text), " ")
				assert(places == expected, `{name} : « {places} » dans la langue {language}`)
			end
		end
	end,

	["un compte en français a les textes français"] = function()
		for _, localeId in { "fr-fr", "fr-ca", "FR-FR", "fr" } do
			assert(Texts.forLocale(localeId) == Fr, localeId)
		end
	end,

	["un compte en anglais a les textes anglais"] = function()
		for _, localeId in { "en-us", "en-gb" } do
			assert(Texts.forLocale(localeId) == En, localeId)
		end
	end,

	["l'anglais sert de secours"] = function()
		for _, localeId in { "es-es", "zh-hans", "c", "", "???" } do
			assert(Texts.forLocale(localeId) == En, localeId)
		end
	end,
}
