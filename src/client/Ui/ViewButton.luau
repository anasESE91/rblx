--!strict
-- Change de vue : touche V, ou bouton pour les téléphones. À la première personne, la souris est
-- bloquée : avec un clavier, le bouton rappelle donc la touche.

local UserInputService = game:GetService("UserInputService")

local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local KEY = Enum.KeyCode.V
local HEIGHT = 44

local ViewButton = {}

function ViewButton.create(playerGui: Instance)
	local texts = TextController.get()
	local screen = Theme.createScreen("ViewButton", playerGui)
	-- À droite, au-dessus des boutons « Boutique » et « Lampe » du salon.
	local button = Theme.createButton(
		UDim2.fromOffset(100, HEIGHT),
		UDim2.new(1, -12, 0.5, -Theme.buttonHeight * 1.5 - 16),
		Vector2.one
	)
	button.BackgroundColor3 = Theme.colors.panel
	button.TextSize = 16
	button.Text = if UserInputService.KeyboardEnabled
		then `{texts.cameraView} ({KEY.Name})`
		else texts.cameraView
	button.Parent = screen

	button.Activated:Connect(CameraController.switchView)
	UserInputService.InputBegan:Connect(function(input, isUsed)
		-- `isUsed` : le joueur écrit dans le chat.
		if input.KeyCode == KEY and not isUsed then
			CameraController.switchView()
		end
	end)
end

return ViewButton
