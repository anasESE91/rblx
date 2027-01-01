--!strict
-- Calculs de la boussole de l'Explorateur : quel tas de bois montrer, et dans quel sens.

export type Point = { x: number, z: number }

local Compass = {}

-- Point le plus proche et sa distance. nil s'il n'y en a aucun.
function Compass.findNearest(here: Point, points: { Point }): (Point?, number)
	local nearest: Point? = nil
	local nearestDistance = math.huge
	for _, point in points do
		local distance = math.sqrt((point.x - here.x) ^ 2 + (point.z - here.z) ^ 2)
		if distance < nearestDistance then
			nearest, nearestDistance = point, distance
		end
	end
	return nearest, nearestDistance
end

-- Angle de l'aiguille en degrés : 0 droit devant, 90 à droite. `look` : où regarde la caméra.
function Compass.getTurn(here: Point, target: Point, look: Point): number
	local x, z = target.x - here.x, target.z - here.z
	local ahead = x * look.x + z * look.z
	local right = z * look.x - x * look.z
	return math.deg(math.atan2(right, ahead))
end

return Compass
