--!strict
-- Fabrique le message envoyé à tous les joueurs. Tout ce qui est écrit ici est public :
-- ne jamais y ajouter un rôle, ni un nombre qui permettrait d'en deviner un.

local Lobby = require("./Lobby")
local MatchFlow = require("./MatchFlow")

local PublicMatch = {}

function PublicMatch.describe(state: MatchFlow.State, readyCount: number, needs: Lobby.Needs)
	return {
		phase = state.phase :: string,
		night = state.night,
		endsAt = state.endsAt,
		aborted = state.aborted,
		readyCount = readyCount,
		neededCount = needs.neededCount,
		missingCount = needs.missingCount,
		botCount = needs.botCount,
	}
end

return PublicMatch
