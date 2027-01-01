--!strict
-- Tas de bois de la forêt : seuls certains ont du bois, et un tas vide laisse sa place à un autre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local WoodPiles = require(ServerScriptService.Server.Domain.WoodPiles)

type Person = PeopleService.Person

local WoodService = {}

type Pile = { model: Model, lantern: BasePart, logs: { BasePart }, left: number }

local props = workspace:WaitForChild("Map"):WaitForChild("Props")
local piles: { Pile } = {}
local places: { WoodPiles.Point } = {}
local random = Random.new()
local canTake: (person: Person, pile: BasePart) -> boolean

local function roll(): number
	return random:NextNumber()
end

-- On voit autant de bûches qu'il en reste. Un tas vide quitte la carte.
local function setLeft(pile: Pile, left: number)
	pile.left = left
	for index, log in pile.logs do
		log.Parent = if index <= left then pile.model else nil
	end
	pile.model.Parent = if left > 0 then props else nil
end

local function getPeople(): { WoodPiles.Point }
	local people = {}
	for _, player in Players:GetPlayers() do
		local position = PositionService.getPosition(player)
		if position then
			table.insert(people, { x = position.X, z = position.Z })
		end
	end
	return people
end

local function takeLog(pile: Pile)
	setLeft(pile, pile.left - 1)
	if pile.left > 0 then
		return
	end
	local nextIndex = WoodPiles.pickNext(places, function(index)
		return piles[index].left > 0 or piles[index] == pile
	end, getPeople(), Config.wood.appearBeyond, roll)
	if nextIndex then
		setLeft(piles[nextIndex], Config.wood.logsPerPile)
	end
end

-- Nouvelle partie : du bois à d'autres endroits.
function WoodService.reset()
	for _, pile in piles do
		setLeft(pile, 0)
	end
	for _, index in WoodPiles.pickStart(#piles, Config.wood.piles, roll) do
		setLeft(piles[index], Config.wood.logsPerPile)
	end
end

-- Places des tas qui ont du bois, par numéro.
function WoodService.listPiles(): { [number]: WoodPiles.Point }
	local left: { [number]: WoodPiles.Point } = {}
	for index, pile in piles do
		if pile.left > 0 then
			left[index] = places[index]
		end
	end
	return left
end

-- Deux personnes peuvent demander la dernière bûche en même temps.
function WoodService.take(person: Person, index: number)
	local pile = piles[index]
	if pile.left > 0 and canTake(person, pile.lantern) then
		takeLog(pile)
	end
end

-- `mayTake` décide si cette personne peut prendre une bûche ici. Si elle renvoie vrai, le tas en perd
-- une.
function WoodService.start(mayTake: (person: Person, pile: BasePart) -> boolean)
	canTake = mayTake
	for index = 1, Config.wood.places do
		local model = props:WaitForChild(`Wood{index}`) :: Model
		local lantern = model:WaitForChild("Lantern") :: BasePart
		local logs: { BasePart } = {}
		for number = 1, Config.wood.logsPerPile do
			table.insert(logs, model:WaitForChild(`Log{number}`) :: BasePart)
		end
		local pile: Pile = { model = model, lantern = lantern, logs = logs, left = 0 }
		table.insert(piles, pile)
		table.insert(places, { x = lantern.Position.X, z = lantern.Position.Z })

		local prompt = lantern:WaitForChild("TakeWood") :: ProximityPrompt
		prompt.Triggered:Connect(function(player)
			WoodService.take(player, index)
		end)
	end
	WoodService.reset()
end

return WoodService
