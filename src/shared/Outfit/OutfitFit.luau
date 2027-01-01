--!strict
-- Ajuste une tenue au corps du joueur. Les tenues sont dessinées pour un corps simple, mais Roblox
-- donne parfois des bras, des jambes ou une tête d'une autre taille.

local OutfitPen = require("./OutfitPen")

type Axes = OutfitPen.Axes
-- Place du milieu d'un membre quand le personnage est debout, et taille de ce membre.
export type Limb = { at: Axes, size: Axes }
-- Milieu d'une partie du corps, en haut et en bas.
type Line = { top: Axes, bottom: Axes }

-- Étirement accepté. Au-delà, la tenue serait méconnaissable.
local MIN_STRETCH = 0.7
local MAX_STRETCH = 1.4

local OutfitFit = {}

local function measure(limbs: { [string]: Limb }, upper: string, lower: string): Line?
	local top, bottom = limbs[upper], limbs[lower]
	if not top or not bottom then
		return nil
	end
	return {
		top = { x = top.at.x, y = top.at.y + top.size.y / 2, z = top.at.z },
		bottom = { x = bottom.at.x, y = bottom.at.y - bottom.size.y / 2, z = bottom.at.z },
	}
end

local function getLine(limbs: { [string]: Limb }, name: string): Line?
	if string.find(name, "Torso") then
		return measure(limbs, "UpperTorso", "LowerTorso")
	end
	local side = if string.find(name, "^Left") then "Left" else "Right"
	if string.find(name, "Arm") or string.find(name, "Hand") then
		return measure(limbs, `{side}UpperArm`, `{side}Hand`)
	end
	return measure(limbs, `{side}UpperLeg`, `{side}Foot`)
end

local function clamp(stretch: number): number
	return math.clamp(stretch, MIN_STRETCH, MAX_STRETCH)
end

-- Place d'un point du dessin sur le corps mesuré, et étirement de la tenue à cet endroit.
-- `point` part du milieu du membre `name` du corps simple. La place rendue est dans le même repère
-- que `limbs`. nil s'il manque un membre.
function OutfitFit.place(limbs: { [string]: Limb }, name: string, point: Axes): (Axes?, Axes?)
	local simple = OutfitPen.body[name]
	local real = limbs[name]
	if not simple or not real then
		return nil, nil
	end
	if name == "Head" then
		local stretch = {
			x = clamp(real.size.x / simple.size.x),
			y = clamp(real.size.y / simple.size.y),
			z = clamp(real.size.z / simple.size.z),
		}
		return {
			x = real.at.x + point.x * stretch.x,
			y = real.at.y + point.y * stretch.y,
			z = real.at.z + point.z * stretch.z,
		},
			stretch
	end

	local from, to = getLine(OutfitPen.body, name), getLine(limbs, name)
	if not from or not to then
		return nil, nil
	end
	local height = clamp((to.top.y - to.bottom.y) / (from.top.y - from.bottom.y))
	-- Le torse va d'une épaule à l'autre, quelle que soit leur distance.
	local width = 1
	local shoulder = limbs.RightUpperArm
	if string.find(name, "Torso") and shoulder then
		width = clamp(shoulder.at.x / OutfitPen.body.RightUpperArm.at.x)
	end
	-- Part du chemin entre le haut et le bas.
	local y = simple.at.y + point.y
	local way = (from.top.y - y) / (from.top.y - from.bottom.y)
	return {
		x = to.top.x + (to.bottom.x - to.top.x) * way + point.x * width,
		y = (to.top.y + to.bottom.y) / 2 + (y - (from.top.y + from.bottom.y) / 2) * height,
		z = to.top.z + (to.bottom.z - to.top.z) * way + point.z,
	}, { x = width, y = height, z = 1 }
end

return OutfitFit
