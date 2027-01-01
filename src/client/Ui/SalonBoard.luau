--!strict
-- Texte posé sur un panneau en bois du salon. Il vient de l'appareil du joueur, dans sa langue.

local Theme = require(script.Parent.Theme)

local PIXELS_PER_STUD = 50

local SalonBoard = {}

-- Le texte rétrécit s'il ne tient pas, au lieu d'être coupé.
function SalonBoard.addText(
	parent: Instance,
	text: string,
	size: UDim2,
	place: UDim2,
	maxSize: number
): TextLabel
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

-- `boardName` : nom du panneau dans la carte.
function SalonBoard.create(playerGui: Instance, boardName: string): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = `{boardName}Board`
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	-- Roblox peut retirer un panneau lointain puis le renvoyer : il faut alors rattacher son texte.
	local function attach(board: Instance)
		if board.Name == boardName and board:IsA("BasePart") then
			gui.Adornee = board
		end
	end
	local boards = workspace:WaitForChild("Map"):WaitForChild("Salon"):WaitForChild("Boards")
	boards.ChildAdded:Connect(attach)
	for _, board in boards:GetChildren() do
		attach(board)
	end
	return gui
end

return SalonBoard
