--!strict
-- Qui gagne à l'aube, et l'histoire de la partie racontée à la fin.

local Roster = require("./Roster")

export type Winner = "humans" | "clones"

export type Story = {
	name: string,
	replacedNight: number?,
	exiledDay: number?,
	isProwler: boolean,
	hasLeft: boolean,
}

local Outcome = {}

-- À égalité, les clones gagnent. Les rôdeurs ne comptent pas.
function Outcome.getWinner(isFireBurning: boolean, humanCount: number, cloneCount: number): Winner
	return if isFireBurning and humanCount > cloneCount then "humans" else "clones"
end

-- Les remplacés d'abord, dans l'ordre des nuits, puis les autres.
function Outcome.tell(participants: { Roster.Participant }): { Story }
	local stories: { Story } = {}
	for _, participant in participants do
		table.insert(stories, {
			name = participant.name,
			replacedNight = participant.replacedNight,
			exiledDay = participant.exiledDay,
			isProwler = participant.role == "prowler",
			hasLeft = not participant.isPresent,
		})
	end
	table.sort(stories, function(a: Story, b: Story)
		local nightA, nightB = a.replacedNight or math.huge, b.replacedNight or math.huge
		if nightA ~= nightB then
			return nightA < nightB
		end
		return a.name < b.name
	end)
	return stories
end

return Outcome
