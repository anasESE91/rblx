local OutfitFit = require("../src/shared/Outfit/OutfitFit")
local OutfitPen = require("../src/shared/Outfit/OutfitPen")

local function isNear(value, expected)
	return math.abs(value - expected) < 1e-6
end

local function isAt(place, x, y, z)
	return isNear(place.x, x) and isNear(place.y, y) and isNear(place.z, z)
end

-- Le corps simple, modifié par `change`, qui reçoit chaque membre.
local function createBody(change)
	local body = {}
	for name, limb in OutfitPen.body do
		body[name] = { at = table.clone(limb.at), size = table.clone(limb.size) }
		if change then
			change(name, body[name])
		end
	end
	return body
end

return {
	["sur le corps simple, la tenue reste comme dessinée"] = function()
		local body = createBody()
		for name, limb in OutfitPen.body do
			local place, stretch = OutfitFit.place(body, name, { x = 0.1, y = -0.2, z = 0.3 })
			assert(isAt(place, limb.at.x + 0.1, limb.at.y - 0.2, limb.at.z + 0.3), name)
			assert(isAt(stretch, 1, 1, 1), name)
		end
	end,

	["une longue main ne descend pas le gant plus bas que la main"] = function()
		-- Même bras en tout, mais la main en prend une plus grande part.
		local body = createBody(function(name, limb)
			if string.find(name, "Hand") then
				limb.size.y = 0.9
				limb.at.y = 2.45
			end
		end)
		local simple = OutfitPen.body.RightHand.at
		local place = OutfitFit.place(body, "RightHand", { x = 0, y = 0, z = 0 })
		assert(isAt(place, simple.x, simple.y, simple.z))
	end,

	["la tenue suit des bras rapprochés et une grosse tête"] = function()
		local body = createBody(function(name, limb)
			if string.find(name, "Arm") or string.find(name, "Hand") then
				limb.at.x *= 0.8
			elseif name == "Head" then
				limb.size = { x = 1.5, y = 1.2, z = 1.2 }
			end
		end)
		local origin = { x = 0, y = 0, z = 0 }
		assert(isNear(OutfitFit.place(body, "LeftLowerArm", origin).x, -1.2))
		local _, torso = OutfitFit.place(body, "UpperTorso", origin)
		assert(isNear(torso.x, 0.8))
		local place, head = OutfitFit.place(body, "Head", { x = 0.6, y = 0, z = 0 })
		assert(isNear(place.x, 0.75) and isNear(head.x, 1.25))
	end,

	["un corps étrange ne déforme pas trop la tenue"] = function()
		local body = createBody(function(_, limb)
			limb.size = { x = 9, y = 9, z = 9 }
		end)
		for name in OutfitPen.body do
			local _, stretch = OutfitFit.place(body, name, { x = 0, y = 0, z = 0 })
			for _, value in stretch do
				assert(value >= 0.7 and value <= 1.4, name)
			end
		end
	end,

	["un membre qui manque est ignoré"] = function()
		local body = createBody()
		body.LeftHand = nil
		local point = { x = 0, y = 0, z = 0 }
		assert(OutfitFit.place(body, "LeftHand", point) == nil)
		assert(OutfitFit.place(body, "LeftUpperArm", point) == nil)
		assert(OutfitFit.place(body, "RightHand", point) ~= nil)
	end,
}
