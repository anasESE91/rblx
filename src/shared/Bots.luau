--!strict
-- Robots qui complètent une partie à moins de 4 joueurs. Tout le monde sait qui est un robot : son
-- nom le dit. Son rôle, lui, reste secret comme celui d'un joueur.

local NAMES = { "Léo", "Mia", "Tom", "Zoé", "Max", "Lou", "Noa" }
-- Plus bas que les numéros des joueurs simulés par Studio, qui sont aussi négatifs.
local FIRST_ID = -1001

local Bots = {
	-- Dossier du Workspace où sont leurs personnages. Chacun y porte le numéro de son robot.
	folderName = "Bots",
	maxCount = #NAMES,
}

function Bots.getId(index: number): number
	return FIRST_ID - index + 1
end

function Bots.isBotId(userId: number): boolean
	return userId <= FIRST_ID
end

function Bots.getName(index: number): string
	return `Bot {NAMES[index]}`
end

return Bots
