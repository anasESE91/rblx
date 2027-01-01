--!strict
-- Invites d'action (bois, feu, générateur) : texte dans la langue du joueur, affichées au bon moment.
-- C'est un confort d'affichage : le serveur revérifie tout.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local OutfitPerks = require(ReplicatedStorage.Shared.OutfitPerks)
local ProfileController = require(script.Parent.ProfileController)
local TextController = require(script.Parent.TextController)

local PromptController = {}

local currentPhase = "lobby"
local isProwler = false

-- Changés par les bonus de la boutique.
local hasStrongArms = false
local repairSeconds = Config.generator.repairSeconds

local function countLogs(): number
	local count = 0
	local character = Players.LocalPlayer.Character
	if character then
		for _, item in character:GetChildren() do
			if item.Name == "CarriedLog" then
				count += 1
			end
		end
	end
	return count
end

-- Le nom de l'invite dans la carte sert de clé.
local canUse: { [string]: () -> boolean } = {
	TakeWood = function()
		return currentPhase == "night"
			and countLogs() < OutfitPerks.getLogLimit(Players.LocalPlayer, hasStrongArms)
	end,
	FeedFire = function()
		return (currentPhase == "night" or currentPhase == "day") and countLogs() > 0
	end,
	RepairGenerator = function()
		return workspace:GetAttribute("GeneratorBroken") == true
	end,
}

function PromptController.setPhase(phase: string)
	currentPhase = phase
	if phase == "lobby" then
		isProwler = false
	end
end

-- Un rôdeur ne s'occupe pas du chalet.
function PromptController.setRole(role: Net.Role)
	isProwler = role == "prowler"
end

-- Il fait nuit et le joueur peut encore porter du bois.
function PromptController.canTakeWood(): boolean
	return not isProwler and canUse.TakeWood()
end

function PromptController.start()
	ProfileController.onChange(function(profile)
		hasStrongArms = table.find(profile.passes, "strongArms") ~= nil
		repairSeconds = if table.find(profile.passes, "toolbox")
			then Config.generator.repairSecondsWithPerk
			else Config.generator.repairSeconds
	end)
	local texts = TextController.get()
	local labels: { [string]: string } = {
		TakeWood = texts.takeWood,
		FeedFire = texts.feedFire,
		RepairGenerator = texts.repairGenerator,
	}
	local prompts: { [ProximityPrompt]: true } = {}

	local function add(item: Instance)
		if item:IsA("ProximityPrompt") and labels[item.Name] then
			item.ActionText = labels[item.Name]
			prompts[item] = true
		end
	end
	-- Une zone lointaine peut arriver plus tard, ou être retirée puis renvoyée par Roblox.
	workspace.DescendantAdded:Connect(add)
	workspace.DescendantRemoving:Connect(function(item)
		prompts[item :: any] = nil
	end)
	for _, item in workspace:GetDescendants() do
		add(item)
	end

	task.spawn(function()
		while true do
			for prompt in prompts do
				prompt.Enabled = not isProwler and canUse[prompt.Name]()
				if prompt.Name == "RepairGenerator" then
					prompt.HoldDuration = repairSeconds
				elseif prompt.Name == "TakeWood" then
					local factor = OutfitPerks.get(Players.LocalPlayer).woodHoldFactor or 1
					prompt.HoldDuration = Config.tasks.holdSeconds * factor
				end
			end
			task.wait(0.1)
		end
	end)
end

return PromptController
