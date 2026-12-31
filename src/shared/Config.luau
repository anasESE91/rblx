--!strict
-- Réglages du jeu. Ce fichier est visible par les joueurs : ne rien y mettre de secret.

local Config = {
	players = {
		min = 4,
		max = 8,
		-- En dessous de ce nombre, la partie en cours s'arrête.
		abortBelow = 2,
	},
	-- Durées en secondes.
	match = {
		nights = 3,
		introSeconds = 15,
		nightSeconds = 140,
		daySeconds = 60,
		resultSeconds = 25,
	},
}

return Config
