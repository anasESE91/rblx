--!strict
-- Panneaux du salon : les règles du jeu, dans la langue du joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local SalonBoard = require(script.Parent.SalonBoard)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

type Rule = { board: string, title: string, text: string, color: Color3 }

local RuleBoards = {}

local function createBoard(playerGui: Instance, index: number, rule: Rule)
	local gui = SalonBoard.create(playerGui, rule.board)
	local number =
		Theme.createLabel(UDim2.fromOffset(70, 70), UDim2.fromOffset(24, 22), Vector2.zero)
	number.BackgroundColor3 = rule.color
	number.BackgroundTransparency = 0
	number.Text = tostring(index)
	number.TextSize = 46
	number.Parent = gui
	SalonBoard.addText(gui, rule.title, UDim2.new(1, -136, 0, 70), UDim2.fromOffset(112, 22), 44)
	local text = SalonBoard.addText(
		gui,
		rule.text,
		UDim2.new(1, -48, 1, -128),
		UDim2.fromOffset(24, 110),
		36
	)
	text.Font = Enum.Font.GothamMedium
	text.TextYAlignment = Enum.TextYAlignment.Top
end

function RuleBoards.create(playerGui: Instance)
	local texts = TextController.get()
	local rules: { Rule } = {
		{
			board = "Goal",
			title = string.format(texts.boardGoalTitle, Config.match.nights),
			text = texts.boardGoalText,
			color = Theme.colors.fire,
		},
		{
			board = "Danger",
			title = texts.boardDangerTitle,
			text = texts.boardDangerText,
			color = Theme.colors.action,
		},
		{
			board = "Clone",
			title = texts.boardCloneTitle,
			text = texts.boardCloneText,
			color = Theme.colors.danger,
		},
		{
			board = "Vote",
			title = texts.boardVoteTitle,
			text = texts.boardVoteText,
			color = Theme.colors.action,
		},
		{
			board = "Win",
			title = texts.boardWinTitle,
			text = texts.boardWinText,
			color = Theme.colors.active,
		},
	}
	for index, rule in rules do
		createBoard(playerGui, index, rule)
	end
end

return RuleBoards
