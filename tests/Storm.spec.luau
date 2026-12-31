local Config = require("../src/shared/Config")
local Storm = require("../src/server/Domain/Storm")

local STORM = Config.storm
local ISOLATION = Config.isolation

-- Fabrique une situation à partir d'une liste { x, exposé, secondes seul }.
local function situation(rows, changes)
	local people, candidates = {}, {}
	for index, row in rows do
		local person =
			{ userId = index, x = row[1], z = 0, isExposed = row[2] == true, isWitness = true }
		table.insert(people, person)
		table.insert(candidates, { person = person, aloneSeconds = row[3] or 0 })
	end
	local result = {
		candidates = candidates,
		people = people,
		cloneCount = 0,
		playerCount = #rows,
		night = 1,
		secondsLeft = 100,
		elapsed = 1,
	}
	for key, value in changes or {} do
		result[key] = value
	end
	return result
end

local function pick(given, roll)
	return Storm.pick(given, roll, STORM, ISOLATION)
end

local LONG = ISOLATION.seconds + 1
local GLUED = { { 0, true }, { 4, true }, { 8, true }, { 30, true } }

return {
	["un joueur isolé peut être pris"] = function()
		local given = situation({ { 0, false }, { 200, true, LONG }, { 5, false }, { 9, false } })
		assert(pick(given, 0) == 2)
		assert(pick(given, STORM.strikesPerSecond) == nil, "le hasard peut l'épargner")
	end,

	["un groupe collé est tranquille jusqu'à la fin de la nuit 1"] = function()
		assert(pick(situation(GLUED), 0) == nil)
	end,

	["un groupe collé a quand même un premier clone"] = function()
		for roll = 0, 1, 0.25 do
			local given = situation(GLUED, { secondsLeft = STORM.forceBeforeEnd })
			assert(pick(given, roll) == 4, "le plus à l'écart est pris")
		end
	end,

	["même si personne ne sort, il y a un premier clone"] = function()
		local inside = { { 0, false }, { 1, false }, { 2, false }, { 3, false } }
		local given = situation(inside, { secondsLeft = STORM.forceBeforeEnd })
		assert(pick(given, 0) == 1)
		assert(pick(given, 0.6) == 3)
		assert(pick(given, 1) == 4)
	end,

	["si le premier clone part, un autre est choisi avant le jour"] = function()
		local given = situation(GLUED, { cloneCount = 1, secondsLeft = 5 })
		assert(pick(given, 0) == nil)
		given.cloneCount = 0
		assert(pick(given, 0) == 4)
	end,

	["un joueur parti ne peut pas être pris"] = function()
		assert(pick(situation({}, { secondsLeft = 5 }), 0) == nil)
	end,

	["la tempête s'arrête quand il y a assez de clones"] = function()
		local rows = { { 0, true, LONG }, { 200, true, LONG } }
		assert(pick(situation(rows, { playerCount = 4, cloneCount = 1 }), 0) == nil)
		assert(pick(situation(rows, { playerCount = 8, cloneCount = 1 }), 0) == 1)
		assert(pick(situation(rows, { playerCount = 8, cloneCount = 2 }), 0) == nil)
	end,

	["après la nuit 1, personne n'est pris de force"] = function()
		assert(pick(situation(GLUED, { night = 2, secondsLeft = 1 }), 0) == nil)
	end,

	["le même tirage donne toujours la même victime"] = function()
		local rows = { { 0, true, LONG }, { 200, true, LONG }, { 400, true, LONG } }
		for _, roll in { 0, 0.03, 0.06, 0.09 } do
			assert(pick(situation(rows), roll) == pick(situation(rows), roll))
		end
		assert(pick(situation(rows), 0) == 1)
		assert(pick(situation(rows), STORM.strikesPerSecond * 0.99) == 3)
	end,
}
