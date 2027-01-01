--!strict
-- Boussole de l'Explorateur : la nuit, elle montre le tas de bois le plus proche.
-- Elle ne sert que de ce que Roblox a déjà envoyé à cet appareil.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compass = require(ReplicatedStorage.Shared.Compass)
local Config = require(ReplicatedStorage.Shared.Config)
local NearbyController = require(script.Parent.Parent.Controllers.NearbyController)
local OutfitPerks = require(ReplicatedStorage.Shared.OutfitPerks)
local PromptController = require(script.Parent.Parent.Controllers.PromptController)
local Theme = require(script.Parent.Theme)

local SIZE = 56
local CENTER = Vector2.new(0.5, 0.5)
local WOOD = Color3.fromRGB(150, 98, 58)

local CompassScreen = {}

-- Un tas vide n'est plus dans la carte.
local function listPiles(): { Compass.Point }
	local piles: { Compass.Point } = {}
	local map = workspace:FindFirstChild("Map")
	local props = map and map:FindFirstChild("Props")
	for index = 1, if props then Config.wood.places else 0 do
		local pile = (props :: Instance):FindFirstChild(`Wood{index}`)
		local lantern = pile and pile:FindFirstChild("Lantern")
		if lantern and lantern:IsA("BasePart") then
			table.insert(piles, { x = lantern.Position.X, z = lantern.Position.Z })
		end
	end
	return piles
end

local function round(item: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = item
end

function CompassScreen.create(playerGui: Instance)
	local screen = Theme.createScreen("CompassScreen", playerGui)
	screen.Enabled = false
	-- À droite, entre le bouton « Vue » et le bouton « Geler ».
	local dial = Instance.new("Frame")
	dial.Name = "Dial"
	dial.AnchorPoint = CENTER
	dial.Position = UDim2.new(1, -62, 0.5, -64)
	dial.Size = UDim2.fromOffset(SIZE, SIZE)
	dial.BackgroundColor3 = Theme.colors.panel
	dial.BackgroundTransparency = 0.25
	round(dial, UDim.new(0.5, 0))
	dial.Parent = screen

	-- Le cadre tourne autour du centre, et la flèche avec lui.
	local needle = Instance.new("Frame")
	needle.Name = "Needle"
	needle.Size = UDim2.fromScale(1, 1)
	needle.BackgroundTransparency = 1
	needle.Parent = dial
	local arrow = Instance.new("TextLabel")
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.fromScale(0.5, 0)
	arrow.Size = UDim2.fromOffset(20, 16)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.TextColor3 = Theme.colors.fire
	arrow.TextSize = 16
	arrow.Parent = needle

	local distanceLabel = Instance.new("TextLabel")
	distanceLabel.AnchorPoint = CENTER
	distanceLabel.Position = UDim2.fromScale(0.5, 0.46)
	distanceLabel.Size = UDim2.fromOffset(30, 16)
	distanceLabel.BackgroundTransparency = 1
	distanceLabel.Font = Enum.Font.GothamBold
	distanceLabel.TextColor3 = Theme.colors.text
	distanceLabel.TextSize = 14
	distanceLabel.Parent = dial
	local log = Instance.new("Frame")
	log.AnchorPoint = CENTER
	log.Position = UDim2.fromScale(0.5, 0.66)
	log.Size = UDim2.fromOffset(16, 6)
	log.BackgroundColor3 = WOOD
	round(log, UDim.new(0.5, 0))
	log.Parent = dial

	local piles: { Compass.Point } = {}
	local untilCheck = 0
	RunService.Heartbeat:Connect(function(elapsed)
		local player = Players.LocalPlayer
		local position = if OutfitPerks.get(player).hasCompass
				and PromptController.canTakeWood()
			then NearbyController.getPosition(player)
			else nil
		local camera = workspace.CurrentCamera
		if not position or not camera then
			screen.Enabled = false
			untilCheck = 0
			return
		end
		untilCheck -= elapsed
		if untilCheck <= 0 then
			untilCheck = Config.tasks.checkSeconds
			piles = listPiles()
		end
		local here = { x = position.X, z = position.Z }
		local target, distance = Compass.findNearest(here, piles)
		screen.Enabled = target ~= nil
		if target then
			local look = camera.CFrame.LookVector
			needle.Rotation = Compass.getTurn(here, target, { x = look.X, z = look.Z })
			distanceLabel.Text = tostring(math.round(distance))
		end
	end)
end

return CompassScreen
