--!strict
-- Joueurs et robots, réunis. Un robot n'a que ce que les règles demandent : un numéro, un nom et un
-- personnage. Tout ce qui s'envoie ou s'enregistre reste réservé aux vrais joueurs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bots = require(ReplicatedStorage.Shared.Bots)

export type Bot = { UserId: number, DisplayName: string, Character: Model? }
export type Person = Player | Bot

local PeopleService = {}

local bots: { Bot } = {}

-- Les vrais joueurs d'abord.
function PeopleService.list(): { Person }
	local people: { Person } = {}
	for _, player in Players:GetPlayers() do
		table.insert(people, player)
	end
	for _, bot in bots do
		table.insert(people, bot)
	end
	return people
end

function PeopleService.listBots(): { Bot }
	return table.clone(bots)
end

function PeopleService.get(userId: number): Person?
	for _, bot in bots do
		if bot.UserId == userId then
			return bot
		end
	end
	return Players:GetPlayerByUserId(userId)
end

function PeopleService.findByCharacter(character: Model): Person?
	for _, bot in bots do
		if bot.Character == character then
			return bot
		end
	end
	return Players:GetPlayerFromCharacter(character)
end

-- Le vrai joueur, ou nil pour un robot.
function PeopleService.asPlayer(person: Person): Player?
	return if typeof(person) == "Instance" then person :: Player else nil
end

-- Leurs personnages arrivent ensuite : voir BotService.
function PeopleService.addBots(count: number)
	for index = 1, math.min(count, Bots.maxCount) do
		table.insert(
			bots,
			{ UserId = Bots.getId(index), DisplayName = Bots.getName(index), Character = nil }
		)
	end
end

function PeopleService.removeBots()
	for _, bot in bots do
		if bot.Character then
			bot.Character:Destroy()
			bot.Character = nil
		end
	end
	table.clear(bots)
end

return PeopleService
