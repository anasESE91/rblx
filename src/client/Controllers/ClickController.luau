--!strict
-- Clic droit court dans le décor. Le même bouton gardé enfoncé tourne la caméra de Roblox, sauf à la
-- première personne : là, la souris tourne toujours la vue et vise le centre de l'écran.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Aim = require(ReplicatedStorage.Shared.Aim)
local Config = require(ReplicatedStorage.Shared.Config)

local RIGHT_BUTTON = Enum.UserInputType.MouseButton2

local ClickController = {}

-- `handler` reçoit la ligne qui part de la caméra et passe par la souris, ou par le centre de l'écran.
function ClickController.onRightClick(handler: (ray: Ray) -> ())
	local pressedAt: number? = nil
	local moved = 0
	local isCentered = false

	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == RIGHT_BUTTON then
			pressedAt = os.clock()
			moved = 0
			isCentered = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
		end
	end)
	-- Roblox immobilise la souris pendant que la caméra tourne : seul `Delta` dit qu'elle bouge.
	UserInputService.InputChanged:Connect(function(input)
		if
			pressedAt
			and not isCentered
			and input.UserInputType == Enum.UserInputType.MouseMovement
		then
			moved += Vector2.new(input.Delta.X, input.Delta.Y).Magnitude
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local start = pressedAt
		if input.UserInputType ~= RIGHT_BUTTON or not start then
			return
		end
		pressedAt = nil
		local camera = workspace.CurrentCamera
		if camera and Aim.isClick(os.clock() - start, moved, Config.attack) then
			local aim = if isCentered
				then camera.ViewportSize / 2
				else UserInputService:GetMouseLocation()
			handler(camera:ViewportPointToRay(aim.X, aim.Y))
		end
	end)
end

return ClickController
