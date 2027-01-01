--!strict
-- Repère les déplacements impossibles. Chaque joueur a une réserve de distance, qui se remplit avec
-- le temps à la vitesse permise. Une connexion bloquée un moment remplit la réserve, puis le joueur
-- avance d'un coup : c'est permis. Une téléportation vide la réserve : c'est refusé.

export type Point = { x: number, z: number }

export type Track = {
	-- Dernière bonne place.
	place: Point,
	-- Distance encore permise, en studs.
	reserve: number,
}

export type Settings = {
	-- Studs par seconde, avec une marge sur la vitesse normale.
	maxSpeed: number,
	-- Temps de blocage du réseau pardonné.
	lagSeconds: number,
}

local Movement = {}

local function getLimit(settings: Settings): number
	return settings.maxSpeed * settings.lagSeconds
end

function Movement.begin(place: Point, settings: Settings): Track
	return { place = place, reserve = getLimit(settings) }
end

-- `elapsed` : temps depuis le dernier appel. Renvoie le nouveau suivi, et faux si le déplacement est
-- impossible : la bonne place ne change pas alors. La hauteur ne compte pas, car une chute va vite.
function Movement.step(
	track: Track,
	place: Point,
	elapsed: number,
	settings: Settings
): (Track, boolean)
	local reserve = math.min(getLimit(settings), track.reserve + settings.maxSpeed * elapsed)
	local distance = math.sqrt((place.x - track.place.x) ^ 2 + (place.z - track.place.z) ^ 2)
	if distance <= reserve then
		return { place = place, reserve = reserve - distance }, true
	end
	return { place = track.place, reserve = reserve }, false
end

return Movement
