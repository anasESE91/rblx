--!strict
-- Panneaux du salon : les règles du jeu, dans la langue du joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local PIXELS_PER_STUD = 50

type Rule = { board: string, title: string, text: string, color: Color3 }

local RuleBoards = {}

-- Le texte rétrécit s'il ne tient pas, au lieu d'être coupé.
local function addText(parent: Instance, text: string, size: UDim2, place: UDim2, maxSize: number)
	local label = Theme.createLabel(size, place, Vector2.zero)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	label.Parent = parent
	return label
end

local function createBoard(index: number, rule: Rule): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = `RuleBoard{rule.board}`
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false

	local number =
		Theme.createLabel(UDim2.fromOffset(70, 70), UDim2.fromOffset(24, 22), Vector2.zero)
	number.BackgroundColor3 = rule.color
	number.BackgroundTransparency = 0
	number.Text = tostring(index)
	number.TextSize = 46
	number.Parent = gui
	addText(gui, rule.title, UDim2.new(1, -136, 0, 70), UDim2.fromOffset(112, 22), 44)
	local text = addText(gui, rule.text, UDim2.new(1, -48, 1, -128), UDim2.fromOffset(24, 110), 36)
	text.Font = Enum.Font.GothamMedium
	text.TextYAlignment = Enum.TextYAlignment.Top
	return gui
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
	local guis: { [string]: SurfaceGui } = {}
	for index, rule in rules do
		local gui = createBoard(index, rule)
		gui.Parent = playerGui
		guis[rule.board] = gui
	end

	-- Roblox peut retirer un panneau lointain puis le renvoyer : il faut alors rattacher son texte.
	local function attach(board: Instance)
		if guis[board.Name] and board:IsA("BasePart") then
			guis[board.Name].Adornee = board
		end
	end
	local boards = workspace:WaitForChild("Map"):WaitForChild("Salon"):WaitForChild("Boards")
	boards.ChildAdded:Connect(attach)
	for _, board in boards:GetChildren() do
		attach(board)
	end
end

return RuleBoards
