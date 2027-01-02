--!strict
-- Panneau de test, présent seulement dans Studio. Les joueurs ne le voient jamais : ses textes
-- ne passent donc pas par I18n.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local NetController = require(script.Parent.Parent.Controllers.NetController)
local SilhouetteController = require(script.Parent.Parent.Controllers.SilhouetteController)
local TextController = require(script.Parent.Parent.Controllers.TextController)

local StudioTestPanel = {}

local frozenAt: Vector3? = nil
local timing = "aucun corps affiché"

local function getPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	return if character then character:GetPivot().Position else nil
end

local function createRow(className: "TextButton" | "TextLabel", order: number): any
	local row = Instance.new(className) :: any
	row.LayoutOrder = order
	row.Size = UDim2.fromOffset(300, 28)
	row.BackgroundColor3 = Color3.fromRGB(20, 30, 45)
	row.TextColor3 = Color3.new(1, 1, 1)
	row.TextSize = 16
	row.Font = Enum.Font.GothamMedium
	return row
end

-- Imite un tricheur : 5 demandes mal formées, puis trop de demandes.
local function sendForgedRequests()
	local send = NetController.request :: any
	send("SetReady", "oui")
	send("SetReady", true, "en trop")
	send("RequestFreeze", 0 / 0)
	send("CastVote", { 1, 2 })
	send("EquipCosmetic", string.rep("a", 1000))
	for _ = 1, 30 do
		send("SetReady", true)
	end
end

-- À appeler quand un corps vient d'être affiché. Les textures finissent parfois d'arriver après.
function StudioTestPanel.reportShown(body: Model, seconds: number)
	timing = string.format("corps %d ms, textures…", seconds * 1000)
	local startedAt = os.clock()
	ContentProvider:PreloadAsync({ body })
	local total = seconds + os.clock() - startedAt
	timing = string.format("corps %d ms, textures %d ms", seconds * 1000, total * 1000)
	print(`[Test] {timing}`)
end

function StudioTestPanel.start()
	if not RunService:IsStudio() then
		return
	end
	local bodies = workspace:WaitForChild("NearbyBodies")

	local screen = Instance.new("ScreenGui")
	screen.Name = "StudioTestPanel"
	screen.ResetOnSpawn = false

	-- Le panneau se replie pour voir l'écran du jeu, surtout en mode téléphone.
	local toggle: TextButton = createRow("TextButton", 0)
	toggle.Position = UDim2.fromOffset(8, 8)
	toggle.Size = UDim2.fromOffset(70, 28)
	toggle.Text = "Test"
	toggle.Parent = screen

	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(8, 40)
	frame.Size = UDim2.fromOffset(300, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundTransparency = 1
	frame.Parent = screen
	toggle.Activated:Connect(function()
		frame.Visible = not frame.Visible
	end)

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	-- Trois boutons par ligne, assez grands pour le pouce.
	local buttons = Instance.new("Frame")
	buttons.LayoutOrder = 1
	buttons.Size = UDim2.fromOffset(300, 0)
	buttons.AutomaticSize = Enum.AutomaticSize.Y
	buttons.BackgroundTransparency = 1
	buttons.Parent = frame
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(98, 44)
	grid.CellPadding = UDim2.fromOffset(3, 3)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = buttons

	local function addButton(text: string, onPressed: () -> ())
		local button: TextButton = createRow("TextButton", #buttons:GetChildren())
		button.BackgroundColor3 = Color3.fromRGB(40, 110, 190)
		button.Text = text
		button.TextWrapped = true
		button.Parent = buttons
		button.Activated:Connect(function()
			onPressed()
		end)
	end
	addButton("Me geler", function()
		frozenAt = getPosition()
		NetController.request("StudioFreezeMe")
	end)
	addButton("Demandes truquées", sendForgedRequests)
	addButton("Jour / nuit", function()
		NetController.request("StudioChangeWeather")
	end)
	addButton("Phase suivante", function()
		NetController.request("StudioNextPhase")
	end)

	addButton("Boutique offerte", function()
		NetController.request("StudioGiveShop")
	end)
	addButton("Silhouette", SilhouetteController.showSoon)
	addButton("Surprise", function()
		NetController.request("StudioSurprise")
	end)
	addButton("Devenir rôdeur", function()
		NetController.request("StudioExileMe")
	end)

	local distanceLabel: TextLabel = createRow("TextLabel", 3)
	distanceLabel.Parent = frame
	local timingLabel: TextLabel = createRow("TextLabel", 4)
	timingLabel.Parent = frame
	local languageLabel: TextLabel = createRow("TextLabel", 5)
	languageLabel.Parent = frame

	RunService.Heartbeat:Connect(function()
		local position = getPosition()
		local distance = if position and frozenAt
			then string.format("%d studs", (position - frozenAt).Magnitude)
			else "-"
		distanceLabel.Text = `Corps visibles : {#bodies:GetChildren()} · Mon corps : {distance}`
		timingLabel.Text = `Dernier affichage : {timing}`
		local texts = TextController.get()
		languageLabel.Text =
			`Langue : {Players.LocalPlayer.LocaleId} · {texts.ready} · {texts.day}`
	end)

	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return StudioTestPanel
