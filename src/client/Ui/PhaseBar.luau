--!strict
-- Phase en cours et temps restant, en haut de l'écran.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local PhaseBar = {}

function PhaseBar.create(playerGui: Instance): (state: Net.MatchState) -> ()
	local texts = TextController.get()
	local names: { [string]: string } = {
		lobby = texts.lobby,
		intro = texts.intro,
		day = texts.day,
		dawn = texts.dawn,
		result = texts.result,
	}
	local title = ""
	local endsAt: number? = nil

	local screen = Theme.createScreen("PhaseBar", playerGui)
	local label =
		Theme.createLabel(UDim2.fromOffset(280, 36), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	label.Parent = screen

	RunService.Heartbeat:Connect(function()
		if endsAt then
			local left = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
			label.Text = string.format("%s · %d:%02d", title, left // 60, left % 60)
		else
			label.Text = title
		end
	end)

	return function(state)
		title = if state.phase == "night"
			then string.format(texts.night, state.night, Config.match.nights)
			else names[state.phase] or ""
		endsAt = state.endsAt
	end
end

return PhaseBar
