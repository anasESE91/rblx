--!strict
-- Enchaînement des phases d'une partie :
-- salon, intro, nuit 1, jour, nuit 2, jour, nuit 3, aube, résultat, puis retour au salon.

export type Phase = "lobby" | "intro" | "night" | "day" | "dawn" | "result"

export type State = {
	phase: Phase,
	-- Numéro de la nuit en cours ou de la dernière nuit passée. 0 avant la première.
	night: number,
	-- Heure de fin de la phase. Le salon n'en a pas.
	endsAt: number?,
	-- Vrai au salon quand la partie s'est arrêtée faute de joueurs.
	aborted: boolean,
}

export type Situation = {
	playerCount: number,
	humanCount: number,
}

export type Settings = {
	nights: number,
	introSeconds: number,
	nightSeconds: number,
	daySeconds: number,
	dawnSeconds: number,
	resultSeconds: number,
	abortBelow: number,
}

local MatchFlow = {}

local function lobby(aborted: boolean): State
	return { phase = "lobby", night = 0, endsAt = nil, aborted = aborted }
end

local function enter(phase: Phase, night: number, endsAt: number): State
	return { phase = phase, night = night, endsAt = endsAt, aborted = false }
end

function MatchFlow.newLobby(): State
	return lobby(false)
end

function MatchFlow.start(now: number, settings: Settings): State
	return enter("intro", 0, now + settings.introSeconds)
end

local function nextPhase(state: State, now: number, settings: Settings): State
	if state.phase == "intro" or state.phase == "day" then
		return enter("night", state.night + 1, now + settings.nightSeconds)
	elseif state.phase == "night" and state.night < settings.nights then
		return enter("day", state.night, now + settings.daySeconds)
	elseif state.phase == "night" then
		return enter("dawn", state.night, now + settings.dawnSeconds)
	elseif state.phase == "dawn" then
		return enter("result", state.night, now + settings.resultSeconds)
	end
	return lobby(false)
end

-- À appeler souvent. Renvoie le même état tant que rien ne change.
function MatchFlow.step(state: State, now: number, situation: Situation, settings: Settings): State
	local endsAt = state.endsAt
	if state.phase == "lobby" or not endsAt then
		return state
	end
	-- L'écran de résultat reste affiché même si des joueurs partent.
	if state.phase ~= "result" and situation.playerCount < settings.abortBelow then
		return lobby(true)
	end
	local isPlaying = state.phase == "night" or state.phase == "day"
	if isPlaying and situation.humanCount == 0 then
		return enter("dawn", state.night, now + settings.dawnSeconds)
	end
	if now >= endsAt then
		return nextPhase(state, now, settings)
	end
	return state
end

return MatchFlow
