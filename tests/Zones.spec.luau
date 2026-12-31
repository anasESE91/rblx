local Zones = require("../src/server/Domain/Zones")

local SIZE = { X = 40, Y = 20, Z = 30 }

return {
	["un point au centre est dedans"] = function()
		assert(Zones.contains(SIZE, { X = 0, Y = 0, Z = 0 }))
	end,

	["un point sur le bord est dedans"] = function()
		assert(Zones.contains(SIZE, { X = 20, Y = -10, Z = 15 }))
	end,

	["un point qui dépasse d'un seul côté est dehors"] = function()
		assert(not Zones.contains(SIZE, { X = 20.1, Y = 0, Z = 0 }))
		assert(not Zones.contains(SIZE, { X = 0, Y = 10.1, Z = 0 }))
		assert(not Zones.contains(SIZE, { X = 0, Y = 0, Z = -15.1 }))
	end,

	["une position invalide est dehors"] = function()
		assert(not Zones.contains(SIZE, { X = 0 / 0, Y = 0, Z = 0 }))
	end,
}
