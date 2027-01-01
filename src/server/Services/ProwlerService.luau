--!strict
-- Rôdeurs : exilés et joueurs arrivés en cours de partie. Leur rôle est public et visible.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticService = require(ServerScriptService.Server.Services.CosmeticService)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local OutfitModel = require(ReplicatedStorage.Shared.Outfit.OutfitModel)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ReplacementService = require(ServerScriptService.Server.Services.ReplacementService)

local SKIN = Color3.fromRGB(16, 18, 26)
local OUTLINE = Color3.fromRGB(255, 60, 50)

local ProwlerService = {}

local roster = MatchService.roster
local prowlers: { [Player]: true } = {}

-- Silhouette noire à contour rouge, la même pour tous. Elle ne dit pas si l'exilé était un clone.
local function dress(character: Model)
	CosmeticService.removeLamp(character)
	OutfitModel.remove(character)
	for _, item in character:GetDescendants() do
		if
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or item:IsA("Accessory")
			-- Il remettrait la couleur de la chemise.
			or item:IsA("BodyColors")
		then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Color = SKIN
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		end
	end
	if not character:FindFirstChild("ProwlerLook") then
		local look = Instance.new("Highlight")
		look.Name = "ProwlerLook"
		look.DepthMode = Enum.HighlightDepthMode.Occluded
		look.FillColor = SKIN
		look.FillTransparency = 0.2
		look.OutlineColor = OUTLINE
		look.Parent = character
	end
end

local function transform(player: Player)
	prowlers[player] = true
	if player.Character then
		dress(player.Character)
		PositionService.sendToForest(player)
	end
	ReplacementService.setCooldown(player, Config.attack.firstSeconds)
end

function ProwlerService.exile(player: Player, day: number)
	roster.exile(player.UserId, day)
	transform(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		if prowlers[player] then
			dress(character)
			-- Roblox place d'abord le personnage au point d'apparition.
			task.wait(0.1)
			PositionService.sendToForest(player)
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

local function keepOutOfChalet()
	while true do
		for player in prowlers do
			if player.Character and PositionService.isInChalet(player) then
				player.Character:PivotTo(PositionService.getDoorstep())
			end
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
			for player in former do
				task.spawn(function()
					player:LoadCharacterAsync()
				end)
			end
		end
	end)
	task.spawn(keepOutOfChalet)
end

return ProwlerService
