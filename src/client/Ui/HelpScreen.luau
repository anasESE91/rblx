--!strict
-- Explication du jeu en trois phrases, au salon, tant que le joueur n'a fini aucune partie.

local ProfileController = require(script.Parent.Parent.Controllers.ProfileController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local TOP = Vector2.new(0.5, 0)

local HelpScreen = {}

-- Renvoie la fonction à appeler à chaque changement de phase.
function HelpScreen.create(playerGui: Instance): (phase: string) -> ()
	local texts = TextController.get()

	local screen = Theme.createScreen("HelpScreen", playerGui)
	screen.DisplayOrder = 7
	local panel = Theme.createPanel("HelpPanel")
	panel.Parent = screen
	local title = Theme.createLabel(UDim2.new(1, 0, 0, 30), UDim2.new(0.5, 0, 0, 4), TOP)
	title.BackgroundTransparency = 1
	title.TextSize = 22
	title.Text = texts.helpTitle
	title.Parent = panel

	local steps = {
		{ texts.helpDanger, Theme.colors.danger },
		{ texts.helpVote, Theme.colors.action },
		{ texts.helpWin, Theme.colors.active },
	}
	for index, step in steps do
		local top = 36 + (index - 1) * 45
		local number =
			Theme.createLabel(UDim2.fromOffset(32, 32), UDim2.fromOffset(8, top + 5), Vector2.zero)
		number.BackgroundColor3 = step[2] :: Color3
		number.BackgroundTransparency = 0
		number.Text = tostring(index)
		number.Parent = panel
		local line =
			Theme.createLabel(UDim2.new(1, -54, 0, 42), UDim2.fromOffset(48, top), Vector2.zero)
		line.BackgroundTransparency = 1
		line.TextSize = 15
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Text = step[1] :: string
		line.Parent = panel
	end

	local skipButton = Theme.createButton(UDim2.fromOffset(200, 44), UDim2.new(0.5, 0, 0, 173), TOP)
	skipButton.Text = texts.skipHelp
	skipButton.Parent = panel

	local isInLobby = false
	local isNeeded = false
	local isSkipped = false
	local function update()
		panel.Visible = isInLobby and isNeeded and not isSkipped
	end
	skipButton.Activated:Connect(function()
		isSkipped = true
		update()
	end)
	ProfileController.onChange(function(profile)
		isNeeded = profile.isNew
		update()
	end)

	return function(phase)
		isInLobby = phase == "lobby"
		update()
	end
end

return HelpScreen
