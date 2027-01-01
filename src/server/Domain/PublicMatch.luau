--!strict
-- Fabrique le message envoyé à tous les joueurs. Tout ce qui est écrit ici est public :
-- ne jamais y ajouter un rôle, ni un nombre qui permettrait d'en deviner un.

local MatchFlow = require("./MatchFlow")

export type Lobby = {
	readyCount: number,
	neededCount: number,
	-- Robots qui rejoindront la partie si elle commence maintenant.
	botCount: number,
}

local PublicMatch = {}

function PublicMatch.describe(state: MatchFlow.State, lobby: Lobby)
	return {
		phase = state.phase :: string,
		night = state.night,
		endsAt = state.endsAt,
		aborted = state.aborted,
		readyCount = lobby.readyCount,
		neededCount = lobby.neededCount,
		botCount = lobby.botCount,
	}
end

return PublicMatch
