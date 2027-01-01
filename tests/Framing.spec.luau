local Framing = require("../src/shared/Framing")

-- Plus grande place prise à l'écran par un coin du bloc : 1 touche le bord.
local function getReach(size, view)
	local distance = Framing.getDistance(size, view)
	local turn, tilt = math.rad(view.turn), math.rad(view.tilt)
	local slope = math.tan(math.rad(view.fieldOfView / 2))
	local reach = 0
	for _, a in { -0.5, 0.5 } do
		for _, b in { -0.5, 0.5 } do
			for _, c in { -0.5, 0.5 } do
				local x, y, z = a * size.width, b * size.height, c * size.depth
				local right = x * math.cos(turn) - z * math.sin(turn)
				local back = x * math.sin(turn) + z * math.cos(turn)
				local up = y * math.cos(tilt) - back * math.sin(tilt)
				local near = distance - (y * math.sin(tilt) + back * math.cos(tilt))
				assert(near > 0, "la caméra est dans le bloc")
				reach = math.max(reach, math.abs(up) / near / slope)
				reach = math.max(reach, math.abs(right) / near / slope / view.aspect)
			end
		end
	end
	return reach
end

return {
	["le corps entier tient dans l'image, sans être minuscule"] = function()
		for _, size in
			{
				{ width = 3, height = 6, depth = 2 },
				{ width = 6, height = 6, depth = 2 },
				{ width = 2, height = 9, depth = 5 },
			}
		do
			for _, aspect in { 0.6, 1, 1.7 } do
				local view = { turn = 205, tilt = 8, fieldOfView = 40, aspect = aspect }
				local reach = getReach(size, view)
				assert(reach <= 1 + 1e-9, `{size.width}x{size.height}, image {aspect} : {reach}`)
				assert(reach > 0.7, `{size.width}x{size.height}, image {aspect} : {reach}`)
			end
		end
	end,
}
