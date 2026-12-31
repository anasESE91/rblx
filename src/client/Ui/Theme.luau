--!strict
-- Apparence commune des écrans.

local Theme = {}

Theme.colors = {
	panel = Color3.fromRGB(20, 30, 45),
	text = Color3.new(1, 1, 1),
	action = Color3.fromRGB(40, 110, 190),
	active = Color3.fromRGB(45, 140, 90),
	fire = Color3.fromRGB(255, 150, 60),
	danger = Color3.fromRGB(225, 70, 60),
}

-- Hauteur minimale d'un bouton facile à toucher au pouce.
Theme.buttonHeight = 56

function Theme.createScreen(name: string, parent: Instance): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.Parent = parent
	return screen
end

local function style(item: any, size: UDim2, position: UDim2, anchor: Vector2)
	item.Size = size
	item.Position = position
	item.AnchorPoint = anchor
	item.BackgroundColor3 = Theme.colors.panel
	item.BackgroundTransparency = 0.25
	item.TextColor3 = Theme.colors.text
	item.Font = Enum.Font.GothamBold
	item.TextSize = 20
	item.TextWrapped = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = item
end

function Theme.createLabel(size: UDim2, position: UDim2, anchor: Vector2): TextLabel
	local label = Instance.new("TextLabel")
	style(label, size, position, anchor)
	return label
end

function Theme.createButton(size: UDim2, position: UDim2, anchor: Vector2): TextButton
	local button = Instance.new("TextButton")
	style(button, size, position, anchor)
	button.BackgroundColor3 = Theme.colors.action
	button.BackgroundTransparency = 0
	return button
end

return Theme
