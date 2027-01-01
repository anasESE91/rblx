--!strict
-- Crayon des tenues : dessine des formes simples sur un personnage debout, en studs.
--
-- Les places se comptent depuis le sol, entre les pieds : x vers la droite du joueur, y vers le haut,
-- et l'avant vers -z. Un membre qui existe des deux côtés se dessine à droite : le gauche suit.

export type Axes = { x: number, y: number, z: number }
export type Shape = "block" | "ball" | "cylinder" | "wedge"
export type Piece = {
	limb: string,
	shape: Shape,
	-- Couleur, ou "player" et "playerShade" pour celle du joueur et sa version plus sombre.
	color: string,
	size: Axes,
	-- Place depuis le milieu du membre, et angles en degrés.
	at: Axes,
	turn: Axes,
}
-- Un cercle de boules : rayons, et angles du début et de la fin. 0 est devant, 90 à droite.
export type Ring = { count: number, x: number, z: number, from: number?, to: number? }

type Triple = { number }

-- Corps simple de Roblox, debout : milieu et taille de chaque membre.
local SIMPLE: { [string]: { at: Triple, size: Triple } } = {
	Head = { at = { 0, 4.6, 0 }, size = { 1.2, 1.2, 1.2 } },
	UpperTorso = { at = { 0, 3.2, 0 }, size = { 2, 1.6, 1 } },
	LowerTorso = { at = { 0, 2.2, 0 }, size = { 2, 0.4, 1 } },
	UpperArm = { at = { 1.5, 3.37, 0 }, size = { 1, 1.17, 1 } },
	LowerArm = { at = { 1.5, 2.78, 0 }, size = { 1, 1.05, 1 } },
	Hand = { at = { 1.5, 2.15, 0 }, size = { 1, 0.3, 1 } },
	UpperLeg = { at = { 0.5, 1.58, 0 }, size = { 1, 1.22, 1 } },
	LowerLeg = { at = { 0.5, 0.8, 0 }, size = { 1, 1.19, 1 } },
	Foot = { at = { 0.5, 0.15, 0 }, size = { 1, 0.3, 1 } },
}

local OutfitPen = {}

local function isPaired(limb: string): boolean
	return SIMPLE[limb].at[1] ~= 0
end

local function toAxes(triple: Triple, side: number): Axes
	return { x = triple[1] * side, y = triple[2], z = triple[3] }
end

-- Le même corps, avec les membres de gauche et de droite.
OutfitPen.body = {} :: { [string]: { at: Axes, size: Axes } }
for limb, part in SIMPLE do
	if isPaired(limb) then
		for name, side in { Right = 1, Left = -1 } :: { [string]: number } do
			OutfitPen.body[name .. limb] =
				{ at = toAxes(part.at, side), size = toAxes(part.size, 1) }
		end
	else
		OutfitPen.body[limb] = { at = toAxes(part.at, 1), size = toAxes(part.size, 1) }
	end
end

-- Angles d'une forme tournée vers l'extérieur d'un cercle, et dont le bas s'écarte de `lean` degrés.
local function face(degrees: number, lean: number): Triple
	local sin, cos = math.sin(math.rad(-degrees)), math.cos(math.rad(-degrees))
	local leanSin, leanCos = math.sin(math.rad(lean)), math.cos(math.rad(lean))
	return {
		math.deg(math.atan2(leanSin, cos * leanCos)),
		math.deg(math.asin(math.clamp(sin * leanCos, -1, 1))),
		math.deg(math.atan2(-sin * leanSin, cos)),
	}
end

function OutfitPen.create()
	local pieces: { Piece } = {}
	local pen = { pieces = pieces }

	local function add(
		limb: string,
		shape: Shape,
		color: string,
		size: Triple,
		at: Triple,
		turn: Triple?
	)
		local middle = SIMPLE[limb].at
		local angles = turn or { 0, 0, 0 }
		for _, side in if isPaired(limb) then { 1, -1 } else { 1 } do
			local name = if not isPaired(limb)
				then limb
				elseif side == 1 then `Right{limb}`
				else `Left{limb}`
			table.insert(pieces, {
				limb = name,
				shape = shape,
				color = color,
				size = toAxes(size, 1),
				at = toAxes({ at[1] - middle[1], at[2] - middle[2], at[3] - middle[3] }, side),
				turn = { x = angles[1], y = angles[2] * side, z = angles[3] * side },
			})
		end
	end

	function pen.block(limb: string, color: string, size: Triple, at: Triple, turn: Triple?)
		add(limb, "block", color, size, at, turn)
	end

	-- Peut être aplatie ou allongée.
	function pen.ball(limb: string, color: string, size: Triple, at: Triple, turn: Triple?)
		add(limb, "ball", color, size, at, turn)
	end

	-- Debout. `size` : diamètre, puis hauteur.
	function pen.cylinder(limb: string, color: string, size: Triple, at: Triple, turn: Triple?)
		add(limb, "cylinder", color, { size[1], size[2], size[1] }, at, turn)
	end

	-- Plein derrière, en pente vers l'avant.
	function pen.wedge(limb: string, color: string, size: Triple, at: Triple, turn: Triple?)
		add(limb, "wedge", color, size, at, turn)
	end

	-- Bloc aux côtés arrondis : torse, ceinture, écharpe.
	function pen.slab(limb: string, color: string, size: Triple, at: Triple)
		local flat = size[1] - size[3]
		add(limb, "block", color, { flat, size[2], size[3] }, at)
		for _, side in { -1, 1 } do
			local place = { at[1] + side * flat / 2, at[2], at[3] }
			add(limb, "cylinder", color, { size[3], size[2], size[3] }, place)
		end
	end

	-- Boules en cercle autour du corps : fourrure, col.
	function pen.ring(
		limb: string,
		color: string,
		ring: Ring,
		size: Triple,
		at: Triple,
		lean: number?
	)
		local from, to = ring.from or 0, ring.to or 360
		-- Un cercle complet finit là où il commence.
		local steps = if to - from >= 360 then ring.count else ring.count - 1
		for index = 0, ring.count - 1 do
			local degrees = from + (to - from) * index / steps
			local angle = math.rad(degrees)
			local place = {
				at[1] + math.sin(angle) * ring.x,
				at[2],
				at[3] - math.cos(angle) * ring.z,
			}
			add(limb, "ball", color, size, place, face(degrees, lean or 0))
		end
	end

	-- Boules autour du visage : bord d'une capuche. 0 est en haut, 90 à droite.
	function pen.frame(limb: string, color: string, ring: Ring, size: Triple, at: Triple)
		local from, to = ring.from or 0, ring.to or 360
		local steps = if to - from >= 360 then ring.count else ring.count - 1
		for index = 0, ring.count - 1 do
			local angle = math.rad(from + (to - from) * index / steps)
			local place = {
				at[1] + math.sin(angle) * ring.x,
				at[2] + math.cos(angle) * ring.z,
				at[3],
			}
			add(limb, "ball", color, size, place, { 0, 0, -math.deg(angle) })
		end
	end

	-- Cristal : une colonne avec une pointe. `size` : largeur, hauteur, épaisseur.
	function pen.crystal(limb: string, color: string, size: Triple, at: Triple, turn: Triple?)
		local angles = turn or { 0, 0, 0 }
		add(limb, "block", color, size, at, angles)
		-- La pointe est un carré posé sur un coin, au bout de la colonne.
		local x, z = math.rad(angles[1]), math.rad(angles[3])
		local half = size[2] / 2
		local tip = {
			at[1] - math.sin(z) * half,
			at[2] + math.cos(z) * math.cos(x) * half,
			at[3] + math.cos(z) * math.sin(x) * half,
		}
		local side = size[1] / math.sqrt(2)
		add(limb, "block", color, { side, side, size[3] }, tip, { angles[1], 0, angles[3] + 45 })
	end

	return pen
end

export type Pen = typeof(OutfitPen.create())

return OutfitPen
