--!strict
-- Écran de fin : qui gagne, qui a été remplacé et quand, et un bouton pour rejouer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local ReadyController = require(script.Parent.Parent.Controllers.ReadyController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TOP = Vector2.new(0.5, 0)

local ResultScreen = {}

function ResultScreen.create(playerGui: Instance)
	local texts = TextController.get()

	local screen = Theme.createScreen("ResultScreen", playerGui)
	screen.DisplayOrder = 6
	local panel = Theme.createPanel("ResultPanel")
	panel.Parent = screen

	local title = Theme.createLabel(UDim2.new(1, 0, 0, 30), UDim2.new(0.5, 0, 0, 4), TOP)
	title.BackgroundTransparency = 1
	title.TextSize = 22
	title.Parent = panel
	local reason = Theme.createLabel(UDim2.new(1, 0, 0, 18), UDim2.new(0.5, 0, 0, 34), TOP)
	reason.BackgroundTransparency = 1
	reason.TextSize = 14
	reason.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Name = "Stories"
	list.Size = UDim2.new(1, -8, 1, -108)
	list.Position = UDim2.fromOffset(4, 56)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -6, 0, 36)
	grid.CellPadding = UDim2.fromOffset(4, 4)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local replayButton =
		Theme.createButton(UDim2.new(0.5, -6, 0, 44), UDim2.new(1, -4, 1, -4), Vector2.one)
	replayButton.Parent = panel
	local progress =
		Theme.createLabel(UDim2.new(0.5, -6, 0, 44), UDim2.new(0, 4, 1, -4), Vector2.new(0, 1))
	progress.BackgroundTransparency = 1
	progress.TextSize = 14
	progress.Parent = panel
	ProfileController.onChange(function(profile)
		if profile.gainedXp then
			local gained = string.format(texts.gained, profile.gainedXp)
			progress.Text = `{gained}\n{ProfileController.describe(profile)}`
		end
	end)
	replayButton.Activated:Connect(ReadyController.toggle)
	ReadyController.onChange(function(isReady)
		replayButton.Text = if isReady then texts.cancelReady else texts.replay
		replayButton.BackgroundColor3 = if isReady then Theme.colors.active else Theme.colors.action
	end)

	local function describe(story: Net.Story): string
		local parts = {}
		if story.replacedNight then
			table.insert(parts, string.format(texts.storyReplaced, story.replacedNight))
		end
		if story.exiledDay then
			table.insert(parts, string.format(texts.storyExiled, story.exiledDay))
		end
		if story.hasLeft then
			table.insert(parts, texts.storyLeft)
		end
		if #parts > 0 then
			return table.concat(parts, " · ")
		end
		return if story.isProwler then texts.storyProwler else texts.storyHuman
	end

	local function addStory(story: Net.Story, order: number)
		local row = Theme.createLabel(UDim2.new(), UDim2.new(), Vector2.zero)
		row.Name = "Story"
		row.Text = ""
		row.LayoutOrder = order
		row.BackgroundColor3 = if story.replacedNight
			then Theme.colors.danger
			else Theme.colors.active
		row.BackgroundTransparency = 0.5
		for index, text in { story.name, describe(story) } do
			local line = Theme.createLabel(
				UDim2.new(1, -8, 0, 18),
				UDim2.new(0.5, 0, 0, (index - 1) * 18),
				TOP
			)
			line.BackgroundTransparency = 1
			line.TextSize = if index == 1 then 14 else 13
			line.TextWrapped = false
			line.TextTruncate = Enum.TextTruncate.AtEnd
			line.Text = text
			line.Parent = row
		end
		row.Parent = list
	end

	local result = {}

	function result.show(outcome: Net.MatchResult)
		-- Les points de cette partie arrivent juste après.
		progress.Text = ""
		local humansWin = outcome.winner == "humans"
		title.Text = if humansWin then texts.humansWin else texts.clonesWin
		title.TextColor3 = if humansWin then Theme.colors.fire else Theme.colors.danger
		reason.Text = string.format(
			if outcome.isFireBurning then texts.reasonFireOn else texts.reasonFireOut,
			outcome.humanCount,
			outcome.cloneCount
		)
		for _, item in list:GetChildren() do
			if item:IsA("GuiObject") then
				item:Destroy()
			end
		end
		for index, story in outcome.stories do
			addStory(story, index)
		end
		panel.Visible = true
	end

	function result.setPhase(phase: string)
		if phase ~= "result" then
			panel.Visible = false
		end
	end

	return result
end

return ResultScreen
