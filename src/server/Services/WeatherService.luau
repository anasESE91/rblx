--!strict
-- Le serveur décide s'il fait jour ou nuit. L'attribut est copié chez tous les joueurs, y compris
-- ceux qui arrivent plus tard, et chaque appareil fait la transition (WeatherController).

local Lighting = game:GetService("Lighting")

export type Weather = "day" | "night"

local WeatherService = {}

local current: Weather = "day"

function WeatherService.get(): Weather
	return current
end

function WeatherService.set(weather: Weather)
	current = weather
	Lighting:SetAttribute("Weather", weather)
end

return WeatherService
