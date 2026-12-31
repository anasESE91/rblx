--!strict
-- Bouton « Geler » du clone et du rôdeur. Il s'allume quand une cible semble possible.
-- C'est une aide : le serveur vérifie tout et ne répond pas à une demande refusée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local AttackButton = {}

local function getPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Un rôdeur se reconnaît à son apparence. Il n'est ni une cible ni un témoin.
local function isProwler(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:FindFirstChild("ProwlerLook") ~= nil
end

-- Renvoie la cible la plus proche si personne d'autre n'est en vue.
local function findTarget(): Player?
	local here = getPosition(Players.LocalPlayer)
	if not here then
		return nil
	end
	local target: Player? = nil
	local others = 0
	for _, player in Players:GetPlayers() do
		local isOther = player ~= Players.LocalPlayer and not isProwler(player)
		local position = if isOther then getPosition(player) else nil
		if position then
			local distance = (position - here).Magnitude
			if distance <= Config.isolation.witnessDistance then
				others += 1
			end
			if distance <= Config.attack.reach then
				target = player
			end
		end
	end
	return if others == 1 then target else nil
end

function AttackButton.create(screen: ScreenGui)
	local texts = TextController.get()
	local readyAt = 0
	local target: Player? = nil

	-- À droite, au-dessus du bouton de saut des téléphones.
	local button = Theme.createButton(
		UDim2.fromOffset(100, Theme.buttonHeight),
		UDim2.new(1, -16, 0.5, 0),
		Vector2.new(1, 0.5)
	)
	button.Name = "AttackButton"
	button.Visible = false
	button.Parent = screen

	local function refresh()
		local left = math.max(0, math.ceil(readyAt - workspace:GetServerTimeNow()))
		target = if left == 0 then findTarget() else nil
		button.Text = if left > 0 then `{texts.freeze} · {left}` else texts.freeze
		button.BackgroundColor3 = if target then Theme.colors.danger else Theme.colors.panel
	end

	button.Activated:Connect(function()
		if target then
			NetController.request("RequestFreeze", target.UserId)
		end
	end)
	task.spawn(function()
		while true do
			if button.Visible then
				refresh()
			end
			task.wait(0.1)
		end
	end)

	local attackButton = {}

	function attackButton.setVisible(visible: boolean)
		if visible then
			refresh()
		end
		button.Visible = visible
	end

	function attackButton.setReadyAt(at: number)
		readyAt = at
	end

	return attackButton
end

return AttackButton
