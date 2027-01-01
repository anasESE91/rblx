local Config = require("../src/shared/Config")
local Movement = require("../src/server/Domain/Movement")

local SETTINGS = Config.movement
-- Vitesse normale d'un personnage Roblox.
local WALK = 16
local TICK = SETTINGS.checkSeconds

-- Suit une liste de places, une par contrôle. Renvoie le nombre de refus et le dernier suivi.
local function follow(places, track)
	track = track or Movement.begin(places[1], SETTINGS)
	local refused = 0
	for _, place in places do
		local isPossible
		track, isPossible = Movement.step(track, place, TICK, SETTINGS)
		if not isPossible then
			refused += 1
		end
	end
	return refused, track
end

-- Marche vers X à `speed` studs par seconde.
local function walk(speed, seconds, from)
	local places = {}
	for index = 0, seconds / TICK do
		table.insert(places, { x = (from or 0) + speed * TICK * index, z = 0 })
	end
	return places
end

return {
	["marcher longtemps est permis"] = function()
		assert(follow(walk(WALK, 300)) == 0)
	end,

	["un blocage du réseau de 2 secondes est pardonné, même deux fois de suite"] = function()
		local _, track = follow(walk(WALK, 60))
		local x = WALK * 60
		for _ = 1, 2 do
			-- Il reste sur place pour le serveur, puis avance d'un coup.
			for _ = 1, 2 / TICK do
				track = Movement.step(track, { x = x, z = 0 }, TICK, SETTINGS)
			end
			x += WALK * 2
			local isPossible
			track, isPossible = Movement.step(track, { x = x, z = 0 }, TICK, SETTINGS)
			assert(isPossible, "joueur puni à cause de sa connexion")
			local refused
			refused, track = follow(walk(WALK, 5, x), track)
			assert(refused == 0)
			x += WALK * 5
		end
	end,

	["une téléportation est refusée, et la bonne place est gardée"] = function()
		local _, track = follow(walk(WALK, 10))
		local isPossible
		track, isPossible = Movement.step(track, { x = 400, z = 80 }, TICK, SETTINGS)
		assert(not isPossible)
		assert(track.place.x == WALK * 10 and track.place.z == 0)
	end,

	["insister ne sert à rien"] = function()
		local track = Movement.begin({ x = 0, z = 0 }, SETTINGS)
		for _ = 1, 60 / TICK do
			local isPossible
			track, isPossible = Movement.step(track, { x = 120, z = 0 }, TICK, SETTINGS)
			assert(not isPossible)
		end
	end,

	["courir 2 fois trop vite est refusé en quelques secondes"] = function()
		assert(follow(walk(WALK * 2, 6)) > 0)
	end,

	["de petits sauts ne font pas aller plus vite que permis"] = function()
		-- Le tricheur tente à chaque contrôle le plus grand saut possible.
		local track = Movement.begin({ x = 0, z = 0 }, SETTINGS)
		for _ = 1, 60 / TICK do
			for jump = 60, 1, -1 do
				local after, isPossible =
					Movement.step(track, { x = track.place.x + jump, z = 0 }, 0, SETTINGS)
				if isPossible then
					track = after
					break
				end
			end
			track = Movement.step(track, track.place, TICK, SETTINGS)
		end
		local limit = SETTINGS.maxSpeed * (60 + SETTINGS.lagSeconds)
		assert(track.place.x <= limit, `{track.place.x} studs en une minute`)
	end,

	["la marge couvre la vitesse normale et le réseau"] = function()
		assert(SETTINGS.maxSpeed >= WALK * 1.2)
		assert(SETTINGS.lagSeconds >= 2)
	end,
}
