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
	-- Pseudo d'un clone, pour un rôdeur.
	clone = Color3.fromRGB(80, 180, 255),
}

-- Hauteur minimale d'un bouton facile à toucher au pouce.
Theme.buttonHeight = 56
-- Bouton en bas au centre : plus large, il passerait sous le bouton de saut d'un téléphone tenu droit.
Theme.mainButtonWidth = 170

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

-- Zone de boutons dans un panneau, trois par ligne, sous les `top` premiers pixels.
function Theme.createGrid(panel: GuiObject, top: number, cellHeight: number): Frame
	local area = Instance.new("Frame")
	area.Size = UDim2.new(1, -8, 1, -top - 4)
	area.Position = UDim2.fromOffset(4, top)
	area.BackgroundTransparency = 1
	area.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1 / 3, -4, 0, cellHeight)
	grid.CellPadding = UDim2.fromOffset(4, 4)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = area
	return area
end

-- Grand panneau opaque sous la barre de phase, qui passe devant les autres écrans.
function Theme.createPanel(name: string): TextLabel
	local panel =
		Theme.createLabel(UDim2.new(1, -16, 1, -42), UDim2.new(0.5, 0, 0, 38), Vector2.new(0.5, 0))
	panel.Name = name
	panel.Text = ""
	panel.BackgroundTransparency = 0
	-- Une touche entre deux boutons ne doit pas traverser le panneau.
	panel.Active = true
	panel.Visible = false
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(440, 330)
	limit.Parent = panel
	-- À la première personne, Roblox bloque la souris au centre : un bouton `Modal` la libère. Il ne
	-- l'est que panneau ouvert, car Roblox tient parfois compte d'un bouton dans un panneau caché.
	local mouseRelease = Instance.new("TextButton")
	mouseRelease.Name = "MouseRelease"
	mouseRelease.Size = UDim2.fromScale(1, 1)
	mouseRelease.BackgroundTransparency = 1
	mouseRelease.Text = ""
	mouseRelease.ZIndex = 0
	mouseRelease.AutoButtonColor = false
	mouseRelease.Selectable = false
	mouseRelease.Visible = false
	mouseRelease.Parent = panel
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		mouseRelease.Visible = panel.Visible
		mouseRelease.Modal = panel.Visible
	end)
	return panel
end

return Theme
