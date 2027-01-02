--!strict
-- Liste fermée des messages entre joueurs et serveur : aucun autre message ne doit exister.
-- Ce fichier est visible par les joueurs : ne rien y mettre de secret.

export type RequestName =
	"SetReady"
	| "RequestFreeze"
	| "CastVote"
	| "EquipCosmetic"
	| "StudioFreezeMe"
	| "StudioChangeWeather"
	| "StudioNextPhase"
	| "StudioGiveShop"
	| "StudioSurprise"
	| "StudioExileMe"

export type PublicEventName = "MatchState" | "VoteState" | "MatchResult" | "Ranking"
export type PrivateEventName = "PrivateRole" | "ProfileChanged" | "NearbyClones"

-- Contenu de MatchState, le même pour tous les joueurs : jamais d'information sur un rôle.
export type MatchState = {
	phase: string,
	night: number,
	endsAt: number?,
	aborted: boolean,
	readyCount: number,
	neededCount: number,
	missingCount: number,
	botCount: number,
}

-- Contenu de VoteState, public aussi. On sait qui a voté, mais pas pour qui.
export type Candidate = { userId: number, name: string, hasVoted: boolean }
export type VoteState = {
	isOpen: boolean,
	candidates: { Candidate },
	-- Vrai une seule fois, à l'annonce du résultat. Sans nom, personne n'est exilé.
	isFinished: boolean,
	exiledName: string?,
}

-- Contenu de MatchResult, envoyé à tous une fois la partie finie.
export type Story = {
	name: string,
	replacedNight: number?,
	exiledDay: number?,
	isProwler: boolean,
	hasLeft: boolean,
}
export type MatchResult = {
	winner: string,
	isFireBurning: boolean,
	humanCount: number,
	cloneCount: number,
	stories: { Story },
}

-- Contenu de Ranking : les meilleurs joueurs, dans l'ordre. Envoyé au salon seulement.
export type RankingRow = { name: string, wins: number }

-- Contenu de ProfileChanged, envoyé seulement au joueur concerné.
export type ProfileView = {
	level: number,
	xp: number,
	-- Absent au dernier niveau.
	nextLevelXp: number?,
	-- Présent seulement à la fin d'une partie.
	gainedXp: number?,
	-- Vrai tant que le joueur n'a fini aucune partie.
	isNew: boolean,
	-- Parties gagnées, comme humain ou comme clone.
	wins: number,
	-- Lampe portée.
	equipped: string,
	-- Pose choisie pour son corps gelé. Absente si elle est tirée au sort.
	pose: string?,
	-- Glace choisie. Absente si c'est la glace normale.
	ice: string?,
	-- Tenue choisie. Absente si c'est celle de bûcheron.
	outfit: string?,
	-- Noms des passes achetés.
	passes: { string },
}

-- Contenu de PrivateRole, envoyé seulement au joueur concerné : son rôle, puis pour un clone
-- l'heure du serveur à partir de laquelle il peut attaquer.
export type Role = "human" | "clone" | "prowler"

-- Contenu de NearbyClones, envoyé seulement à un rôdeur : numéros des clones proches de lui. C'est le
-- seul message qui donne le rôle d'un autre joueur pendant la partie.

-- Contenu attendu de chaque demande, dans l'ordre. Types possibles : voir Domain/RequestShape.
local requests: { [string]: { string } } = {
	SetReady = { "boolean" },
	-- Joueur visé.
	RequestFreeze = { "userId" },
	-- Joueur visé, ou rien pour s'abstenir.
	CastVote = { "userId?" },
	-- Identifiant d'une lampe, d'une pose ou d'une glace.
	EquipCosmetic = { "shortText" },
}

-- Créées seulement dans Studio.
local studioRequests: { [string]: { string } } = {
	StudioFreezeMe = {},
	StudioChangeWeather = {},
	StudioNextPhase = {},
	StudioGiveShop = {},
	StudioSurprise = {},
	StudioExileMe = {},
}

return {
	folderName = "Messages",

	-- Du joueur vers le serveur : ce sont des demandes, toujours vérifiées.
	requests = requests,
	studioRequests = studioRequests,

	-- Du serveur vers les joueurs. Un message privé ne peut pas être envoyé à tout le monde.
	publicEvents = { "MatchState", "VoteState", "MatchResult", "Ranking" },
	privateEvents = { "PrivateRole", "ProfileChanged", "NearbyClones" },
}
