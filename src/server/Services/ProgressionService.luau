--!strict
-- Progression : charge l'expérience à l'arrivée et enregistre les gains en fin de partie.
-- Si Roblox ne répond pas, on joue quand même et les gains attendent le prochain essai.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Leaderboard = require(ServerScriptService.Server.Domain.Leaderboard)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local OutfitPerks = require(ReplicatedStorage.Shared.OutfitPerks)
local Outcome = require(ServerScriptService.Server.Domain.Outcome)
local ProfileStore = require(ServerScriptService.Server.Services.ProfileStore)
local Progression = require(ServerScriptService.Server.Domain.Progression)
local Shop = require(ServerScriptService.Server.Domain.Shop)
local ShopService = require(ServerScriptService.Server.Services.ShopService)

-- Apparences choisies, pas encore enregistrées, par champ du profil.
type Choices = { [string]: string }

type Session = {
	-- nil tant que Roblox n'a pas répondu.
	profile: Progression.Profile?,
	-- Gains pas encore enregistrés.
	pending: { Progression.Gain },
	choices: Choices,
	isBusy: boolean,
}

local ProgressionService = {}

local store = ProfileStore.create()
local settings = Config.progression
local sessions: { [number]: Session } = {}
local listeners: { (player: Player) -> () } = {}
local savedListeners: { (userId: number, profile: Progression.Profile) -> () } = {}

local function apply(
	profile: Progression.Profile,
	gains: { Progression.Gain },
	choices: Choices
): Progression.Profile
	for _, gain in gains do
		profile = Progression.add(profile, gain, settings)
	end
	profile = table.clone(profile)
	for kind, id in choices do
		(profile :: any)[kind] = id
	end
	return profile
end

-- Profil à jour, changements en attente compris. nil tant que Roblox n'a pas répondu.
local function getCurrent(userId: number): Progression.Profile?
	local session = sessions[userId]
	if session and session.profile then
		return apply(session.profile, session.pending, session.choices)
	end
	return nil
end

local function needsSaving(session: Session): boolean
	return #session.pending > 0 or next(session.choices) ~= nil
end

-- Objet de la boutique choisi pour cette sorte, ou nil pour le choix gratuit.
function ProgressionService.getChoice(
	player: Player,
	kind: "equipped" | "pose" | "ice" | "outfit"
): string?
	local profile = getCurrent(player.UserId)
	local owned = ShopService.getOwned(player)
	local choice = if profile then (profile :: any)[kind] else nil
	return Shop.getChoice(choice, Config.shop.passes, owned)
end

-- Lampe portée : achetée, ou débloquée par le niveau.
function ProgressionService.getEquipped(player: Player): string
	return ProgressionService.getChoice(player, "equipped")
		or Progression.getEquipped(getCurrent(player.UserId), Config.cosmetics, settings.levelXp)
end

-- `listener` est appelé quand le profil d'un joueur arrive ou change.
function ProgressionService.onProfile(listener: (player: Player) -> ())
	table.insert(listeners, listener)
end

-- `listener` est appelé quand Roblox a donné ou enregistré un profil.
function ProgressionService.onSaved(listener: (userId: number, profile: Progression.Profile) -> ())
	table.insert(savedListeners, listener)
end

local function show(userId: number, gainedXp: number?)
	local player = Players:GetPlayerByUserId(userId)
	local profile = getCurrent(userId)
	if player and profile then
		local passes: { string } = {}
		for name in ShopService.getOwned(player) do
			table.insert(passes, name)
		end
		NetService.sendTo(player, "ProfileChanged", {
			xp = profile.xp,
			level = Progression.getLevel(profile.xp, settings.levelXp),
			nextLevelXp = Progression.getNextLevelXp(profile.xp, settings.levelXp),
			gainedXp = gainedXp,
			isNew = profile.gamesPlayed == 0,
			wins = Leaderboard.countWins(profile),
			equipped = ProgressionService.getEquipped(player),
			pose = ProgressionService.getChoice(player, "pose"),
			ice = ProgressionService.getChoice(player, "ice"),
			outfit = ProgressionService.getChoice(player, "outfit"),
			passes = passes,
		})
		for _, listener in listeners do
			listener(player)
		end
	end
end

-- Un seul échange avec Roblox : enregistre ce qui est en attente, ou charge le profil.
local function exchange(
	userId: number,
	gains: { Progression.Gain },
	choices: Choices
): Progression.Profile
	local key = `u_{userId}`
	if #gains == 0 and next(choices) == nil then
		return Progression.read(store.get(key))
	end
	return Progression.read(store.update(key, userId, function(saved)
		return apply(Progression.read(saved), gains, choices)
	end))
end

local function synchronize(userId: number)
	local session = sessions[userId]
	if not session or session.isBusy or (session.profile and not needsSaving(session)) then
		return
	end
	session.isBusy = true
	local gains, choices = table.clone(session.pending), table.clone(session.choices)
	local ok, result = pcall(exchange, userId, gains, choices)
	session.isBusy = false
	if not ok then
		warn(`[Progression] Roblox ne répond pas, nouvel essai plus tard : {result}`)
		return
	end

	local isFirst = session.profile == nil
	session.profile = result
	-- Un gain ou un choix arrivé pendant l'échange reste en attente.
	for _ = 1, #gains do
		table.remove(session.pending, 1)
	end
	for kind, id in choices do
		if session.choices[kind] == id then
			session.choices[kind] = nil
		end
	end
	if isFirst then
		show(userId)
	end
	for _, listener in savedListeners do
		listener(userId, result)
	end
end

-- Récompense les joueurs restés jusqu'à la fin.
function ProgressionService.reward(winner: Outcome.Winner)
	local matchId = HttpService:GenerateGUID(false)
	for _, participant in MatchService.roster.list() do
		local session = sessions[participant.userId]
		local player = Players:GetPlayerByUserId(participant.userId)
		local factor = if MatchService.hasBots() then Config.bots.xpFactor else 1
		if player then
			factor *= OutfitPerks.get(player).xpFactor or 1
			if ShopService.hasPerk(player, "doublePoints") then
				factor *= settings.perkFactor
			end
		end
		local gain = Progression.getGain(matchId, participant, winner, factor, settings)
		if session and gain then
			table.insert(session.pending, gain)
			show(participant.userId, gain.xp)
			task.spawn(synchronize, participant.userId)
		end
	end
end

local function onPlayerAdded(player: Player)
	local session = sessions[player.UserId]
	if session then
		-- De retour : le joueur a pu jouer sur un autre serveur entre-temps.
		session.profile = nil
	else
		sessions[player.UserId] = { profile = nil, pending = {}, choices = {}, isBusy = false }
	end
	synchronize(player.UserId)
end

local function retryAll()
	for userId, session in table.clone(sessions) do
		if not needsSaving(session) and not Players:GetPlayerByUserId(userId) then
			sessions[userId] = nil
		else
			task.spawn(synchronize, userId)
		end
	end
end

local function hasPending(): boolean
	for _, session in sessions do
		if needsSaving(session) then
			return true
		end
	end
	return false
end

-- Sorte de l'apparence si le joueur a le droit de la porter, sinon nil.
local function getKind(player: Player, profile: Progression.Profile, id: string): string?
	if Progression.isUnlocked(id, profile.xp, Config.cosmetics, settings.levelXp) then
		return "equipped"
	end
	return Shop.getKind(Config.shop.passes, Config.shop.free, ShopService.getOwned(player), id)
end

-- Le choix est enregistré au prochain passage, pour ne pas écrire à chaque touche.
local function equip(player: Player, id: string)
	local session, profile = sessions[player.UserId], getCurrent(player.UserId)
	local kind = if profile then getKind(player, profile, id) else nil
	if not kind then
		return
	end
	session.choices[kind] = id
	show(player.UserId)
end

function ProgressionService.start()
	NetService.onRequest("EquipCosmetic", equip)
	ShopService.onChange(function(player)
		show(player.UserId)
	end)
	Players.PlayerRemoving:Connect(function(player)
		synchronize(player.UserId)
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	task.spawn(function()
		while true do
			task.wait(settings.retrySeconds)
			retryAll()
		end
	end)

	-- Roblox laisse 30 secondes avant d'éteindre le serveur.
	game:BindToClose(function()
		local limit = os.clock() + settings.closeSeconds
		while hasPending() and os.clock() < limit do
			retryAll()
			task.wait(1)
		end
	end)
end

return ProgressionService
