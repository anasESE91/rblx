--!strict
-- Salon : bouton « Prêt », nombre de joueurs prêts, et joueurs manquants ou robots à venir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local ReadyController = require(script.Parent.Parent.Controllers.ReadyController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local LobbyScreen = {}

function LobbyScreen.create(playerGui: Instance): (state: Net.MatchState) -> ()
	local texts = TextController.get()

	local screen = Theme.createScreen("LobbyScreen", playerGui)
	screen.Enabled = false
	-- En bas au centre : entre le joystick et le bouton de saut d'un téléphone.
	local button = Theme.createButton(
		UDim2.fromOffset(Theme.mainButtonWidth, Theme.buttonHeight),
		UDim2.new(0.5, 0, 1, -16),
		Vector2.new(0.5, 1)
	)
	button.Parent = screen
	local counter = Theme.createLabel(
		UDim2.fromOffset(290, 32),
		UDim2.new(0.5, 0, 1, -16 - Theme.buttonHeight - 8),
		Vector2.new(0.5, 1)
	)
	counter.Parent = screen
	local level = Theme.createLabel(
		UDim2.fromOffset(240, 26),
		UDim2.new(0.5, 0, 1, -16 - Theme.buttonHeight - 48),
		Vector2.new(0.5, 1)
	)
	level.TextSize = 14
	level.Visible = false
	level.Parent = screen
	local notice =
		Theme.createLabel(UDim2.fromOffset(280, 52), UDim2.new(0.5, 0, 0, 82), Vector2.new(0.5, 0))
	notice.Text = texts.aborted
	notice.Visible = false
	notice.Parent = screen

	ProfileController.onChange(function(profile)
		level.Text = ProfileController.describe(profile)
		level.Visible = not notice.Visible
	end)
	button.Activated:Connect(ReadyController.toggle)
	ReadyController.onChange(function(isReady)
		button.Text = if isReady then texts.cancelReady else texts.ready
		button.BackgroundColor3 = if isReady then Theme.colors.active else Theme.colors.action
	end)

	return function(state)
		screen.Enabled = state.phase == "lobby"
		notice.Visible = state.aborted
		level.Visible = level.Text ~= "" and not state.aborted
		local count = string.format(texts.readyCount, state.readyCount, state.neededCount)
		counter.Text = if state.missingCount > 0
			then `{count} · {string.format(texts.missingPlayers, state.missingCount)}`
			elseif state.botCount > 0 then `{count} · {string.format(
				texts.withBots,
				state.botCount
			)}`
			else count
	end
end

return LobbyScreen
