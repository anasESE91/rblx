--!strict
-- Pour un rôdeur : affiche en bleu le pseudo des clones proches, qu'on ne peut pas geler. Le serveur
-- n'envoie cette liste à personne d'autre.

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local NearbyController = require(script.Parent.NearbyController)
local Theme = require(script.Parent.Parent.Ui.Theme)

local TAG_NAME = "CloneName"
-- Au-dessus des cornes et des couronnes, à partir du milieu de la tête.
local TAG_HEIGHT = 3.2

local CloneSightController = {}

local known: { [number]: true } = {}

local function createTag(head: BasePart, name: string): BillboardGui
	local tag = Instance.new("BillboardGui")
	tag.Name = TAG_NAME
	tag.Size = UDim2.fromOffset(200, 24)
	tag.StudsOffsetWorldSpace = Vector3.yAxis * TAG_HEIGHT
	tag.LightInfluence = 0
	tag.MaxDistance = Config.cloneSight.distance * 2
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Theme.colors.clone
	label.TextStrokeTransparency = 0.4
	label.Text = name
	label.Parent = tag
	tag.Parent = head
	return tag
end

-- Cache le pseudo blanc de Roblox, qu'on ne peut pas colorer, et met le bleu à sa place.
local function update(character: Instance, isClone: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not humanoid or not head or not head:IsA("BasePart") then
		return
	end
	local tag = head:FindFirstChild(TAG_NAME)
	if isClone and not tag then
		createTag(head, humanoid.DisplayName)
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	elseif tag and not isClone then
		tag:Destroy()
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
end

local function updateAll()
	for userId, character in NearbyController.listOthers() do
		update(character, known[userId] == true)
	end
end

-- Liste envoyée par le serveur. Elle remplace la précédente.
function CloneSightController.set(userIds: { number })
	table.clear(known)
	for _, userId in userIds do
		known[userId] = true
	end
	updateAll()
end

function CloneSightController.isKnownClone(userId: number): boolean
	return known[userId] == true
end

function CloneSightController.start()
	task.spawn(function()
		while true do
			task.wait(Config.cloneSight.checkSeconds)
			-- Un clone qui réapparaît a un nouveau personnage, sans pseudo bleu.
			if next(known) then
				updateAll()
			end
		end
	end)
end

return CloneSightController
