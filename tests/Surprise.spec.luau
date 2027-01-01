local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Config = require("../src/shared/Config")
local Surprise = require("../src/server/Domain/Surprise")

local SETTINGS = Config.surprise
local NIGHT = Config.match.nightSeconds
local ROLLS = { 0, 0.2, 0.4, 0.6, 0.8, 0.999, 1 }

return {
	["chaque surprise a une durée"] = function()
		local count = 0
		for _ in SETTINGS.seconds do
			count += 1
		end
		assert(count == #Surprise.kinds)
		for _, kind in Surprise.kinds do
			assert(SETTINGS.seconds[kind] >= SETTINGS.noticeSeconds, `{kind} est trop courte`)
		end
	end,

	["elle commence après le départ et finit avant le jour"] = function()
		for _, roll in ROLLS do
			local at = Surprise.pickMoment(roll, SETTINGS)
			assert(at >= 15 and at <= SETTINGS.latest, `surprise à {at} s`)
			for kind, seconds in SETTINGS.seconds do
				assert(at + seconds < NIGHT, `{kind} dépasse la nuit`)
			end
		end
		assert(Surprise.pickMoment(0, SETTINGS) < Surprise.pickMoment(1, SETTINGS))
	end,

	["après elle, il reste le temps de rapporter du bois"] = function()
		-- Aller et retour vers la zone la plus proche, environ 90 studs, à 16 studs par seconde.
		local trip = 2 * 90 / 16 + Config.tasks.holdSeconds
		for _, seconds in SETTINGS.seconds do
			assert(NIGHT - SETTINGS.latest - seconds > 2 * trip)
		end
	end,

	["jamais la même deux nuits de suite"] = function()
		for _, last in Surprise.kinds do
			for _, roll in ROLLS do
				assert(Surprise.pick(roll, last, true) ~= last, last)
				assert(Surprise.pick(roll, last, false) ~= last, last)
			end
		end
	end,

	["elles ont toutes la même chance"] = function()
		local counts = {}
		for step = 0, 299 do
			local kind = Surprise.pick(step / 300, nil, true)
			counts[kind] = (counts[kind] or 0) + 1
		end
		for _, kind in Surprise.kinds do
			assert(counts[kind] == 100, `{kind} : {counts[kind]} sur 300`)
		end
	end,

	["un feu presque éteint ne faiblit pas"] = function()
		for _, last in { false, "gust", "lampsOut" } do
			for _, roll in ROLLS do
				assert(Surprise.pick(roll, last or nil, false) ~= "fireDip")
			end
		end
	end,

	["une rafale cache presque tout, sauf le joueur lui-même"] = function()
		local project = serde.decode("json", fs.readFile("default.project.json"))
		local zoom = project.tree.StarterPlayer["$properties"].CameraMaxZoomDistance
		assert(SETTINGS.gustViewDistance > zoom, "le joueur ne se voit plus")
		assert(SETTINGS.gustViewDistance < Config.weather.nightViewDistance * 2 / 3)
	end,
}
