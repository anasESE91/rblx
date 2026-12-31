--!strict
-- Dit si un point est dans un volume de la carte.

local Zones = {}

-- `offset` est la position par rapport au centre du volume, dans son orientation.
function Zones.contains(size: Vector3, offset: Vector3): boolean
	return math.abs(offset.X) <= size.X / 2
		and math.abs(offset.Y) <= size.Y / 2
		and math.abs(offset.Z) <= size.Z / 2
end

return Zones
