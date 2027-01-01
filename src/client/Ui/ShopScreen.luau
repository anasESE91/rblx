--!strict
-- Boutique, au salon seulement : tenue, pose et glace du corps gelé, lampe, bonus et Pack Hiver.
-- Toucher une tenue, une pose ou une glace la montre sur l'avatar du joueur, achetée ou non.
-- Le prix s'affiche dans la fenêtre d'achat de Roblox, car il change selon les pays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyPreview = require(script.Parent.BodyPreview)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local Outfits = require(ReplicatedStorage.Shared.Outfit.Outfits)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TAB_HEIGHT = 44
local CELL_HEIGHT = 80
-- Pour trois lignes de cases, même sur un petit téléphone.
local SMALL_CELL_HEIGHT = 52
local GAP = 4
local AREA_TOP = TAB_HEIGHT + GAP * 2
-- Part de la largeur prise par l'aperçu. Les boutons sont à sa droite.
local PREVIEW_SHARE = 0.62
-- Nom et avantage : avec les deux boutons, tout tient sur un petit téléphone.
local PREVIEW_TEXT_HEIGHT = 40

type Shelf = {
	title: string,
	items: { string },
	-- Pass qui donne tous les objets de l'onglet. Sans lui, chaque objet s'achète dans son aperçu.
	passName: string?,
	-- Choix gratuit, toujours permis.
	freeId: string,
	getChoice: (profile: Net.ProfileView) -> string?,
	-- Montre un objet dans l'aperçu. Sans aperçu, toucher l'objet le choisit.
	show: ((preview: BodyPreview.BodyPreview, profile: Net.ProfileView, id: string) -> ())?,
}
type Offer = {
	passId: number,
	title: string?,
	label: string,
	ownedLabel: string,
	checkOwned: (profile: Net.ProfileView) -> boolean,
}
type OpenPreview = (shelf: Shelf, id: string) -> ()

local ShopScreen = {}

-- Achats que le serveur vérifie auprès de Roblox, ce qui peut prendre une dizaine de secondes.
local checking: { [number]: boolean } = {}

local function hasPass(profile: Net.ProfileView, name: string): boolean
	return table.find(profile.passes, name) ~= nil
end

-- Pass qui donne un objet, ou nil s'il est gratuit.
local function findPass(id: string): string?
	for name, pass in Config.shop.passes do
		if table.find(pass.items, id) then
			return name
		end
	end
	return nil
end

local function isAllowed(profile: Net.ProfileView, shelf: Shelf, id: string): boolean
	local passName = findPass(id)
	return id == shelf.freeId or (passName ~= nil and hasPass(profile, passName))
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
		lumberjack = texts.outfitLumberjack,
		trapper = texts.outfitTrapper,
		explorer = texts.outfitExplorer,
		penguin = texts.outfitPenguin,
		snowman = texts.outfitSnowman,
		yeti = texts.outfitYeti,
		iceKing = texts.outfitIceKing,
	}
	return names[id] or id
end

-- Ce que la tenue apporte en partie, ou nil.
local function getPerk(id: string): string?
	local texts = TextController.get()
	local perks: { [string]: string } = {
		trapper = texts.outfitPerkTrapper,
		explorer = texts.outfitPerkExplorer,
		penguin = texts.outfitPerkPenguin,
		snowman = texts.outfitPerkSnowman,
		yeti = texts.outfitPerkYeti,
		iceKing = texts.outfitPerkIceKing,
	}
	return perks[id]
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

-- `title` reste au-dessus de l'état de la vente.
local function paintBuyButton(button: TextButton, passId: number, label: string, title: string?)
	local texts = TextController.get()
	local status = if passId == 0
		then texts.shopSoon
		elseif checking[passId] then texts.shopChecking
		else label
	button.Text = if title then `{title}\n{status}` else status
	button.BackgroundColor3 = if passId ~= 0 then Theme.colors.fire else Theme.colors.panel
end

local function addBuyButton(area: Frame, order: number, offer: Offer): TextButton
	local button = addButton(area, order)
	local title = offer.title
	local isOwned = false
	button.Activated:Connect(function()
		if not isOwned then
			askToBuy(offer.passId)
		end
	end)
	onUpdate(function(profile)
		isOwned = offer.checkOwned(profile)
		if isOwned then
			button.Text = if title then `{title}\n{offer.ownedLabel}` else offer.ownedLabel
			button.BackgroundColor3 = Theme.colors.panel
		else
			paintBuyButton(button, offer.passId, offer.label, title)
		end
	end)
	return button
end

-- Les objets, puis le choix gratuit, « Acheter » et la place de « Fermer ».
local function fillShelf(area: Frame, shelf: Shelf, openPreview: OpenPreview)
	local texts = TextController.get()
	local choices = table.clone(shelf.items)
	table.insert(choices, shelf.freeId)
	for index, id in choices do
		local button = addButton(area, index)
		button.Name = id
		button.TextSize = if #shelf.items > 3 then 14 else 16
		local canChoose = false
		button.Activated:Connect(function()
			if shelf.show then
				openPreview(shelf, id)
			elseif canChoose then
				NetController.request("EquipCosmetic", id)
			end
		end)
		ProfileController.onChange(function(profile)
			canChoose = isAllowed(profile, shelf, id)
			local isChosen = id == (shelf.getChoice(profile) or shelf.freeId)
			local status = if isChosen
				then texts.lampChosen
				elseif not canChoose then texts.shopLocked
				elseif shelf.show then texts.shopView
				else texts.lampChoose
			button.Text = `{getName(id)}\n{status}`
			button.BackgroundColor3 = if isChosen
				then Theme.colors.active
				elseif canChoose then Theme.colors.action
				else Theme.colors.panel
		end)
	end
	local passName = shelf.passName
	if passName then
		addBuyButton(area, #choices + 1, {
			passId = Config.shop.passes[passName].passId,
			label = texts.shopBuy,
			ownedLabel = texts.shopOwned,
			checkOwned = function(profile)
				return hasPass(profile, passName)
			end,
		})
	end
end

-- Un bouton par bonus : ce qu'il fait, puis « Acheter ». Roblox demande encore de confirmer.
local function fillPerks(area: Frame)
	local texts = TextController.get()
	local perks = {
		{ passName = "strongArms", title = texts.perkStrongArms },
		{ passName = "toolbox", title = texts.perkToolbox },
		{ passName = "doublePoints", title = texts.perkDoublePoints },
	}
	for index, perk in perks do
		local button = addBuyButton(area, index, {
			passId = Config.shop.passes[perk.passName].passId,
			title = perk.title,
			label = texts.shopBuyOne,
			ownedLabel = texts.packOwned,
			checkOwned = function(profile)
				return hasPass(profile, perk.passName)
			end,
		})
		button.Name = perk.passName
		-- Cinq lignes doivent tenir dans la case.
		button.TextSize = 13
	end
end

-- Ce que contient le pack. Toucher une case ouvre son onglet.
local function fillPack(area: Frame, showPass: (passName: string) -> ())
	local texts = TextController.get()
	local names: { [string]: string } =
		{ poses = texts.packPoses, ices = texts.packIces, lamps = texts.packLamps }
	local pack = Config.shop.packs.winter
	for index, passName in pack.passes do
		local button = addButton(area, index)
		button.Activated:Connect(function()
			showPass(passName)
		end)
		ProfileController.onChange(function(profile)
			local status = if hasPass(profile, passName)
				then texts.packOwned
				else texts.packIncluded
			button.Text = `{names[passName] or passName}\n{status}`
		end)
	end
	addBuyButton(area, #pack.passes + 1, {
		passId = pack.passId,
		label = texts.shopBuyPack,
		ownedLabel = texts.shopOwned,
		checkOwned = function(profile)
			for _, passName in pack.passes do
				if not hasPass(profile, passName) then
					return false
				end
			end
			return true
		end,
	})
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

	-- Une ligne cachée ne laisse pas de trou.
	local column = Instance.new("Frame")
	column.Position = UDim2.fromScale(PREVIEW_SHARE, 0)
	column.Size = UDim2.fromScale(1 - PREVIEW_SHARE, 1)
	column.BackgroundTransparency = 1
	column.Parent = page
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = column
	local function addRow(row: TextLabel | TextButton, order: number, textSize: number)
		row.LayoutOrder = order
		row.TextSize = textSize
		row.Parent = column
	end
	local buttonSize = UDim2.new(1, 0, 0, Theme.buttonHeight)
	local labelSize = UDim2.new(1, 0, 0, PREVIEW_TEXT_HEIGHT)
	local name = Theme.createLabel(labelSize, UDim2.new(), Vector2.zero)
	addRow(name, 1, 16)
	local perkLabel = Theme.createLabel(labelSize, UDim2.new(), Vector2.zero)
	perkLabel.Name = "OutfitPerk"
	perkLabel.Font = Enum.Font.GothamMedium
	perkLabel.TextColor3 = Theme.colors.fire
	addRow(perkLabel, 2, 13)
	local actionButton = Theme.createButton(buttonSize, UDim2.new(), Vector2.zero)
	actionButton.Name = "PreviewAction"
	addRow(actionButton, 3, 16)
	local backButton = Theme.createButton(buttonSize, UDim2.new(), Vector2.zero)
	backButton.Text = texts.shopBack
	addRow(backButton, 4, 16)

	-- `passId` est celui du pass à acheter, 0 s'il n'est pas en vente.
	local opened: { shelf: Shelf, id: string, passId: number }? = nil
	local current: Net.ProfileView? = nil
	local canChoose = false

	local function paint()
		local profile = current
		if not opened or not profile then
			return
		end
		local shelf, id = opened.shelf, opened.id
		canChoose = isAllowed(profile, shelf, id)
		name.Text = getName(id)
		local perk = getPerk(id)
		perkLabel.Text = perk or ""
		perkLabel.Visible = perk ~= nil
		if not canChoose then
			local label = if shelf.passName then texts.shopBuy else texts.shopBuyOne
			paintBuyButton(actionButton, opened.passId, label)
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
		if opened and canChoose then
			NetController.request("EquipCosmetic", opened.id)
		elseif opened then
			askToBuy(opened.passId)
		end
	end)
	backButton.Activated:Connect(function()
		onBack()
	end)

	local function open(shelf: Shelf, id: string)
		if current and shelf.show then
			local passName = findPass(id)
			local passId = if passName then Config.shop.passes[passName].passId else 0
			opened = { shelf = shelf, id = id, passId = passId }
			paint()
			page.Visible = true
			shelf.show(preview, current, id)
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
	local outfitIds: { string } = {}
	for _, outfit in Outfits.shop do
		table.insert(outfitIds, outfit.id)
	end
	local shelves: { Shelf } = {
		{
			title = texts.shopOutfits,
			items = outfitIds,
			freeId = Config.shop.free.outfit,
			getChoice = function(profile)
				return profile.outfit
			end,
			show = function(preview, _, id)
				preview.showOutfit(id)
			end,
		},
		{
			title = texts.shopPoses,
			items = Config.shop.passes.poses.items,
			passName = "poses",
			freeId = Config.shop.free.pose,
			getChoice = function(profile)
				return profile.pose
			end,
			show = function(preview, profile, id)
				preview.showFrozen(id, profile.ice)
			end,
		},
		{
			title = texts.shopIces,
			items = Config.shop.passes.ices.items,
			passName = "ices",
			freeId = Config.shop.free.ice,
			getChoice = function(profile)
				return profile.ice
			end,
			show = function(preview, profile, id)
				preview.showFrozen(profile.pose, id)
			end,
		},
		{
			title = texts.shopLamps,
			items = Config.shop.passes.lamps.items,
			passName = "lamps",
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
	local tabCount = #shelves + 2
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
	local function addTab(index: number, title: string, cellHeight: number): Frame
		local tab = Theme.createButton(
			UDim2.new(1 / tabCount, -GAP, 0, TAB_HEIGHT),
			UDim2.new((index - 1) / tabCount, GAP / 2, 0, GAP),
			Vector2.zero
		)
		tab.TextSize = 13
		tab.Text = title
		tab.Parent = panel
		tab.Activated:Connect(function()
			showShelf(index)
		end)
		tabs[index] = tab
		local area = Theme.createGrid(panel, AREA_TOP, cellHeight)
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
		local cellHeight = if #shelf.items > 3 then SMALL_CELL_HEIGHT else CELL_HEIGHT
		fillShelf(addTab(index, shelf.title, cellHeight), shelf, replaceByPreview)
	end
	fillPerks(addTab(tabCount - 1, texts.shopPerks, CELL_HEIGHT))
	fillPack(addTab(tabCount, texts.shopPack, CELL_HEIGHT), function(passName)
		for index, shelf in shelves do
			if shelf.passName == passName then
				showShelf(index)
			end
		end
	end)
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
