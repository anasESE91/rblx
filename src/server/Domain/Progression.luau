--!strict
-- Expérience, niveau et apparences débloquées. Seule l'expérience est enregistrée : tout le reste
-- s'en déduit, donc rien ne peut se contredire.

local Outcome = require("./Outcome")
local Roster = require("./Roster")

export type Profile = {
	version: number,
	xp: number,
	gamesPlayed: number,
	winsHuman: number,
	winsClone: number,
	-- Identifiants des dernières parties comptées.
	recentMatches: { string },
	-- Lampe, pose, glace et tenue choisies. Absentes tant que le joueur n'a rien choisi.
	equipped: string?,
	pose: string?,
	ice: string?,
	outfit: string?,
}

export type Gain = {
	matchId: string,
	xp: number,
	winsHuman: number,
	winsClone: number,
}

export type Settings = {
	matchXp: number,
	winXp: number,
	perkFactor: number,
	levelXp: { number },
	recentMatches: number,
}

export type Unlock = { id: string, level: number, color: string }

local Progression = {}

function Progression.newProfile(): Profile
	return {
		version = 1,
		xp = 0,
		gamesPlayed = 0,
		winsHuman = 0,
		winsClone = 0,
		recentMatches = {},
	}
end

local function readCount(value: unknown): number
	return if type(value) == "number" and value >= 0 then math.floor(value) else 0
end

-- Contenu enregistré, ou nil pour un nouveau joueur. Un champ abîmé repart de zéro, et un champ
-- inconnu, écrit par une version plus récente du jeu, est gardé tel quel.
function Progression.read(saved: any): Profile
	if type(saved) ~= "table" then
		return Progression.newProfile()
	end
	local profile = table.clone(saved)
	profile.version = math.max(1, readCount(saved.version))
	profile.xp = readCount(saved.xp)
	profile.gamesPlayed = readCount(saved.gamesPlayed)
	profile.winsHuman = readCount(saved.winsHuman)
	profile.winsClone = readCount(saved.winsClone)
	local recentMatches: { string } = {}
	if type(saved.recentMatches) == "table" then
		for _, matchId in saved.recentMatches do
			if type(matchId) == "string" then
				table.insert(recentMatches, matchId)
			end
		end
	end
	profile.recentMatches = recentMatches
	profile.equipped = if type(saved.equipped) == "string" then saved.equipped else nil
	profile.pose = if type(saved.pose) == "string" then saved.pose else nil
	profile.ice = if type(saved.ice) == "string" then saved.ice else nil
	profile.outfit = if type(saved.outfit) == "string" then saved.outfit else nil
	return profile
end

-- Gain d'une partie, ou nil si le joueur est parti avant la fin. Un rôdeur n'a pas de camp : il
-- reçoit l'expérience de la partie, sans celle de la victoire. `hasPerk` : « Double points ».
function Progression.getGain(
	matchId: string,
	participant: Roster.Participant,
	winner: Outcome.Winner,
	hasPerk: boolean,
	settings: Settings
): Gain?
	if not participant.isPresent then
		return nil
	end
	local winsHuman = if participant.role == "human" and winner == "humans" then 1 else 0
	local winsClone = if participant.role == "clone" and winner == "clones" then 1 else 0
	local xp = settings.matchXp + (winsHuman + winsClone) * settings.winXp
	return {
		matchId = matchId,
		xp = if hasPerk then xp * settings.perkFactor else xp,
		winsHuman = winsHuman,
		winsClone = winsClone,
	}
end

-- Renvoie un nouveau profil, ou le même si cette partie est déjà comptée.
function Progression.add(profile: Profile, gain: Gain, settings: Settings): Profile
	if table.find(profile.recentMatches, gain.matchId) then
		return profile
	end
	local recentMatches = table.clone(profile.recentMatches)
	table.insert(recentMatches, gain.matchId)
	while #recentMatches > settings.recentMatches do
		table.remove(recentMatches, 1)
	end

	local after = table.clone(profile)
	after.xp += gain.xp
	after.gamesPlayed += 1
	after.winsHuman += gain.winsHuman
	after.winsClone += gain.winsClone
	after.recentMatches = recentMatches
	return after
end

-- `levelXp[n]` est l'expérience totale qui donne le niveau n.
function Progression.getLevel(xp: number, levelXp: { number }): number
	local level = 1
	for index, needed in levelXp do
		if xp >= needed then
			level = index
		end
	end
	return level
end

-- Expérience totale du niveau suivant, ou nil au dernier niveau.
function Progression.getNextLevelXp(xp: number, levelXp: { number }): number?
	return levelXp[Progression.getLevel(xp, levelXp) + 1]
end

function Progression.isUnlocked(
	id: string,
	xp: number,
	unlocks: { Unlock },
	levelXp: { number }
): boolean
	for _, unlock in unlocks do
		if unlock.id == id then
			return Progression.getLevel(xp, levelXp) >= unlock.level
		end
	end
	return false
end

-- Apparence portée : le choix enregistré s'il est permis, sinon la première.
function Progression.getEquipped(
	profile: Profile?,
	unlocks: { Unlock },
	levelXp: { number }
): string
	local equipped = if profile then profile.equipped else nil
	if profile and equipped and Progression.isUnlocked(equipped, profile.xp, unlocks, levelXp) then
		return equipped
	end
	return unlocks[1].id
end

return Progression
