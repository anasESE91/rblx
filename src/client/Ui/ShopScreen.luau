--!strict
-- Boutique, au salon seulement : pose et glace du corps gelé, lampe, et le pack qui donne tout.
-- Le prix s'affiche dans la fenêtre d'achat de Roblox, car il change selon les pays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TAB_HEIGHT = 44
local CELL_HEIGHT = 80
local GAP = 4

type Shelf = {
	passName: string,
	title: string,
	-- Choix gratuit, toujours permis.
	freeId: string,
	getChoice: (profile: Net.ProfileView) -> string?,
}

local ShopScreen = {}

local function hasPass(profile: Net.ProfileView, name: string): boolean
	return table.find(profile.passes, name) ~= nil
end

local function addButton(area: Frame, order: number): TextButton
	local button = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
	button.LayoutOrder = order
	button.TextSize = 16
	button.Parent = area
	return button
end

local function addBuyButton(
	area: Frame,
	order: number,
	passId: number,
	label: string,
	checkOwned: (profile: Net.ProfileView) -> boolean
)
	local texts = TextController.get()
	local button = addButton(area, order)
	local isOwned = false
	button.Activated:Connect(function()
		if not isOwned and passId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, passId)
		end
	end)
	-- Le serveur vérifie l'achat auprès de Roblox, ce qui peut prendre une dizaine de secondes.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, boughtId, wasPurchased)
		if wasPurchased and boughtId == passId and not isOwned then
			button.Text = texts.shopChecking
		end
	end)
	ProfileController.onChange(function(profile)
		isOwned = checkOwned(profile)
		button.Text = if isOwned
			then texts.shopOwned
			elseif passId ~= 0 then label
			else texts.shopSoon
		button.BackgroundColor3 = if not isOwned and passId ~= 0
			then Theme.colors.fire
			else Theme.colors.panel
	end)
end

-- Trois objets, puis un choix gratuit, « Acheter » et la place de « Fermer ».
local function fillShelf(area: Frame, shelf: Shelf)
	local texts = TextController.get()
	local names: { [string]: string } = {
		statue = texts.poseStatue,
		dance = texts.poseDance,
		fall = texts.poseFall,
		random = texts.poseRandom,
		gold = texts.iceGold,
		rainbow = texts.iceRainbow,
		watermelon = texts.iceWatermelon,
		plain = texts.icePlain,
		flame = texts.lampFlame,
		stars = texts.lampStars,
		pumpkin = texts.lampPumpkin,
		amber = texts.lampAmber,
	}
	local pass = Config.shop.passes[shelf.passName]
	local choices = table.clone(pass.items)
	table.insert(choices, shelf.freeId)
	for index, id in choices do
		local button = addButton(area, index)
		button.Name = id
		local isAllowed = false
		button.Activated:Connect(function()
			if isAllowed then
				NetController.request("EquipCosmetic", id)
			end
		end)
		ProfileController.onChange(function(profile)
			isAllowed = id == shelf.freeId or hasPass(profile, shelf.passName)
			local isChosen = id == (shelf.getChoice(profile) or shelf.freeId)
			local status = if isChosen
				then texts.lampChosen
				elseif isAllowed then texts.lampChoose
				else texts.shopLocked
			button.Text = `{names[id] or id}\n{status}`
			button.BackgroundColor3 = if isChosen
				then Theme.colors.active
				elseif isAllowed then Theme.colors.action
				else Theme.colors.panel
		end)
	end
	addBuyButton(area, #choices + 1, pass.passId, texts.shopBuy, function(profile)
		return hasPass(profile, shelf.passName)
	end)
end

-- Ce que contient le pack. Toucher une case ouvre son onglet.
local function fillPack(area: Frame, showShelf: (index: number) -> ())
	local texts = TextController.get()
	local names: { [string]: string } =
		{ poses = texts.packPoses, ices = texts.packIces, lamps = texts.packLamps }
	local pack = Config.shop.packs.winter
	for index, passName in pack.passes do
		local button = addButton(area, index)
		button.Activated:Connect(function()
			showShelf(index)
		end)
		ProfileController.onChange(function(profile)
			local status = if hasPass(profile, passName)
				then texts.packOwned
				else texts.packIncluded
			button.Text = `{names[passName] or passName}\n{status}`
		end)
	end
	addBuyButton(area, #pack.passes + 1, pack.passId, texts.shopBuyPack, function(profile)
		for _, passName in pack.passes do
			if not hasPass(profile, passName) then
				return false
			end
		end
		return true
	end)
end

-- Renvoie la fonction à appeler à chaque changement de phase.
function ShopScreen.create(playerGui: Instance): (phase: string) -> ()
	local texts = TextController.get()
	-- Dans l'ordre des passes du pack.
	local shelves: { Shelf } = {
		{
			passName = "poses",
			title = texts.shopPoses,
			freeId = Config.shop.free.pose,
			getChoice = function(profile)
				return profile.pose
			end,
		},
		{
			passName = "ices",
			title = texts.shopIces,
			freeId = Config.shop.free.ice,
			getChoice = function(profile)
				return profile.ice
			end,
		},
		{
			passName = "lamps",
			title = texts.shopLamps,
			freeId = Config.cosmetics[1].id,
			getChoice = function(profile)
				return profile.equipped
			end,
		},
	}

	local screen = Theme.createScreen("ShopScreen", playerGui)
	screen.DisplayOrder = 6
	screen.Enabled = false
	-- Au-dessus du bouton « Lampe ».
	local openButton = Theme.createButton(
		UDim2.fromOffset(100, Theme.buttonHeight),
		UDim2.new(1, -12, 0.5, -Theme.buttonHeight - 8),
		Vector2.new(1, 0.5)
	)
	openButton.Text = texts.shop
	openButton.TextSize = 17
	openButton.Visible = false
	openButton.Parent = screen
	local panel = Theme.createPanel("ShopPanel")
	panel.Parent = screen

	local areas: { Frame } = {}
	local tabs: { TextButton } = {}
	local tabCount = #shelves + 1
	local function showShelf(chosen: number)
		for index, area in areas do
			area.Visible = index == chosen
			tabs[index].BackgroundColor3 = if index == chosen
				then Theme.colors.active
				else Theme.colors.panel
		end
	end
	local function addTab(index: number, title: string): Frame
		local tab = Theme.createButton(
			UDim2.new(1 / tabCount, -GAP * 2, 0, TAB_HEIGHT),
			UDim2.new((index - 1) / tabCount, GAP, 0, GAP),
			Vector2.zero
		)
		tab.TextSize = 15
		tab.Text = title
		tab.Parent = panel
		tab.Activated:Connect(function()
			showShelf(index)
		end)
		tabs[index] = tab
		local area = Theme.createGrid(panel, TAB_HEIGHT + GAP * 2, CELL_HEIGHT)
		areas[index] = area
		-- « Fermer » vient toujours en dernier.
		local closeButton = addButton(area, 100)
		closeButton.Text = texts.close
		closeButton.Activated:Connect(function()
			panel.Visible = false
		end)
		return area
	end
	for index, shelf in shelves do
		fillShelf(addTab(index, shelf.title), shelf)
	end
	fillPack(addTab(tabCount, texts.shopPack), showShelf)
	showShelf(1)

	openButton.Activated:Connect(function()
		panel.Visible = true
	end)
	ProfileController.onChange(function()
		openButton.Visible = true
	end)

	return function(phase)
		screen.Enabled = phase == "lobby"
		if phase ~= "lobby" then
			panel.Visible = false
		end
	end
end

return ShopScreen
