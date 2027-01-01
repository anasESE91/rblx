--!strict
-- Passes achetés par chaque joueur. Roblox gère le paiement : le jeu ne voit jamais l'argent.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Shop = require(ServerScriptService.Server.Domain.Shop)

type Session = {
	owned: Shop.Owned,
	-- Vérifications en cours, par nom de produit. `true` : un achat vient d'être annoncé.
	checks: { [string]: boolean },
}

local ShopService = {}

local products = Shop.listProducts(Config.shop.passes, Config.shop.packs)
local sessions: { [Player]: Session } = {}
local listeners: { (player: Player) -> () } = {}

function ShopService.getOwned(player: Player): Shop.Owned
	local session = sessions[player]
	return if session then session.owned else {}
end

-- Un bonus sert dès l'achat, quel que soit le rôle du joueur : il ne trahit donc rien.
function ShopService.hasPerk(player: Player, name: string): boolean
	return ShopService.getOwned(player)[name] == true
end

-- `listener` est appelé quand un joueur reçoit un pass ou un pack.
function ShopService.onChange(listener: (player: Player) -> ())
	table.insert(listeners, listener)
end

local function give(player: Player, name: string)
	local session = sessions[player]
	local gives = products[name].gives
	if session and not Shop.hasAll(session.owned, gives) then
		for _, passName in gives do
			session.owned[passName] = true
		end
		for _, listener in listeners do
			listener(player)
		end
	end
end

-- Seule la réponse de Roblox donne un pass. Juste après un achat, elle peut rester « non » une
-- dizaine de secondes : avec `isAnnounced`, on redemande au lieu de s'arrêter au premier « non ».
local function check(player: Player, name: string, isAnnounced: boolean)
	local session = sessions[player]
	local product = products[name]
	if not session or Shop.hasAll(session.owned, product.gives) then
		return
	end
	local checks = session.checks
	if checks[name] ~= nil then
		checks[name] = checks[name] or isAnnounced
		return
	end
	checks[name] = isAnnounced
	local hasAnswer = false
	for _ = 1, Config.shop.maxTries do
		local ok, isOwned = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, product.passId)
		end)
		hasAnswer = ok
		if ok and isOwned then
			give(player, name)
		end
		if Shop.hasAll(session.owned, product.gives) or (ok and not checks[name]) then
			break
		end
		task.wait(Config.shop.retrySeconds)
		if sessions[player] ~= session then
			return
		end
	end
	checks[name] = nil
	if not hasAnswer then
		warn(`[Boutique] Roblox ne répond pas pour le pass {name}`)
	end
end

local function onPlayerAdded(player: Player)
	sessions[player] = { owned = {}, checks = {} }
	for name, product in products do
		if product.passId ~= 0 then
			task.spawn(check, player, name, false)
		end
	end
end

-- Pour tester dans Studio sans acheter.
function ShopService.giveAll(player: Player)
	for name in products do
		give(player, name)
	end
end

function ShopService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
	-- C'est l'appareil du joueur qui annonce la fin d'un achat : un tricheur peut l'inventer.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: any, passId, wasPurchased)
			local name = Shop.findProduct(products, passId)
			if wasPurchased and name then
				check(player, name, true)
			end
		end
	)
end

return ShopService
