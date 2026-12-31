--!strict
-- Boutique, au salon seulement : la pose que prendra le corps gelé du joueur.
-- Le prix s'affiche dans la fenêtre d'achat de Roblox, car il change selon les pays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local ShopScreen = {}

-- Renvoie la fonction à appeler à chaque changement de phase.
function ShopScreen.create(playerGui: Instance): (phase: string) -> ()
	local texts = TextController.get()
	local names: { [string]: string } = {
		statue = texts.poseStatue,
		dance = texts.poseDance,
		fall = texts.poseFall,
		[Config.shop.randomPose] = texts.poseRandom,
	}
	local pass = Config.shop.passes.poses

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
	local panel, area = Theme.createGridPanel("ShopPanel", texts.shopTitle)
	panel.Parent = screen

	-- Trois poses, puis « Au hasard », « Acheter » et « Fermer » : deux lignes de trois.
	local isOwned = false
	local updaters: { (chosen: string) -> () } = {}
	local choices = table.clone(pass.items)
	table.insert(choices, Config.shop.randomPose)
	for index, id in choices do
		local button = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
		button.Name = id
		button.LayoutOrder = index
		button.TextSize = 16
		button.Parent = area
		local function isFree(): boolean
			return isOwned or id == Config.shop.randomPose
		end
		button.Activated:Connect(function()
			if isFree() then
				NetController.request("EquipCosmetic", id)
			end
		end)
		table.insert(updaters, function(chosen)
			local isChosen = chosen == id
			local status = if isChosen
				then texts.lampChosen
				elseif isFree() then texts.lampChoose
				else texts.shopLocked
			button.Text = `{names[id] or id}\n{status}`
			button.BackgroundColor3 = if isChosen
				then Theme.colors.active
				elseif isFree() then Theme.colors.action
				else Theme.colors.panel
		end)
	end

	local buyButton = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
	buyButton.LayoutOrder = #choices + 1
	buyButton.TextSize = 16
	buyButton.Parent = area
	local closeButton = Theme.createButton(UDim2.new(), UDim2.new(), Vector2.zero)
	closeButton.LayoutOrder = #choices + 2
	closeButton.Text = texts.close
	closeButton.Parent = area

	openButton.Activated:Connect(function()
		panel.Visible = true
	end)
	closeButton.Activated:Connect(function()
		panel.Visible = false
	end)
	buyButton.Activated:Connect(function()
		if not isOwned and pass.passId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, pass.passId)
		end
	end)
	-- Le serveur vérifie l'achat auprès de Roblox, ce qui peut prendre une dizaine de secondes.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, passId, wasPurchased)
		if wasPurchased and passId == pass.passId and not isOwned then
			buyButton.Text = texts.shopChecking
		end
	end)
	ProfileController.onChange(function(profile)
		openButton.Visible = true
		isOwned = table.find(profile.passes, "poses") ~= nil
		buyButton.Text = if isOwned
			then texts.shopOwned
			elseif pass.passId ~= 0 then texts.shopBuyPoses
			else texts.shopSoon
		buyButton.BackgroundColor3 = if not isOwned and pass.passId ~= 0
			then Theme.colors.fire
			else Theme.colors.panel
		for _, refresh in updaters do
			refresh(profile.pose or Config.shop.randomPose)
		end
	end)

	return function(phase)
		screen.Enabled = phase == "lobby"
		if phase ~= "lobby" then
			panel.Visible = false
		end
	end
end

return ShopScreen
