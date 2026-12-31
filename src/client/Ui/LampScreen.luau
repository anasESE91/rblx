--!strict
-- Choix de la lampe, au salon. Le serveur vérifie le niveau : ici, on évite seulement une demande
-- inutile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TOP = Vector2.new(0.5, 0)

local LampScreen = {}

-- Renvoie la fonction à appeler à chaque changement de phase.
function LampScreen.create(playerGui: Instance): (phase: string) -> ()
	local texts = TextController.get()
	local names: { [string]: string } = {
		amber = texts.lampAmber,
		ice = texts.lampIce,
		aurora = texts.lampAurora,
		rose = texts.lampRose,
		violet = texts.lampViolet,
	}

	local screen = Theme.createScreen("LampScreen", playerGui)
	screen.DisplayOrder = 5
	screen.Enabled = false
	-- Même place que le bouton « Geler », qui n'existe pas au salon.
	local openButton = Theme.createButton(
		UDim2.fromOffset(100, Theme.buttonHeight),
		UDim2.new(1, -12, 0.5, 0),
		Vector2.new(1, 0.5)
	)
	openButton.Text = texts.lamp
	openButton.Visible = false
	openButton.Parent = screen

	local panel = Theme.createPanel("LampPanel")
	panel.Parent = screen
	local title = Theme.createLabel(UDim2.new(1, 0, 0, 30), UDim2.new(0.5, 0, 0, 2), TOP)
	title.BackgroundTransparency = 1
	title.Text = texts.lampTitle
	title.Parent = panel
	local area = Instance.new("Frame")
	area.Size = UDim2.new(1, -8, 1, -38)
	area.Position = UDim2.fromOffset(4, 34)
	area.BackgroundTransparency = 1
	area.Parent = panel
	-- Cinq lampes et « Fermer » : deux lignes de trois.
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1 / 3, -4, 0, 84)
	grid.CellPadding = UDim2.fromOffset(4, 4)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = area

	local updaters: { (level: number, equipped: string) -> () } = {}
	for index, cosmetic in Config.cosmetics do
		local button = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
		button.Name = cosmetic.id
		button.LayoutOrder = index
		button.TextSize = 14
		button.TextYAlignment = Enum.TextYAlignment.Bottom
		button.Parent = area
		local bulb = Instance.new("Frame")
		bulb.Size = UDim2.fromOffset(26, 26)
		bulb.Position = UDim2.new(0.5, 0, 0, 8)
		bulb.AnchorPoint = TOP
		bulb.BackgroundColor3 = Color3.fromHex(cosmetic.color)
		bulb.Parent = button
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = bulb

		local isUnlocked = false
		button.Activated:Connect(function()
			if isUnlocked then
				NetController.request("EquipCosmetic", cosmetic.id)
			end
		end)
		table.insert(updaters, function(level, equipped)
			isUnlocked = level >= cosmetic.level
			local isChosen = equipped == cosmetic.id
			local status = if isChosen
				then texts.lampChosen
				elseif isUnlocked then texts.lampChoose
				else string.format(texts.lampLocked, cosmetic.level)
			button.Text = `{names[cosmetic.id] or cosmetic.id}\n{status}`
			button.BackgroundColor3 = if isChosen
				then Theme.colors.active
				elseif isUnlocked then Theme.colors.action
				else Theme.colors.panel
			bulb.BackgroundTransparency = if isUnlocked then 0 else 0.6
		end)
	end

	local closeButton = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
	closeButton.LayoutOrder = #Config.cosmetics + 1
	closeButton.Text = texts.close
	closeButton.Parent = area

	openButton.Activated:Connect(function()
		panel.Visible = true
	end)
	closeButton.Activated:Connect(function()
		panel.Visible = false
	end)
	ProfileController.onChange(function(profile)
		openButton.Visible = true
		for _, refresh in updaters do
			refresh(profile.level, profile.equipped)
		end
	end)

	return function(phase)
		screen.Enabled = phase == "lobby"
		if phase ~= "lobby" then
			panel.Visible = false
		end
	end
end

return LampScreen
