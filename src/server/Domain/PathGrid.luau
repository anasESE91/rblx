--!strict
-- Chemin d'un robot, vu de dessus. La carte est découpée en carrés, libres ou pris par un arbre, un
-- mur ou un meuble. Le chemin contourne les carrés pris, puis perd ses détours inutiles.

export type Point = { x: number, z: number }
-- Boîte posée au sol. `turn` : angle autour de la verticale, en radians.
export type Box = { x: number, z: number, halfX: number, halfZ: number, turn: number }

export type Grid = {
	block: (box: Box, margin: number) -> (),
	isFree: (point: Point) -> boolean,
	-- Centre du carré libre le plus proche de `point`.
	getNearestFree: (point: Point) -> Point?,
	-- Vrai si l'on peut aller tout droit d'un point à l'autre.
	isClear: (from: Point, to: Point) -> boolean,
	-- Points à suivre, sans celui de départ. Vide si l'on y est, nil si l'on ne peut pas y aller.
	find: (from: Point, to: Point) -> { Point }?,
}

local DIAGONAL = math.sqrt(2)
local STEPS = {
	{ 1, 0, 1 },
	{ -1, 0, 1 },
	{ 0, 1, 1 },
	{ 0, -1, 1 },
	{ 1, 1, DIAGONAL },
	{ 1, -1, DIAGONAL },
	{ -1, 1, DIAGONAL },
	{ -1, -1, DIAGONAL },
}

local PathGrid = {}

-- File où l'on retire toujours le carré au plus petit coût.
local function createQueue()
	local cells: { number } = {}
	local costs: { number } = {}
	local queue = {}

	function queue.push(cell: number, cost: number)
		local index = #cells + 1
		while index > 1 do
			local parent = index // 2
			if costs[parent] <= cost then
				break
			end
			cells[index], costs[index] = cells[parent], costs[parent]
			index = parent
		end
		cells[index], costs[index] = cell, cost
	end

	function queue.pop(): number?
		local first = cells[1]
		local count = #cells
		if count == 0 then
			return nil
		end
		local cell, cost = cells[count], costs[count]
		cells[count], costs[count] = nil, nil
		count -= 1
		if count > 0 then
			local index = 1
			while index * 2 <= count do
				local child = index * 2
				if child < count and costs[child + 1] < costs[child] then
					child += 1
				end
				if costs[child] >= cost then
					break
				end
				cells[index], costs[index] = cells[child], costs[child]
				index = child
			end
			cells[index], costs[index] = cell, cost
		end
		return first
	end

	return queue
end

-- Carte carrée centrée en (0, 0), qui va de `-reach` à `reach`. `size` : côté d'un carré.
function PathGrid.new(reach: number, size: number): Grid
	local width = math.ceil(2 * reach / size)
	local taken: { [number]: boolean } = {}
	local grid = {} :: Grid

	local function getColumn(value: number): number
		return math.clamp(math.floor((value + reach) / size), 0, width - 1)
	end
	local function getCell(point: Point): number
		return getColumn(point.z) * width + getColumn(point.x)
	end
	local function getCenter(cell: number): Point
		return {
			x = (cell % width + 0.5) * size - reach,
			z = (cell // width + 0.5) * size - reach,
		}
	end

	-- `margin` : demi-largeur de celui qui marche.
	function grid.block(box, margin)
		local far = math.sqrt(box.halfX ^ 2 + box.halfZ ^ 2) + margin + size
		local cos, sin = math.cos(box.turn), math.sin(box.turn)
		for row = getColumn(box.z - far), getColumn(box.z + far) do
			for column = getColumn(box.x - far), getColumn(box.x + far) do
				local cell = row * width + column
				local center = getCenter(cell)
				local dx, dz = center.x - box.x, center.z - box.z
				-- Repère de la boîte : Roblox tourne dans le sens qui amène Z vers X.
				local along, across = dx * cos - dz * sin, dx * sin + dz * cos
				if
					math.abs(along) <= box.halfX + margin
					and math.abs(across) <= box.halfZ + margin
				then
					taken[cell] = true
				end
			end
		end
	end

	function grid.isFree(point)
		return not taken[getCell(point)]
	end

	function grid.getNearestFree(point)
		local column, row = getColumn(point.x), getColumn(point.z)
		for ring = 0, width do
			local best: Point? = nil
			local bestDistance = math.huge
			for z = math.max(row - ring, 0), math.min(row + ring, width - 1) do
				for x = math.max(column - ring, 0), math.min(column + ring, width - 1) do
					local isOnRing = math.abs(z - row) == ring or math.abs(x - column) == ring
					local cell = z * width + x
					if isOnRing and not taken[cell] then
						local center = getCenter(cell)
						local distance = (center.x - point.x) ^ 2 + (center.z - point.z) ^ 2
						if distance < bestDistance then
							best, bestDistance = center, distance
						end
					end
				end
			end
			if best then
				return best
			end
		end
		return nil
	end

	function grid.isClear(from, to)
		local dx, dz = to.x - from.x, to.z - from.z
		local count = math.ceil(math.sqrt(dx * dx + dz * dz) / (size / 3))
		for index = 0, count do
			local share = if count == 0 then 0 else index / count
			if not grid.isFree({ x = from.x + dx * share, z = from.z + dz * share }) then
				return false
			end
		end
		return true
	end

	local function getEstimate(cell: number, goal: number): number
		local dx = math.abs(cell % width - goal % width)
		local dz = math.abs(cell // width - goal // width)
		return math.max(dx, dz) + (DIAGONAL - 1) * math.min(dx, dz)
	end

	-- Carrés du départ à l'arrivée, ou nil.
	local function search(start: number, goal: number): { number }?
		local queue = createQueue()
		local costs: { [number]: number } = { [start] = 0 }
		local previous: { [number]: number } = {}
		local isDone: { [number]: boolean } = {}
		queue.push(start, 0)
		while true do
			local cell = queue.pop()
			if not cell then
				return nil
			elseif cell == goal then
				break
			elseif isDone[cell] then
				continue
			end
			isDone[cell] = true
			local column, row = cell % width, cell // width
			for _, step in STEPS do
				local x, z = column + step[1], row + step[2]
				local after = z * width + x
				if
					x >= 0
					and x < width
					and z >= 0
					and z < width
					and not taken[after]
					-- En diagonale, sans frôler un coin.
					and not taken[row * width + x]
					and not taken[z * width + column]
				then
					local cost = costs[cell] + step[3]
					if cost < (costs[after] or math.huge) then
						costs[after] = cost
						previous[after] = cell
						queue.push(after, cost + getEstimate(after, goal))
					end
				end
			end
		end
		local cells = { goal }
		while cells[#cells] ~= start do
			table.insert(cells, previous[cells[#cells]])
		end
		return cells
	end

	function grid.find(from, to)
		local start, goal = grid.getNearestFree(from), grid.getNearestFree(to)
		if not start or not goal then
			return nil
		end
		local cells = search(getCell(start), getCell(goal))
		if not cells then
			return nil
		end
		-- De l'arrivée vers le départ. On ne garde que les points où il faut tourner.
		local points: { Point } = {}
		local here = if grid.isFree(from) then from else start
		if here == start then
			table.insert(points, start)
		end
		local index = #cells
		while index > 1 do
			local nextIndex = index - 1
			for candidate = math.max(1, index - 40), index - 2 do
				if grid.isClear(here, getCenter(cells[candidate])) then
					nextIndex = candidate
					break
				end
			end
			here = getCenter(cells[nextIndex])
			table.insert(points, here)
			index = nextIndex
		end
		return points
	end

	return grid
end

return PathGrid
