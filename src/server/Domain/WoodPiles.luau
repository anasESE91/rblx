--!strict
-- Choisit où se trouve le bois parmi les places de la carte.

export type Point = { x: number, z: number }

local WoodPiles = {}

-- `count` places différentes parmi `placeCount`, au hasard. `roll` renvoie un nombre de 0 à 1.
function WoodPiles.pickStart(placeCount: number, count: number, roll: () -> number): { number }
	local left: { number } = {}
	for index = 1, placeCount do
		table.insert(left, index)
	end
	local picked: { number } = {}
	while #picked < count and #left > 0 do
		local position = math.min(#left, math.floor(roll() * #left) + 1)
		table.insert(picked, table.remove(left, position) :: number)
	end
	return picked
end

local function getNearestDistance(place: Point, people: { Point }): number
	local nearest = math.huge
	for _, person in people do
		nearest = math.min(nearest, math.sqrt((place.x - person.x) ^ 2 + (place.z - person.z) ^ 2))
	end
	return nearest
end

-- Prochaine place quand un tas est vide : une place libre que personne ne peut voir.
-- S'il y a du monde partout, c'est la plus éloignée des joueurs. nil si tout est pris.
function WoodPiles.pickNext(
	places: { Point },
	isUsed: (index: number) -> boolean,
	people: { Point },
	minDistance: number,
	roll: () -> number
): number?
	local hidden: { number } = {}
	local farthest: number? = nil
	local farthestDistance = -1
	for index, place in places do
		if isUsed(index) then
			continue
		end
		local distance = getNearestDistance(place, people)
		if distance > minDistance then
			table.insert(hidden, index)
		end
		if distance > farthestDistance then
			farthest = index
			farthestDistance = distance
		end
	end
	if #hidden > 0 then
		return hidden[math.min(#hidden, math.floor(roll() * #hidden) + 1)]
	end
	return farthest
end

return WoodPiles
