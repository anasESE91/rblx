--!strict
-- Distance d'une caméra qui doit voir un bloc entier. Angles en degrés.

export type Size = { width: number, height: number, depth: number }
export type View = {
	-- Autour du bloc, puis au-dessus de lui.
	turn: number,
	tilt: number,
	-- Ouverture verticale de la caméra.
	fieldOfView: number,
	-- Largeur de l'image divisée par sa hauteur.
	aspect: number,
}

local Framing = {}

function Framing.getDistance(size: Size, view: View): number
	local sin, cos =
		math.abs(math.sin(math.rad(view.turn))), math.abs(math.cos(math.rad(view.turn)))
	local up, ahead = math.sin(math.rad(view.tilt)), math.cos(math.rad(view.tilt))
	-- Boîte qui contient le bloc, une fois tourné puis penché.
	local width = size.width * cos + size.depth * sin
	local flatDepth = size.width * sin + size.depth * cos
	local height = size.height * ahead + flatDepth * up
	local depth = size.height * up + flatDepth * ahead
	local slope = math.tan(math.rad(view.fieldOfView / 2))
	return math.max(height, width / view.aspect) / 2 / slope + depth / 2
end

return Framing
