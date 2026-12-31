--!strict
-- Invites d'action (bois, feu, générateur) : texte dans la langue du joueur, affichées au bon moment.
-- C'est un confort d'affichage : le serveur revérifie tout.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local TextController = require(script.Parent.TextController)

local PromptController = {}

local currentPhase = "lobby"
local isProwler = false

local function isCarryingLog(): boolean
	local character = Players.LocalPlayer.Character
	return character ~= nil and character:FindFirstChild("CarriedLog") ~= nil
end

-- Le nom de l'invite dans la carte sert de clé.
local canUse: { [string]: () -> boolean } = {
	TakeWood = function()
		return currentPhase == "night" and not isCarryingLog()
	end,
	FeedFire = function()
		return (currentPhase == "night" or currentPhase == "day") and isCarryingLog()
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

function PromptController.start()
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
			end
			task.wait(0.1)
		end
	end)
end

return PromptController
