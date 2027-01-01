--!strict
-- Vote d'exil : un bouton ouvre la liste, une touche sur un joueur vote. Deux touches en tout.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bots = require(ReplicatedStorage.Shared.Bots)
local ChaletController = require(script.Parent.Parent.Controllers.ChaletController)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local NetController = require(script.Parent.Parent.Controllers.NetController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TOP = Vector2.new(0.5, 0)
local BOTTOM = Vector2.new(0.5, 1)
-- Sept joueurs tiennent sur deux lignes, sans défilement, sur le plus petit téléphone.
local CARD_SIZE = UDim2.fromOffset(98, 78)

local VoteScreen = {}

-- Portrait et pseudo d'un joueur, sur un seul grand bouton.
local function createCard(candidate: Net.Candidate, order: number): TextButton
	local card = Theme.createButton(CARD_SIZE, UDim2.new(), Vector2.zero)
	card.Name = "Candidate"
	card.Text = ""
	card.LayoutOrder = order

	local size, position = UDim2.fromOffset(50, 50), UDim2.new(0.5, 0, 0, 4)
	if Bots.isBotId(candidate.userId) then
		-- Un robot n'a pas de compte Roblox, donc pas de photo.
		local face = Theme.createLabel(size, position, TOP)
		face.Name = "Portrait"
		face.BackgroundTransparency = 1
		face.Text = "🤖"
		face.TextSize = 36
		face.Parent = card
	else
		local portrait = Instance.new("ImageLabel")
		portrait.Name = "Portrait"
		portrait.Size = size
		portrait.Position = position
		portrait.AnchorPoint = TOP
		portrait.BackgroundTransparency = 1
		portrait.Image = `rbxthumb://type=AvatarHeadShot&id={candidate.userId}&w=150&h=150`
		portrait.Parent = card
	end

	local name = Theme.createLabel(UDim2.new(1, -6, 0, 20), UDim2.new(0.5, 0, 1, -4), BOTTOM)
	name.BackgroundTransparency = 1
	name.TextSize = 13
	name.TextWrapped = false
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = candidate.name
	name.Parent = card
	return card
end

function VoteScreen.create(playerGui: Instance): (state: Net.VoteState) -> ()
	local texts = TextController.get()
	local canVote = false
	local progress = ""

	local screen = Theme.createScreen("VoteScreen", playerGui)
	-- La liste passe devant les autres écrans.
	screen.DisplayOrder = 5

	local openButton = Theme.createButton(
		UDim2.fromOffset(Theme.mainButtonWidth, Theme.buttonHeight),
		UDim2.new(0.5, 0, 1, -16),
		BOTTOM
	)
	openButton.Name = "OpenVote"
	openButton.TextSize = 17
	openButton.Visible = false
	openButton.Parent = screen

	local panel = Theme.createPanel("VotePanel")
	panel.Parent = screen

	local list = Instance.new("ScrollingFrame")
	list.Name = "Candidates"
	list.Size = UDim2.new(1, -8, 1, -56)
	list.Position = UDim2.fromOffset(4, 4)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = CARD_SIZE
	grid.CellPadding = UDim2.fromOffset(8, 6)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local skipButton =
		Theme.createButton(UDim2.fromOffset(180, 44), UDim2.new(0.5, 0, 1, -4), BOTTOM)
	skipButton.Text = texts.skipVote
	skipButton.TextSize = 16
	skipButton.Parent = panel

	local result = Theme.createLabel(UDim2.fromOffset(330, 40), UDim2.new(0.5, 0, 0, 106), TOP)
	result.TextSize = 17
	result.Visible = false
	result.Parent = screen

	local function castVote(targetUserId: number?)
		panel.Visible = false
		NetController.request("CastVote", targetUserId)
	end

	local function refresh()
		local isInside = ChaletController.isInside()
		if not (canVote and isInside) then
			panel.Visible = false
		end
		openButton.BackgroundColor3 = if canVote and isInside
			then Theme.colors.action
			else Theme.colors.panel
		openButton.Text = if not canVote
			then progress
			elseif isInside then `{texts.vote} · {progress}`
			else texts.voteOutside
		-- Libère la souris à la première personne, le temps de voter.
		openButton.Modal = openButton.Visible and canVote and isInside
	end

	skipButton.Activated:Connect(function()
		castVote(nil)
	end)
	openButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
		refresh()
	end)
	task.spawn(function()
		while true do
			if openButton.Visible then
				refresh()
			end
			task.wait(0.1)
		end
	end)

	-- La liste n'est refaite que si un joueur part : sinon, une touche pourrait se perdre
	-- au moment où quelqu'un d'autre vote.
	local shownIds = ""
	local function showCandidates(candidates: { Net.Candidate })
		local ids = ""
		for _, candidate in candidates do
			ids ..= `{candidate.userId} `
		end
		if ids == shownIds then
			return
		end
		shownIds = ids
		for _, item in list:GetChildren() do
			if item:IsA("GuiButton") then
				item:Destroy()
			end
		end
		for index, candidate in candidates do
			if candidate.userId ~= Players.LocalPlayer.UserId then
				local card = createCard(candidate, index)
				card.Activated:Connect(function()
					castVote(candidate.userId)
				end)
				card.Parent = list
			end
		end
	end

	return function(state)
		local voteCount = 0
		local isCandidate = false
		canVote = false
		for _, candidate in state.candidates do
			if candidate.hasVoted then
				voteCount += 1
			end
			if candidate.userId == Players.LocalPlayer.UserId then
				isCandidate = true
				canVote = state.isOpen and not candidate.hasVoted
			end
		end
		progress = string.format(texts.voteCount, voteCount, #state.candidates)
		openButton.Visible = state.isOpen and isCandidate
		panel.Visible = panel.Visible and canVote
		showCandidates(state.candidates)
		refresh()

		result.Visible = state.isFinished
		if state.isFinished then
			result.Text = if state.exiledName
				then string.format(texts.exiled, state.exiledName)
				else texts.nobodyExiled
			task.delay(Config.vote.resultSeconds, function()
				result.Visible = false
			end)
		end
	end
end

return VoteScreen
