--!strict
-- Boutique, au salon seulement : pose et glace du corps gelé, lampe, et le pack qui donne tout.
-- Toucher une pose ou une glace la montre sur l'avatar du joueur, achetée ou non.
-- Le prix s'affiche dans la fenêtre d'achat de Roblox, car il change selon les pays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyPreview = require(script.Parent.BodyPreview)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TAB_HEIGHT = 44
local CELL_HEIGHT = 80
local GAP = 4
local AREA_TOP = TAB_HEIGHT + GAP * 2
-- Part de la largeur prise par l'aperçu. Les boutons sont à sa droite.
local PREVIEW_SHARE = 0.62

type Shelf = {
	passName: string,
	title: string,
	-- Choix gratuit, toujours permis.
	freeId: string,
	getChoice: (profile: Net.ProfileView) -> string?,
	-- Pose et glace à montrer pour un objet. Sans aperçu, toucher l'objet le choisit.
	getLook: ((profile: Net.ProfileView, id: string) -> (string?, string?))?,
}
type OpenPreview = (shelf: Shelf, id: string) -> ()

local ShopScreen = {}

-- Achats que le serveur vérifie auprès de Roblox, ce qui peut prendre une dizaine de secondes.
local checking: { [number]: boolean } = {}

local function hasPass(profile: Net.ProfileView, name: string): boolean
	return table.find(profile.passes, name) ~= nil
end

local function getName(id: string): string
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
	return names[id] or id
end

local function addButton(area: Frame, order: number): TextButton
	local button = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
	button.LayoutOrder = order
	button.TextSize = 16
	button.Parent = area
	return button
end

local function askToBuy(passId: number)
	if passId ~= 0 then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, passId)
	end
end

-- Appelé à chaque changement du profil ou d'un achat en cours.
local function onUpdate(listener: (profile: Net.ProfileView) -> ())
	local current: Net.ProfileView? = nil
	ProfileController.onChange(function(profile)
		current = profile
		listener(profile)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, passId, wasPurchased)
		checking[passId] = wasPurchased or nil
		if current then
			listener(current)
		end
	end)
end

local function paintBuyButton(button: TextButton, passId: number, label: string)
	local texts = TextController.get()
	button.Text = if passId == 0
		then texts.shopSoon
		elseif checking[passId] then texts.shopChecking
		else label
	button.BackgroundColor3 = if passId ~= 0 then Theme.colors.fire else Theme.colors.panel
end

local function addBuyButton(
	area: Frame,
	order: number,
	passId: number,
	label: string,
	checkOwned: (profile: Net.ProfileView) -> boolean
)
	local button = addButton(area, order)
	local isOwned = false
	button.Activated:Connect(function()
		if not isOwned then
			askToBuy(passId)
		end
	end)
	onUpdate(function(profile)
		isOwned = checkOwned(profile)
		if isOwned then
			button.Text = TextController.get().shopOwned
			button.BackgroundColor3 = Theme.colors.panel
		else
			paintBuyButton(button, passId, label)
		end
	end)
end

-- Trois objets, puis un choix gratuit, « Acheter » et la place de « Fermer ».
local function fillShelf(area: Frame, shelf: Shelf, openPreview: OpenPreview)
	local texts = TextController.get()
	local pass = Config.shop.passes[shelf.passName]
	local choices = table.clone(pass.items)
	table.insert(choices, shelf.freeId)
	for index, id in choices do
		local button = addButton(area, index)
		button.Name = id
		local isAllowed = false
		button.Activated:Connect(function()
			if shelf.getLook then
				openPreview(shelf, id)
			elseif isAllowed then
				NetController.request("EquipCosmetic", id)
			end
		end)
		ProfileController.onChange(function(profile)
			isAllowed = id == shelf.freeId or hasPass(profile, shelf.passName)
			local isChosen = id == (shelf.getChoice(profile) or shelf.freeId)
			local status = if isChosen
				then texts.lampChosen
				elseif not isAllowed then texts.shopLocked
				elseif shelf.getLook then texts.shopView
				else texts.lampChoose
			button.Text = `{getName(id)}\n{status}`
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

-- Page de l'aperçu, à la place des objets d'un onglet. Renvoie de quoi l'ouvrir et la fermer.
local function createPreviewPage(panel: GuiObject, onBack: () -> ()): (OpenPreview, () -> ())
	local texts = TextController.get()
	local page = Instance.new("Frame")
	page.Name = "PreviewPage"
	page.Size = UDim2.new(1, -GAP * 2, 1, -AREA_TOP - GAP)
	page.Position = UDim2.fromOffset(GAP, AREA_TOP)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = panel
	local preview = BodyPreview.create(page, UDim2.new(PREVIEW_SHARE, -GAP, 1, 0))

	local columnSize = UDim2.fromScale(1 - PREVIEW_SHARE, 0)
	local column = UDim2.fromScale(PREVIEW_SHARE, 0)
	local name =
		Theme.createLabel(columnSize + UDim2.fromOffset(0, TAB_HEIGHT), column, Vector2.zero)
	name.TextSize = 16
	name.Parent = page
	local buttonSize = columnSize + UDim2.fromOffset(0, Theme.buttonHeight)
	local top = TAB_HEIGHT + GAP
	local actionButton =
		Theme.createButton(buttonSize, column + UDim2.fromOffset(0, top), Vector2.zero)
	actionButton.Name = "PreviewAction"
	actionButton.TextSize = 16
	actionButton.Parent = page
	top += Theme.buttonHeight + GAP
	local backButton =
		Theme.createButton(buttonSize, column + UDim2.fromOffset(0, top), Vector2.zero)
	backButton.TextSize = 16
	backButton.Text = texts.shopBack
	backButton.Parent = page

	local opened: { shelf: Shelf, id: string }? = nil
	local current: Net.ProfileView? = nil
	local isAllowed = false

	local function paint()
		local profile = current
		if not opened or not profile then
			return
		end
		local shelf, id = opened.shelf, opened.id
		isAllowed = id == shelf.freeId or hasPass(profile, shelf.passName)
		name.Text = getName(id)
		if not isAllowed then
			paintBuyButton(actionButton, Config.shop.passes[shelf.passName].passId, texts.shopBuy)
		else
			local isChosen = id == (shelf.getChoice(profile) or shelf.freeId)
			actionButton.Text = if isChosen then texts.lampChosen else texts.lampChoose
			actionButton.BackgroundColor3 = if isChosen
				then Theme.colors.active
				else Theme.colors.action
		end
	end
	onUpdate(function(profile)
		current = profile
		paint()
	end)

	actionButton.Activated:Connect(function()
		if opened and isAllowed then
			NetController.request("EquipCosmetic", opened.id)
		elseif opened then
			askToBuy(Config.shop.passes[opened.shelf.passName].passId)
		end
	end)
	backButton.Activated:Connect(function()
		onBack()
	end)

	local function open(shelf: Shelf, id: string)
		if current and shelf.getLook then
			opened = { shelf = shelf, id = id }
			paint()
			page.Visible = true
			preview.show(shelf.getLook(current, id))
		end
	end
	local function close()
		opened = nil
		page.Visible = false
		preview.clear()
	end
	return open, close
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
			getLook = function(profile, id)
				return id, profile.ice
			end,
		},
		{
			passName = "ices",
			title = texts.shopIces,
			freeId = Config.shop.free.ice,
			getChoice = function(profile)
				return profile.ice
			end,
			getLook = function(profile, id)
				return profile.pose, id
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
	-- Avant tous les boutons : un nouveau profil met fin aux vérifications affichées.
	ProfileController.onChange(function()
		table.clear(checking)
	end)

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
	local shownIndex = 1
	local openPreview: OpenPreview, closePreview: () -> ()

	local function showShelf(chosen: number)
		shownIndex = chosen
		closePreview()
		for index, area in areas do
			area.Visible = index == chosen
			tabs[index].BackgroundColor3 = if index == chosen
				then Theme.colors.active
				else Theme.colors.panel
		end
	end
	local function closePanel()
		panel.Visible = false
		showShelf(shownIndex)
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
		local area = Theme.createGrid(panel, AREA_TOP, CELL_HEIGHT)
		areas[index] = area
		-- « Fermer » vient toujours en dernier.
		local closeButton = addButton(area, 100)
		closeButton.Text = texts.close
		closeButton.Activated:Connect(closePanel)
		return area
	end
	openPreview, closePreview = createPreviewPage(panel, function()
		showShelf(shownIndex)
	end)
	local function replaceByPreview(shelf: Shelf, id: string)
		areas[shownIndex].Visible = false
		openPreview(shelf, id)
	end
	for index, shelf in shelves do
		fillShelf(addTab(index, shelf.title), shelf, replaceByPreview)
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
			closePanel()
		end
	end
end

return ShopScreen
