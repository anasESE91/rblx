--!strict
-- Silhouette qu'un joueur seul croit voir au bord du brouillard : quand elle vient, où elle se
-- tient et comment elle s'efface.

export type Settings = {
	waitShortest: number,
	waitLongest: number,
	stayShortest: number,
	stayLongest: number,
	fadeInSeconds: number,
	fadeOutSeconds: number,
	approachStuds: number,
	sideFrom: number,
	sideTo: number,
}

export type State = {
	-- De 0, invisible, à 1.
	level: number,
	seconds: number,
	staySeconds: number,
	isLeaving: boolean,
}

local Silhouette = {}

local function mix(from: number, to: number, share: number): number
	return from + (to - from) * share
end

-- Un humain et un clone en voient autant. Un rôdeur n'en voit pas : c'est lui qu'on craint.
function Silhouette.canAppear(isAlone: boolean, role: string): boolean
	return isAlone and role ~= "prowler"
end

-- Temps à passer seul avant la suivante. Les tirages vont de 0 à 1.
function Silhouette.pickWait(roll: number, settings: Settings): number
	return mix(settings.waitShortest, settings.waitLongest, roll)
end

-- Angle en radians depuis le centre de la vue, positif à droite. Il reste dans l'écran, même sur un
-- téléphone tenu debout. `fieldOfView` est en degrés, de haut en bas, et `aspect` vaut
-- largeur / hauteur.
function Silhouette.pickTurn(
	sideRoll: number,
	roll: number,
	fieldOfView: number,
	aspect: number,
	settings: Settings
): number
	local edge = math.atan(math.tan(math.rad(fieldOfView) / 2) * aspect)
	local turn = edge * mix(settings.sideFrom, settings.sideTo, roll)
	return if sideRoll < 0.5 then -turn else turn
end

function Silhouette.begin(roll: number, settings: Settings): State
	return {
		level = 0,
		seconds = 0,
		staySeconds = mix(settings.stayShortest, settings.stayLongest, roll),
		isLeaving = false,
	}
end

-- Une silhouette qui commence à partir ne revient pas.
function Silhouette.advance(
	state: State,
	mayStay: boolean,
	elapsed: number,
	settings: Settings
): State
	local seconds = state.seconds + elapsed
	local isLeaving = state.isLeaving or not mayStay or seconds >= state.staySeconds
	local step = if isLeaving
		then -elapsed / settings.fadeOutSeconds
		else elapsed / settings.fadeInSeconds
	return {
		level = math.clamp(state.level + step, 0, 1),
		seconds = seconds,
		staySeconds = state.staySeconds,
		isLeaving = isLeaving,
	}
end

function Silhouette.isGone(state: State): boolean
	return state.isLeaving and state.level == 0
end

-- `approach` : studs faits vers elle depuis son apparition.
function Silhouette.getOpacity(state: State, approach: number, settings: Settings): number
	return state.level * math.clamp(1 - approach / settings.approachStuds, 0, 1)
end

return Silhouette
