--!strict
-- Tenue de chaque joueur, avec une couleur à lui pour reconnaître qui est gelé.
-- Elle est mise à l'arrivée et à chaque réapparition, et remise si Roblox la fait tomber. Elle ne
-- change qu'avant la partie : un clone qui changerait de tenue ne ressemblerait plus à son corps gelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticService = require(ServerScriptService.Server.Services.CosmeticService)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local OutfitModel = require(ReplicatedStorage.Shared.Outfit.OutfitModel)
local OutfitPerks = require(ReplicatedStorage.Shared.OutfitPerks)
local Outfits = require(ReplicatedStorage.Shared.Outfit.Outfits)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local SurpriseService = require(ServerScriptService.Server.Services.SurpriseService)

type Person = PeopleService.Person

local OutfitService = {}

-- Gardée tant que le joueur ou le robot est là, puis rendue aux suivants.
local colors: { [Person]: number } = {}
-- Tenue de la partie en cours. Le choix du joueur peut déjà être différent pour la suivante.
local worn: { [Player]: Outfits.Outfit } = {}
-- Depuis quand un joueur est vu sans tenue.
local bareSince: { [Player]: number } = {}
local isNight = false

local function getColor(player: Person): Color3
	if not colors[player] then
		local taken: { [number]: boolean } = {}
		for _, index in colors do
			taken[index] = true
		end
		colors[player] = Outfits.pickColor(#Config.outfit.colors, function(index)
			return taken[index] == true
		end) or 1
	end
	return Color3.fromHex(Config.outfit.colors[colors[player]])
end

-- Un rôdeur perd sa tenue : ils se ressemblent tous.
local function isProwler(player: Player): boolean
	local participant = MatchService.roster.get(player.UserId)
	return participant ~= nil and participant.role == "prowler"
end

-- La nuit, un bâton éclaire plus loin qu'une lampe, et s'éteint avec elles. Le jour, il ne fait que
-- luire.
local function updateLight(player: Player)
	local factor = OutfitPerks.get(player).lightFactor
	-- L'arc d'un rôdeur garde sa lumière, la même pour tous.
	if player.Character and factor and not isProwler(player) then
		local magic = Config.outfit.magic
		OutfitModel.setLight(
			player.Character,
			if isNight then Config.lamp.range * factor else magic.lightRange,
			if SurpriseService.areLampsOut()
				then 0
				elseif isNight then Config.lamp.brightness
				else magic.lightBrightness
		)
	end
end

local function updateLights()
	for _, player in Players:GetPlayers() do
		updateLight(player)
	end
end

local function dress(player: Player, character: Model)
	OutfitModel.dress(character, worn[player] or Outfits.lumberjack, getColor(player))
	OutfitModel.hold(character)
	updateLight(player)
end

-- Un robot porte la tenue de bûcheron, avec une couleur à lui.
function OutfitService.dressBot(bot: PeopleService.Bot, character: Model)
	OutfitModel.dress(character, Outfits.lumberjack, getColor(bot))
	CosmeticService.replaceLamp(bot)
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or isProwler(player) then
		return
	end
	OutfitModel.simplifyBody(humanoid)
	-- Pendant l'attente, le joueur a pu partir ou réapparaître.
	if player.Character ~= character then
		return
	end
	if isProwler(player) then
		-- Exilé pendant l'attente : Roblox vient de lui rendre les vêtements de son avatar. Un
		-- nouveau personnage reprend l'apparence de rôdeur.
		player:LoadCharacterAsync()
		return
	end
	dress(player, character)
	CosmeticService.replaceLamp(player)
end

-- Habille un joueur resté sans tenue : Roblox n'a pas donné son avatar, ou a changé son corps après
-- coup.
local function checkWorn(player: Player)
	local character = player.Character
	if
		not character
		or not character:FindFirstChildOfClass("Humanoid")
		or not character:FindFirstChild("HumanoidRootPart")
		or isProwler(player)
		or OutfitModel.isWorn(character)
	then
		bareSince[player] = nil
		return
	end
	local now = os.clock()
	local since = bareSince[player] or now
	bareSince[player] = since
	if now - since < Config.outfit.waitSeconds then
		return
	end
	bareSince[player] = nil
	if RunService:IsStudio() then
		local old = OutfitModel.find(character)
		local hasAvatar = if player:HasAppearanceLoaded() then "reçu" else "pas reçu"
		local pieces = if old then `{#old:GetChildren()} formes` else "aucune"
		print(`[Test] {player.Name} sans tenue : avatar {hasAvatar}, tenue d'avant : {pieces}`)
	end
	dress(player, character)
	CosmeticService.replaceLamp(player)
end

local function applyChoice(player: Player)
	local phase = MatchService.getPhase()
	if phase ~= "lobby" and phase ~= "intro" then
		return
	end
	local outfit = Outfits.find(ProgressionService.getChoice(player, "outfit"))
	if outfit == worn[player] then
		return
	end
	worn[player] = outfit
	OutfitPerks.setWorn(player, outfit.id)
	local character = player.Character
	-- Sinon, le personnage arrive à peine et sera habillé dans un instant.
	if character and OutfitModel.find(character) then
		dress(player, character)
	end
end

local function onPlayerAdded(player: Player)
	getColor(player)
	applyChoice(player)
	-- Roblox a fini de mettre les vêtements de l'avatar : on peut les remplacer.
	player.CharacterAppearanceLoaded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character and player:HasAppearanceLoaded() then
		onCharacter(player, player.Character)
	end
end

function OutfitService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		colors[player] = nil
		worn[player] = nil
		bareSince[player] = nil
	end)
	ProgressionService.onProfile(applyChoice)
	SurpriseService.onChange(updateLights)
	MatchService.onPhase(function(state)
		isNight = state.phase == "night"
		updateLights()
		if state.phase == "lobby" then
			for person in colors do
				if not PeopleService.asPlayer(person) then
					colors[person] = nil
				end
			end
			for _, player in Players:GetPlayers() do
				applyChoice(player)
			end
		end
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				-- Dans un fil à part : une erreur ne doit pas arrêter le contrôle des autres.
				task.spawn(checkWorn, player)
			end
			task.wait(Config.outfit.checkSeconds)
		end
	end)
end

return OutfitService
