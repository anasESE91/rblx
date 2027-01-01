--!strict
-- Classement des joueurs qui ont gagné le plus de parties. On compte les victoires et pas les
-- points : un bonus payant ne fait donc monter personne.

local Progression = require("./Progression")

export type Entry = { userId: number, wins: number }
export type Row = { name: string, wins: number }

local Leaderboard = {}

function Leaderboard.countWins(profile: Progression.Profile): number
	return profile.winsHuman + profile.winsClone
end

-- Contenu enregistré, du meilleur au moins bon. Une ligne abîmée est ignorée.
function Leaderboard.read(saved: any): { Entry }
	local entries: { Entry } = {}
	if type(saved) ~= "table" then
		return entries
	end
	for _, line in saved do
		local userId = if type(line) == "table" then tonumber(line.key) else nil
		local wins = if type(line) == "table" then line.value else nil
		if userId and type(wins) == "number" and wins >= 1 then
			table.insert(entries, { userId = userId, wins = math.floor(wins) })
		end
	end
	return entries
end

-- Lignes à afficher. Un joueur dont on n'a pas encore le nom attend la prochaine lecture.
function Leaderboard.describe(entries: { Entry }, names: { [number]: string }): { Row }
	local rows: { Row } = {}
	for _, entry in entries do
		local name = names[entry.userId]
		if name then
			table.insert(rows, { name = name, wins = entry.wins })
		end
	end
	return rows
end

return Leaderboard
