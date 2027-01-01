--!strict
-- Panneau du salon avec les joueurs qui ont gagné le plus de parties.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local SalonBoard = require(script.Parent.SalonBoard)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local COLUMNS = 2
local ROW_HEIGHT = 40
local TOP = 92
-- Or, argent et bronze.
local MEDALS =
	{ Color3.fromRGB(255, 205, 70), Color3.fromRGB(205, 215, 225), Color3.fromRGB(220, 150, 95) }

local RankingBoard = {}

function RankingBoard.create(playerGui: Instance): (rows: { Net.RankingRow }) -> ()
	local texts = TextController.get()
	local gui = SalonBoard.create(playerGui, "Ranking")
	SalonBoard.addText(
		gui,
		texts.boardRankingTitle,
		UDim2.new(1, -48, 0, 60),
		UDim2.fromOffset(24, 18),
		44
	)
	local empty = SalonBoard.addText(
		gui,
		texts.boardRankingEmpty,
		UDim2.new(1, -48, 0, 120),
		UDim2.fromOffset(24, TOP),
		32
	)
	empty.Font = Enum.Font.GothamMedium
	empty.TextYAlignment = Enum.TextYAlignment.Top

	local lines: { TextLabel } = {}
	local perColumn = math.ceil(Config.leaderboard.size / COLUMNS)
	for index = 1, Config.leaderboard.size do
		local column, row = (index - 1) // perColumn, (index - 1) % perColumn
		local line = SalonBoard.addText(
			gui,
			"",
			UDim2.new(1 / COLUMNS, -36, 0, ROW_HEIGHT),
			UDim2.new(column / COLUMNS, 24, 0, TOP + row * ROW_HEIGHT),
			28
		)
		line.TextColor3 = MEDALS[index] or Theme.colors.text
		table.insert(lines, line)
	end

	local own = SalonBoard.addText(gui, "", UDim2.new(1, -48, 0, 40), UDim2.new(0, 24, 1, -52), 30)
	own.TextColor3 = Theme.colors.fire
	ProfileController.onChange(function(profile)
		own.Text = string.format(texts.boardRankingOwn, profile.wins)
	end)

	return function(rows)
		empty.Visible = #rows == 0
		for index, line in lines do
			local row = rows[index]
			line.Text = if row then `{index}. {row.name} · {row.wins}` else ""
		end
	end
end

return RankingBoard
