--!strict
-- Ce qu'il faut pour lancer une partie. Les robots ne complètent une partie que pendant les tests.

export type Settings = { min: number, max: number }

export type Needs = {
	-- Joueurs qui doivent être prêts.
	neededCount: number,
	-- Joueurs à attendre avant de pouvoir commencer.
	missingCount: number,
	-- Robots qui rejoindront la partie si elle commence maintenant.
	botCount: number,
}

local Lobby = {}

function Lobby.getNeeds(playerCount: number, allowsBots: boolean, settings: Settings): Needs
	local absentCount = math.max(0, settings.min - playerCount)
	if allowsBots then
		return {
			neededCount = math.clamp(playerCount, 1, settings.min),
			missingCount = 0,
			botCount = absentCount,
		}
	end
	return { neededCount = settings.min, missingCount = absentCount, botCount = 0 }
end

return Lobby
