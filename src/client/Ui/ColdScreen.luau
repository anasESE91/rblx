--!strict
-- Givre sur les bords de l'écran. Il passe sous tous les autres écrans et laisse le centre libre.

local Theme = require(script.Parent.Theme)

local FROST = Color3.fromRGB(206, 232, 255)
-- Largeur du givre au plus fort, en part du petit côté de l'écran.
local DEPTH = 0.25
-- Transparence du givre au bord de l'écran, au plus fort.
local EDGE_TRANSPARENCY = 0.35
-- Le givre s'éclaircit un peu à chaque battement : assez peu pour ne pas clignoter.
local PULSE = 0.12

-- Côté de l'écran, et sens du dégradé, du bord vers le centre.
local EDGES = {
	{ anchor = Vector2.new(0, 0), isWide = true, turn = 90 },
	{ anchor = Vector2.new(0, 1), isWide = true, turn = -90 },
	{ anchor = Vector2.new(0, 0), isWide = false, turn = 0 },
	{ anchor = Vector2.new(1, 0), isWide = false, turn = 180 },
}
-- Aiguilles de glace qui partent de chaque coin : angle en degrés, et longueur en part du givre.
local NEEDLES = { { 9, 1.5 }, { 23, 1.15 }, { 38, 1.6 }, { 52, 1.25 }, { 66, 1.55 }, { 81, 1.2 } }
local CORNERS = { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }

local ColdScreen = {}

local function createFrost(screen: ScreenGui, turn: number): (Frame, UIGradient)
	local frost = Instance.new("Frame")
	frost.BackgroundColor3 = FROST
	frost.BorderSizePixel = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = turn
	gradient.Parent = frost
	frost.Parent = screen
	return frost, gradient
end

-- Renvoie la fonction qui dessine le givre : sa force et le battement de cœur, de 0 à 1.
function ColdScreen.create(playerGui: Instance): (level: number, pulse: number) -> ()
	local screen = Theme.createScreen("ColdScreen", playerGui)
	screen.DisplayOrder = -1
	screen.IgnoreGuiInset = true
	screen.Enabled = false

	local gradients: { UIGradient } = {}
	local edges: { { frost: Frame, isWide: boolean } } = {}
	for _, edge in EDGES do
		local frost, gradient = createFrost(screen, edge.turn)
		frost.AnchorPoint = edge.anchor
		frost.Position = UDim2.fromScale(edge.anchor.X, edge.anchor.Y)
		table.insert(gradients, gradient)
		table.insert(edges, { frost = frost, isWide = edge.isWide })
	end

	local needles: { { frost: Frame, corner: Vector2, way: Vector2, length: number } } = {}
	for _, corner in CORNERS do
		for _, needle in NEEDLES do
			local angle = math.rad(needle[1])
			-- Du coin vers le centre de l'écran.
			local way = Vector2.new(
				math.cos(angle) * (1 - 2 * corner.X),
				math.sin(angle) * (1 - 2 * corner.Y)
			)
			local frost, gradient = createFrost(screen, 0)
			frost.AnchorPoint = Vector2.new(0.5, 0.5)
			frost.Rotation = math.deg(math.atan2(way.Y, way.X))
			table.insert(gradients, gradient)
			table.insert(needles, { frost = frost, corner = corner, way = way, length = needle[2] })
		end
	end

	return function(level, pulse)
		screen.Enabled = level > 0
		if level <= 0 then
			return
		end
		local size = screen.AbsoluteSize
		local depth = DEPTH * level * math.min(size.X, size.Y)
		local edgeTransparency =
			math.clamp(1 - (1 - EDGE_TRANSPARENCY) * level - PULSE * pulse * level, 0, 1)
		local fade = NumberSequence.new(edgeTransparency, 1)
		for _, gradient in gradients do
			gradient.Transparency = fade
		end
		for _, edge in edges do
			edge.frost.Size = if edge.isWide
				then UDim2.new(1, 0, 0, depth)
				else UDim2.new(0, depth, 1, 0)
		end
		for _, needle in needles do
			local length = depth * needle.length
			local middle = needle.corner * size + needle.way * (length / 2)
			needle.frost.Position = UDim2.fromOffset(middle.X, middle.Y)
			needle.frost.Size = UDim2.fromOffset(length, 3)
		end
	end
end

return ColdScreen
