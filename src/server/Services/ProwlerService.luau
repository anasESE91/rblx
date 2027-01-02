--!strict
-- Rôdeurs : exilés et joueurs arrivés en cours de partie. Leur rôle est public et visible.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticService = require(ServerScriptService.Server.Services.CosmeticService)
local DarkBody = require(ReplicatedStorage.Shared.DarkBody)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local OutfitModel = require(ReplicatedStorage.Shared.Outfit.OutfitModel)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ReplacementService = require(ServerScriptService.Server.Services.ReplacementService)

type Person = PeopleService.Person

local ProwlerService = {}

local roster = MatchService.roster
local prowlers: { [Person]: true } = {}
-- Dernière fois que chaque personnage a reçu son corps de rôdeur.
local dressedAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Chasseur de glace, le même pour tous. Il ne dit pas si l'exilé était un clone.
local function dress(character: Model)
	dressedAt[character] = os.clock()
	CosmeticService.removeLamp(character)
	DarkBody.dressAsProwler(character)
	OutfitModel.hold(character)
	if not character:FindFirstChild("ProwlerLook") then
		local look = Instance.new("Highlight")
		look.Name = "ProwlerLook"
		DarkBody.setLook(look, Config.prowlers.look, 1)
		look.Parent = character
	end
end

local function transform(player: Person)
	prowlers[player] = true
	if player.Character then
		dress(player.Character)
		PositionService.sendToForest(player)
	end
	ReplacementService.setCooldown(player, Config.attack.firstSeconds)
end

-- Rend son apparence à un rôdeur qui vient de réapparaître, et le renvoie dehors.
function ProwlerService.restore(person: Person)
	if prowlers[person] and person.Character then
		if not OutfitModel.isWorn(person.Character) then
			dress(person.Character)
		end
		PositionService.sendToForest(person)
	end
end

function ProwlerService.exile(player: Person, day: number)
	roster.exile(player.UserId, day)
	transform(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		if prowlers[player] then
			dress(character)
			-- Roblox place d'abord le personnage au point d'apparition.
			task.wait(0.1)
			ProwlerService.restore(player)
		end
	end)
	-- Les vêtements arrivent après le personnage.
	player.CharacterAppearanceLoaded:Connect(function(character)
		if prowlers[player] then
			dress(character)
		end
	end)

	local phase = MatchService.getPhase()
	if phase == "night" or phase == "day" then
		roster.joinLate(player.UserId, player.DisplayName)
		transform(player)
	end
end

-- Roblox peut donner de nouveaux membres à un personnage déjà habillé : son corps de rôdeur tombe.
local function keepDressed(person: Person)
	local character = person.Character
	if
		character
		and character:FindFirstChild("HumanoidRootPart")
		and not OutfitModel.isWorn(character)
		and os.clock() - (dressedAt[character] or 0) >= Config.outfit.waitSeconds
	then
		dress(character)
	end
end

local function watchProwlers()
	while true do
		for player in prowlers do
			if PositionService.isInChalet(player) then
				PositionService.sendToDoorstep(player)
			end
			-- Dans un fil à part : une erreur ne doit pas arrêter le contrôle des autres.
			task.spawn(keepDressed, player)
		end
		task.wait(Config.prowlers.checkSeconds)
	end
end

function ProwlerService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		prowlers[player] = nil
	end)

	MatchService.onPhase(function(state)
		if state.phase == "lobby" then
			local former = table.clone(prowlers)
			table.clear(prowlers)
			-- Un nouveau personnage rend son apparence normale au joueur.
			for person in former do
				local player = PeopleService.asPlayer(person)
				if player then
					task.spawn(function()
						player:LoadCharacterAsync()
					end)
				end
			end
		end
	end)
	task.spawn(watchProwlers)
end

return ProwlerService
