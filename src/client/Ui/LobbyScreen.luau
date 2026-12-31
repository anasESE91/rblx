--!strict
-- Salon : bouton « Prêt » et nombre de joueurs prêts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetController = require(script.Parent.Parent.Controllers.NetController)
local Net = require(ReplicatedStorage.Shared.Net)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local LobbyScreen = {}

function LobbyScreen.create(playerGui: Instance): (state: Net.MatchState) -> ()
	local texts = TextController.get()
	local isReady = false

	local screen = Theme.createScreen("LobbyScreen", playerGui)
	screen.Enabled = false
	-- En bas au centre : entre le joystick et le bouton de saut d'un téléphone.
	local button = Theme.createButton(
		UDim2.fromOffset(200, Theme.buttonHeight),
		UDim2.new(0.5, 0, 1, -16),
		Vector2.new(0.5, 1)
	)
	button.Parent = screen
	local counter = Theme.createLabel(
		UDim2.fromOffset(200, 32),
		UDim2.new(0.5, 0, 1, -16 - Theme.buttonHeight - 8),
		Vector2.new(0.5, 1)
	)
	counter.Parent = screen
	local notice =
		Theme.createLabel(UDim2.fromOffset(280, 52), UDim2.new(0.5, 0, 0, 82), Vector2.new(0.5, 0))
	notice.Text = texts.aborted
	notice.Visible = false
	notice.Parent = screen

	local function showReady()
		button.Text = if isReady then texts.cancelReady else texts.ready
		button.BackgroundColor3 = if isReady then Theme.colors.active else Theme.colors.action
	end
	button.Activated:Connect(function()
		isReady = not isReady
		showReady()
		NetController.request("SetReady", isReady)
	end)
	showReady()

	return function(state)
		screen.Enabled = state.phase == "lobby"
		if state.phase ~= "lobby" then
			isReady = false
			showReady()
		end
		notice.Visible = state.aborted
		counter.Text = string.format(texts.readyCount, state.readyCount, state.neededCount)
	end
end

return LobbyScreen
