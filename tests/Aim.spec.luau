local roblox = require("@lune/roblox")

local Aim = require("../src/shared/Aim")
local Config = require("../src/shared/Config")

local Vector3 = roblox.Vector3

local CAMERA = Vector3.new(0, 8, 12)
local TARGET = Vector3.new(0, 3, -6)

local function isOnTarget(point)
	local direction = (point - CAMERA).Unit
	return Aim.isOnTarget(CAMERA, direction, TARGET, Config.attack.clickRadius)
end

return {
	["un clic court et immobile compte, tourner la caméra ne compte pas"] = function()
		local limits = Config.attack
		assert(Aim.isClick(0.1, 0, limits))
		assert(Aim.isClick(limits.clickSeconds, limits.clickPixels, limits))
		assert(not Aim.isClick(limits.clickSeconds + 0.01, 0, limits), "bouton gardé enfoncé")
		assert(not Aim.isClick(0.1, limits.clickPixels + 1, limits), "souris déplacée")
	end,

	["cliquer sur la tête, le corps ou les pieds touche le joueur"] = function()
		for _, height in { -2.8, 0, 2 } do
			assert(isOnTarget(TARGET + Vector3.new(0, height, 0)), `hauteur {height}`)
		end
	end,

	["cliquer à côté du joueur ne le touche pas"] = function()
		assert(not isOnTarget(TARGET + Vector3.new(6, 0, 0)))
		assert(not isOnTarget(TARGET + Vector3.new(0, 8, 0)))
	end,

	["un joueur derrière la caméra n'est jamais touché"] = function()
		local direction = (CAMERA - TARGET).Unit
		assert(not Aim.isOnTarget(CAMERA, direction, TARGET, Config.attack.clickRadius))
	end,
}
