local PathGrid = require("../src/server/Domain/PathGrid")

local MARGIN = 1

local function wall(x, z, halfX, halfZ, turn)
	return { x = x, z = z, halfX = halfX, halfZ = halfZ, turn = turn or 0 }
end

-- Aucun segment du chemin ne passe dans un carré pris.
local function checkPath(grid, from, path)
	local here = from
	for _, point in path do
		assert(
			grid.isClear(here, point),
			`le chemin traverse un obstacle vers {point.x}, {point.z}`
		)
		here = point
	end
	return here
end

local function near(a, b, distance)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) <= distance
end

return {
	["sans obstacle, on va tout droit"] = function()
		local grid = PathGrid.new(50, 2)
		local from, to = { x = -20, z = -7 }, { x = 31, z = 12 }
		local path = grid.find(from, to)
		assert(#path == 1, `{#path} points au lieu d'un seul`)
		assert(near(path[1], to, 2))
	end,

	["un mur se contourne"] = function()
		local grid = PathGrid.new(50, 2)
		grid.block(wall(0, 0, 1, 30), MARGIN)
		local from, to = { x = -10, z = 0 }, { x = 10, z = 0 }
		assert(not grid.isClear(from, to))
		local path = grid.find(from, to)
		assert(#path >= 2)
		assert(near(checkPath(grid, from, path), to, 2))
	end,

	["une ouverture dans un mur sert de porte"] = function()
		local grid = PathGrid.new(50, 2)
		grid.block(wall(-28, 0, 22, 1), MARGIN)
		grid.block(wall(28, 0, 22, 1), MARGIN)
		local from, to = { x = 20, z = -10 }, { x = 20, z = 10 }
		local path = grid.find(from, to)
		checkPath(grid, from, path)
		local length, here = 0, from
		for _, point in path do
			length += math.sqrt((point.x - here.x) ^ 2 + (point.z - here.z) ^ 2)
			here = point
		end
		assert(length < 50, `détour de {length} studs`)
	end,

	["un endroit fermé ne s'atteint pas"] = function()
		local grid = PathGrid.new(50, 2)
		for _, side in { { 10, 0, 1, 11 }, { -10, 0, 1, 11 }, { 0, 10, 11, 1 }, { 0, -10, 11, 1 } } do
			grid.block(wall(side[1], side[2], side[3], side[4]), MARGIN)
		end
		assert(grid.find({ x = 30, z = 30 }, { x = 0, z = 0 }) == nil)
	end,

	["une cible dans un obstacle mène au bord"] = function()
		local grid = PathGrid.new(50, 2)
		grid.block(wall(0, 0, 4, 4), MARGIN)
		local from = { x = -30, z = 3 }
		local path = grid.find(from, { x = 0.5, z = 0 })
		local last = checkPath(grid, from, path)
		assert(grid.isFree(last) and near(last, { x = 0, z = 0 }, 9))
	end,

	["on peut partir de l'intérieur d'un obstacle"] = function()
		local grid = PathGrid.new(50, 2)
		grid.block(wall(0, 0, 3, 3), MARGIN)
		local path = grid.find({ x = 1, z = 1 }, { x = 30, z = 0 })
		assert(path and #path >= 1 and near(path[#path], { x = 30, z = 0 }, 2))
	end,

	["une boîte tournée prend la bonne place"] = function()
		local grid = PathGrid.new(50, 1)
		-- Longue boîte le long de X, tournée d'un quart de tour : elle suit alors Z.
		grid.block(wall(0, 0, 12, 1, math.pi / 2), 0)
		assert(not grid.isFree({ x = 0, z = 10 }))
		assert(grid.isFree({ x = 10, z = 0 }))
		-- Dans Roblox, un angle positif amène l'axe X vers -Z.
		local diagonal = PathGrid.new(50, 1)
		diagonal.block(wall(0, 0, 12, 1, math.pi / 4), 0)
		assert(not diagonal.isFree({ x = 7, z = -7 }))
		assert(diagonal.isFree({ x = 7, z = 7 }))
	end,
}
