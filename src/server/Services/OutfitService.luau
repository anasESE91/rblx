--!strict
-- Tenue de chaque joueur. Chacun a sa couleur de chemise, pour reconnaître qui est gelé.
-- Elle est mise à l'arrivée et à chaque réapparition, jamais au moment d'un remplacement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticService = require(ServerScriptService.Server.Services.CosmeticService)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local OutfitModel = require(ReplicatedStorage.Shared.Outfit.OutfitModel)
local Outfits = require(ReplicatedStorage.Shared.Outfit.Outfits)

local OutfitService = {}

-- Gardée tant que le joueur est là, puis rendue aux suivants.
local shirts: { [Player]: number } = {}

local function getShirt(player: Player): Color3
	if not shirts[player] then
		local worn: { [number]: boolean } = {}
		for _, index in shirts do
			worn[index] = true
		end
		shirts[player] = Outfits.pickShirt(#Config.outfit.shirts, function(index)
			return worn[index] == true
		end) or 1
	end
	return Color3.fromHex(Config.outfit.shirts[shirts[player]])
end

-- Un rôdeur n'a pas de tenue : ils se ressemblent tous.
local function isProwler(player: Player): boolean
	local participant = MatchService.roster.get(player.UserId)
	return participant ~= nil and participant.role == "prowler"
end

local function dress(player: Player, character: Model)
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
	OutfitModel.dress(character, Outfits.lumberjack, getShirt(player))
	CosmeticService.replaceLamp(player)
end

local function onPlayerAdded(player: Player)
	getShirt(player)
	-- Roblox a fini de mettre les vêtements de l'avatar : on peut les remplacer.
	player.CharacterAppearanceLoaded:Connect(function(character)
		dress(player, character)
	end)
	if player.Character and player:HasAppearanceLoaded() then
		dress(player, player.Character)
	end
end

function OutfitService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		shirts[player] = nil
	end)
end

return OutfitService
