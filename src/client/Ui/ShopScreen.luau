--!strict
-- Boutique, au salon seulement : la pose et la glace du corps gelé du joueur. Un onglet par pass.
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

-- Trois objets, puis le choix gratuit, « Acheter » et « Fermer » : deux lignes de trois.
local function createShelf(area: Frame, shelf: Shelf, onClose: () -> ())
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
	}
	local pass = Config.shop.passes[shelf.passName]
	local isOwned = false

	local function addButton(order: number): TextButton
		local button = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
		button.LayoutOrder = order
		button.TextSize = 16
		button.Parent = area
		return button
	end

	local updaters: { (chosen: string) -> () } = {}
	local choices = table.clone(pass.items)
	table.insert(choices, shelf.freeId)
	for index, id in choices do
		local button = addButton(index)
		button.Name = id
		local function isAllowed(): boolean
			return isOwned or id == shelf.freeId
		end
		button.Activated:Connect(function()
			if isAllowed() then
				NetController.request("EquipCosmetic", id)
			end
		end)
		table.insert(updaters, function(chosen)
			local isChosen = chosen == id
			local status = if isChosen
				then texts.lampChosen
				elseif isAllowed() then texts.lampChoose
				else texts.shopLocked
			button.Text = `{names[id] or id}\n{status}`
			button.BackgroundColor3 = if isChosen
				then Theme.colors.active
				elseif isAllowed() then Theme.colors.action
				else Theme.colors.panel
		end)
	end

	local buyButton = addButton(#choices + 1)
	buyButton.Activated:Connect(function()
		if not isOwned and pass.passId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, pass.passId)
		end
	end)
	local closeButton = addButton(#choices + 2)
	closeButton.Text = texts.close
	closeButton.Activated:Connect(function()
		onClose()
	end)

	-- Le serveur vérifie l'achat auprès de Roblox, ce qui peut prendre une dizaine de secondes.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, passId, wasPurchased)
		if wasPurchased and passId == pass.passId and not isOwned then
			buyButton.Text = texts.shopChecking
		end
	end)
	ProfileController.onChange(function(profile)
		isOwned = table.find(profile.passes, shelf.passName) ~= nil
		buyButton.Text = if isOwned
			then texts.shopOwned
			elseif pass.passId ~= 0 then texts.shopBuy
			else texts.shopSoon
		buyButton.BackgroundColor3 = if not isOwned and pass.passId ~= 0
			then Theme.colors.fire
			else Theme.colors.panel
		for _, refresh in updaters do
			refresh(shelf.getChoice(profile) or shelf.freeId)
		end
	end)
end

-- Renvoie la fonction à appeler à chaque changement de phase.
function ShopScreen.create(playerGui: Instance): (phase: string) -> ()
	local texts = TextController.get()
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
	local function close()
		panel.Visible = false
	end

	local areas: { Frame } = {}
	local tabs: { TextButton } = {}
	local function showShelf(chosen: number)
		for index, area in areas do
			area.Visible = index == chosen
			tabs[index].BackgroundColor3 = if index == chosen
				then Theme.colors.active
				else Theme.colors.panel
		end
	end
	for index, shelf in shelves do
		local tab = Theme.createButton(
			UDim2.new(1 / #shelves, -GAP * 2, 0, TAB_HEIGHT),
			UDim2.new((index - 1) / #shelves, GAP, 0, GAP),
			Vector2.zero
		)
		tab.TextSize = 16
		tab.Text = shelf.title
		tab.Parent = panel
		tab.Activated:Connect(function()
			showShelf(index)
		end)
		tabs[index] = tab
		areas[index] = Theme.createGrid(panel, TAB_HEIGHT + GAP * 2, CELL_HEIGHT)
		createShelf(areas[index], shelf, close)
	end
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
			close()
		end
	end
end

return ShopScreen
