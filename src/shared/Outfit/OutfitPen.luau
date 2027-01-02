--!strict
-- Crayon des tenues : dessine des formes simples sur un personnage debout, en studs.
--
-- Les places se comptent depuis le sol, entre les pieds : x vers la droite du joueur, y vers le haut,
-- et l'avant vers -z. Un membre qui existe des deux côtés se dessine à droite : le gauche suit.

export type Axes = { x: number, y: number, z: number }
export type Shape = "block" | "ball" | "cylinder" | "wedge" | "corner"
export type Piece = {
	-- Ce qu'elle représente, comme "Crown". C'est son nom dans Studio.
	name: string,
	limb: string,
	shape: Shape,
	-- Couleur, ou "player" et "playerShade" pour celle du joueur et sa version plus sombre, ou "skin"
	-- pour la peau de son avatar.
	color: string,
	size: Axes,
	-- Place depuis le milieu du membre, et angles en degrés.
	at: Axes,
	turn: Axes,
	-- Nom d'une matière de Roblox. "Neon" brille.
	material: string,
	-- Objet tenu en main, que `OutfitPen.hold` dessine.
	isHeld: boolean,
	-- Lumière et particules qui partent d'elle, décrites dans `OutfitEffects`.
	effect: string?,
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

local function toAxes(triple: Triple, side: number): Axes
	return { x = triple[1] * side, y = triple[2], z = triple[3] }
end

-- Le même corps, avec les membres de gauche et de droite.
OutfitPen.body = {} :: { [string]: { at: Axes, size: Axes } }
for limb, part in SIMPLE do
	if part.at[1] ~= 0 then
		for name, side in { Right = 1, Left = -1 } :: { [string]: number } do
			OutfitPen.body[name .. limb] =
				{ at = toAxes(part.at, side), size = toAxes(part.size, 1) }
		end
	else
		OutfitPen.body[limb] = { at = toAxes(part.at, 1), size = toAxes(part.size, 1) }
	end
end

-- Un bras ou une jambe se dessine une fois, à droite, pour les deux côtés. "RightHand" ne désigne que
-- la main droite.
local function getCopies(limb: string): { { name: string, side: number } }
	local part = SIMPLE[limb]
	if part and part.at[1] ~= 0 then
		return { { name = `Right{limb}`, side = 1 }, { name = `Left{limb}`, side = -1 } }
	end
	return { { name = limb, side = 1 } }
end

-- Rotation en neuf nombres, ligne par ligne : des angles ne s'ajoutent pas directement.
type Rotation = { number }

-- Même ordre que `CFrame.Angles`.
local function toRotation(turn: Triple): Rotation
	local sx, cx = math.sin(math.rad(turn[1])), math.cos(math.rad(turn[1]))
	local sy, cy = math.sin(math.rad(turn[2])), math.cos(math.rad(turn[2]))
	local sz, cz = math.sin(math.rad(turn[3])), math.cos(math.rad(turn[3]))
	return {
		cy * cz,
		-cy * sz,
		sy,
		cx * sz + sx * sy * cz,
		cx * cz - sx * sy * sz,
		-sx * cy,
		sx * sz - cx * sy * cz,
		sx * cz + cx * sy * sz,
		cx * cy,
	}
end

-- Angles d'une forme tournée de `turn`, puis, dans ce nouveau sens, de `next`.
local function addTurn(turn: Triple, next: Triple): Triple
	local a, b = toRotation(turn), toRotation(next)
	local function cell(row: number, column: number): number
		local start = (row - 1) * 3
		return a[start + 1] * b[column]
			+ a[start + 2] * b[column + 3]
			+ a[start + 3] * b[column + 6]
	end
	return {
		math.deg(math.atan2(-cell(2, 3), cell(3, 3))),
		math.deg(math.asin(math.clamp(cell(1, 3), -1, 1))),
		math.deg(math.atan2(-cell(1, 2), cell(1, 1))),
	}
end

-- Point placé à `x`, `y` et `z` sur une forme tournée de `turn`.
function OutfitPen.along(at: Triple, turn: Triple, x: number, y: number, z: number?): Triple
	local r, depth = toRotation(turn), z or 0
	return {
		at[1] + r[1] * x + r[2] * y + r[3] * depth,
		at[2] + r[4] * x + r[5] * y + r[6] * depth,
		at[3] + r[7] * x + r[8] * y + r[9] * depth,
	}
end

-- Angles d'une forme tournée vers l'extérieur d'un cercle, et dont le bas s'écarte de `lean` degrés.
function OutfitPen.face(degrees: number, lean: number): Triple
	return addTurn({ 0, -degrees, 0 }, { lean, 0, 0 })
end

-- Angles d'une forme dont le haut part de `from` vers `to`, et distance entre les deux.
function OutfitPen.toward(from: Triple, to: Triple): (Triple, number)
	local x, y, z = to[1] - from[1], to[2] - from[2], to[3] - from[3]
	local length = math.sqrt(x * x + y * y + z * z)
	return { math.deg(math.atan2(z, y)), 0, -math.deg(math.asin(x / length)) }, length
end

-- Les quatre quarts d'une pyramide, ceux de devant d'abord, chacun avec l'angle qui met sa pointe au
-- milieu.
local QUARTERS = {
	{ x = 1, z = -1, turn = 180, isLight = true },
	{ x = -1, z = -1, turn = -90, isLight = false },
	{ x = 1, z = 1, turn = 90, isLight = false },
	{ x = -1, z = 1, turn = 0, isLight = true },
}

-- `materials` : matière de chaque couleur. Les autres sont lisses.
function OutfitPen.create(materials: { [string]: string }?)
	local pieces: { Piece } = {}
	local pen = { pieces = pieces }
	local materialOf = materials or {} :: { [string]: string }
	local isGlowing, isHeld = false, false
	local currentName = "Piece"
	local currentEffect: string? = nil

	local function add(
		limb: string,
		shape: Shape,
		color: string,
		size: Triple,
		at: Triple,
		turn: Triple?
	)
		local x, y, z = at[1], at[2], at[3]
		local angles = turn or { 0, 0, 0 }
		for _, copy in getCopies(limb) do
			local middle, side = OutfitPen.body[copy.name].at, copy.side
			local place = { x = x * side - middle.x, y = y - middle.y, z = z - middle.z }
			local copySize, copyTurn = size, { angles[1], angles[2] * side, angles[3] * side }
			if shape == "corner" and side < 0 then
				-- Le reflet d'un coin est le même coin, tourné d'un quart de tour.
				copySize = { size[3], size[2], size[1] }
				copyTurn = addTurn(copyTurn, { 0, 90, 0 })
			end
			if isHeld then
				-- Le bras est dessiné pendant, mais il se tend devant pour tenir un objet : ce qui est
				-- vers l'avant pointera alors vers le haut.
				place = { x = x, y = z, z = -y }
				copyTurn = addTurn({ -90, 0, 0 }, copyTurn)
			end
			table.insert(pieces, {
				name = currentName,
				limb = copy.name,
				shape = shape,
				color = color,
				size = toAxes(copySize, 1),
				at = place,
				turn = toAxes(copyTurn, 1),
				material = if isGlowing then "Neon" else materialOf[color] or "SmoothPlastic",
				isHeld = isHeld,
				effect = currentEffect,
			})
		end
	end

	-- Nom des formes dessinées ensuite.
	function pen.name(name: string)
		currentName = name
	end

	-- Ce que `draw` dessine porte cet effet.
	function pen.effect(name: string, draw: () -> ())
		currentEffect = name
		draw()
		currentEffect = nil
	end

	-- Ce que `draw` dessine brille.
	function pen.glow(draw: () -> ())
		isGlowing = true
		draw()
		isGlowing = false
	end

	-- Objet tenu en main. `draw` le dessine debout, tel qu'il sera bras tendu, depuis le milieu de la
	-- main : ici, { 0, 1, 0 } est un stud au-dessus d'elle.
	function pen.hold(draw: () -> ())
		isHeld = true
		draw()
		isHeld = false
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

	-- Barre de `from` à `to`.
	function pen.bar(limb: string, color: string, width: number, from: Triple, to: Triple)
		local turn, length = OutfitPen.toward(from, to)
		local middle = { (from[1] + to[1]) / 2, (from[2] + to[2]) / 2, (from[3] + to[3]) / 2 }
		add(limb, "block", color, { width, length, width }, middle, turn)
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
			add(limb, "ball", color, size, place, OutfitPen.face(degrees, lean or 0))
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

	-- Éclat pointu à deux facettes, une claire et une sombre. `size` : largeur, hauteur, épaisseur.
	-- `at` est le milieu de sa base.
	function pen.spike(
		limb: string,
		light: string,
		dark: string,
		size: Triple,
		at: Triple,
		turn: Triple?
	)
		local angles = turn or { 0, 0, 0 }
		for _, side in { -1, 1 } do
			add(
				limb,
				"wedge",
				if side < 0 then light else dark,
				{ size[3], size[2], size[1] / 2 },
				OutfitPen.along(at, angles, side * size[1] / 4, size[2] / 2),
				addTurn(angles, { 0, side * -90, 0 })
			)
		end
	end

	-- Pyramide à facettes claires et sombres. Dans `glow`, seules les claires brillent. `at` est le
	-- milieu de sa base. `count` : nombre de quarts, quand le derrière ne se voit pas.
	function pen.pyramid(
		limb: string,
		light: string,
		dark: string,
		size: Triple,
		at: Triple,
		turn: Triple?,
		count: number?
	)
		local angles, wasGlowing = turn or { 0, 0, 0 }, isGlowing
		for index, quarter in QUARTERS do
			if index > (count or #QUARTERS) then
				break
			end
			local width, depth = size[1] / 2, size[3] / 2
			isGlowing = wasGlowing and quarter.isLight
			add(
				limb,
				"corner",
				if quarter.isLight then light else dark,
				if quarter.turn % 180 == 0
					then { width, size[2], depth }
					else { depth, size[2], width },
				OutfitPen.along(
					at,
					angles,
					quarter.x * width / 2,
					size[2] / 2,
					quarter.z * depth / 2
				),
				addTurn(angles, { 0, quarter.turn, 0 })
			)
		end
		isGlowing = wasGlowing
	end

	-- Cristal taillé, une arête devant. `size` : largeur, hauteur de la pointe du haut, puis de celle
	-- du bas, qui peut être nulle. `isSet` : posé contre une surface, qui cache son dos.
	function pen.crystal(
		limb: string,
		light: string,
		dark: string,
		size: Triple,
		at: Triple,
		turn: Triple?,
		isSet: boolean?
	)
		local angles, side = turn or { 0, 0, 0 }, size[1] / math.sqrt(2)
		local edge, count = { 0, 45, 0 }, if isSet then 3 else 4
		pen.pyramid(limb, light, dark, { side, size[2], side }, at, addTurn(angles, edge), count)
		if size[3] > 0 then
			local down = addTurn(addTurn(angles, { 0, 0, 180 }), edge)
			pen.pyramid(limb, light, dark, { side, size[3], side }, at, down, count)
		end
	end

	-- Gros cristal : une colonne et sa pointe. `size` : largeur, puis hauteur de chacune.
	function pen.column(
		limb: string,
		light: string,
		dark: string,
		size: Triple,
		at: Triple,
		turn: Triple?
	)
		local angles, side = turn or { 0, 0, 0 }, size[1] / math.sqrt(2)
		local middle = OutfitPen.along(at, angles, 0, size[2] / 2)
		add(limb, "block", dark, { side, size[2], side }, middle, addTurn(angles, { 0, 45, 0 }))
		local top = OutfitPen.along(at, angles, 0, size[2])
		pen.crystal(limb, light, dark, { size[1], size[3], 0 }, top, angles)
	end

	-- Pierre taillée en losange, qui dépasse vers l'avant. `size` : largeur, puis relief.
	function pen.gem(
		limb: string,
		light: string,
		dark: string,
		size: Triple,
		at: Triple,
		turn: Triple?
	)
		local side = size[1] / math.sqrt(2)
		local front = addTurn(turn or { 0, 0, 0 }, addTurn({ -90, 0, 0 }, { 0, 45, 0 }))
		pen.pyramid(limb, light, dark, { side, size[2], side }, at, front)
	end

	return pen
end

export type Pen = typeof(OutfitPen.create())

return OutfitPen
