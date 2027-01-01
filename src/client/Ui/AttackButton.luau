--!strict
-- Attaque du clone et du rôdeur : clic droit sur un joueur, touche F, ou bouton « Geler » pour les
-- téléphones. Le bouton s'allume quand une cible semble possible.
-- C'est une aide : le serveur vérifie tout et ne répond pas à une demande refusée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Aim = require(ReplicatedStorage.Shared.Aim)
local ClickController = require(script.Parent.Parent.Controllers.ClickController)
local Config = require(ReplicatedStorage.Shared.Config)
local NearbyController = require(script.Parent.Parent.Controllers.NearbyController)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local KEY = Enum.KeyCode.F

local AttackButton = {}

-- Renvoie la cible la plus proche si personne d'autre n'est en vue.
local function findTarget(): Player?
	local witnesses = NearbyController.listWitnesses()
	if not witnesses or #witnesses ~= 1 then
		return nil
	end
	local only = witnesses[1]
	return if only.distance <= Config.attack.reach then only.player else nil
end

function AttackButton.create(screen: ScreenGui)
	local texts = TextController.get()
	local readyAt = 0
	local target: Player? = nil

	-- Avec un clavier, le bouton rappelle aussi comment attaquer sans lui.
	local hasKeyboard = UserInputService.KeyboardEnabled
	local readyText = if hasKeyboard
		then `{texts.freeze}\n<font size="14">{texts.freezeKeys}</font>`
		else texts.freeze

	-- À droite, au-dessus du bouton de saut des téléphones.
	local button = Theme.createButton(
		UDim2.fromOffset(if hasKeyboard then 140 else 100, Theme.buttonHeight),
		UDim2.new(1, -16, 0.5, 0),
		Vector2.new(1, 0.5)
	)
	button.Name = "AttackButton"
	button.RichText = true
	button.Visible = false
	button.Parent = screen

	local function refresh()
		local left = math.max(0, math.ceil(readyAt - workspace:GetServerTimeNow()))
		target = if left == 0 then findTarget() else nil
		button.Text = if left > 0 then `{texts.freeze} · {left}` else readyText
		button.BackgroundColor3 = if target then Theme.colors.danger else Theme.colors.panel
	end

	-- `ray` : où le joueur a cliqué. Sans lui, la cible est la seule personne à portée.
	local function attack(ray: Ray?)
		if not button.Visible then
			return
		end
		refresh()
		local position = if target then NearbyController.getPosition(target) else nil
		if not target or not position then
			return
		end
		local radius = Config.attack.clickRadius
		if not ray or Aim.isOnTarget(ray.Origin, ray.Direction, position, radius) then
			NetController.request("RequestFreeze", target.UserId)
		end
	end

	button.Activated:Connect(function()
		attack()
	end)
	ClickController.onRightClick(attack)
	UserInputService.InputBegan:Connect(function(input, isUsed)
		-- `isUsed` : le joueur écrit dans le chat.
		if input.KeyCode == KEY and not isUsed then
			attack()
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
