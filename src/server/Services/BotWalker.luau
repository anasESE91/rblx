--!strict
-- Fait marcher un robot : il suit un chemin qui contourne les arbres et les murs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BotBody = require(ServerScriptService.Server.Services.BotBody)
local Config = require(ReplicatedStorage.Shared.Config)
local PathGrid = require(ServerScriptService.Server.Domain.PathGrid)

type Point = PathGrid.Point

export type Walker = {
	-- `isOutside` : sans passer par le chalet, interdit aux rôdeurs.
	goTo: (target: Point, isOutside: boolean) -> (),
	stop: () -> (),
	-- À appeler souvent.
	update: () -> (),
}

-- Hauteurs entre lesquelles un objet gêne quelqu'un qui marche.
local STEP_HEIGHT = 1
local HEAD_HEIGHT = 5
-- Un point du chemin est atteint à cette distance.
local NEAR = 2
-- Une cible qui a bougé d'autant demande un nouveau chemin, au plus une fois par `REPATH_SECONDS`.
local MOVED = 4
local REPATH_SECONDS = 0.8
-- Sans avancer pendant ce temps, il cherche un autre chemin et saute.
local STUCK_SECONDS = 1.5

local BotWalker = {}

local everywhere: PathGrid.Grid? = nil
local outside: PathGrid.Grid? = nil

local function getDistance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Place prise au sol par un objet, ou nil s'il ne gêne pas.
local function getBox(item: BasePart): PathGrid.Box?
	local right, up, look = item.CFrame.RightVector, item.CFrame.UpVector, item.CFrame.LookVector
	local half, at = item.Size / 2, item.Position
	local height = math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z
	if at.Y - height > HEAD_HEIGHT or at.Y + height < STEP_HEIGHT then
		return nil
	end
	if math.abs(up.Y) > 0.99 then
		local turn = math.atan2(-right.Z, right.X)
		return { x = at.X, z = at.Z, halfX = half.X, halfZ = half.Z, turn = turn }
	end
	return {
		x = at.X,
		z = at.Z,
		halfX = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
		halfZ = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z,
		turn = 0,
	}
end

-- À appeler une fois. La carte ne bouge pas pendant le jeu.
function BotWalker.start()
	local map = workspace:WaitForChild("Map")
	local ground = map:WaitForChild("Ground") :: BasePart
	local settings = Config.bots
	local reach = math.max(ground.Size.X, ground.Size.Z) / 2
	local all = PathGrid.new(reach, settings.cellSize)
	local noChalet = PathGrid.new(reach, settings.cellSize)
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") and item.CanCollide and item ~= ground then
			local box = getBox(item)
			if box then
				all.block(box, settings.margin)
				noChalet.block(box, settings.margin)
			end
		end
	end
	local chalet = map:WaitForChild("Zones"):WaitForChild("ChaletInside") :: BasePart
	noChalet.block({
		x = chalet.Position.X,
		z = chalet.Position.Z,
		halfX = chalet.Size.X / 2,
		halfZ = chalet.Size.Z / 2,
		turn = 0,
	}, settings.margin)
	everywhere, outside = all, noChalet
end

function BotWalker.create(character: Model): Walker
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local moves = BotBody.animate(character)
	local target: Point? = nil
	local grid: PathGrid.Grid? = nil
	local path: { Point } = {}
	local pathTarget: Point? = nil
	local nextPathAt = 0
	local lastPlace: Point = { x = root.Position.X, z = root.Position.Z }
	local lastMoveAt = os.clock()
	local isRunning = false

	local function setRunning(running: boolean)
		if running ~= isRunning then
			isRunning = running
			if moves then
				if running then
					moves.run:Play(0.15)
				else
					moves.run:Stop(0.2)
				end
			end
			if not running then
				humanoid:MoveTo(root.Position)
			end
		end
	end

	local walker = {} :: Walker

	function walker.goTo(at, isOutside)
		target = at
		grid = if isOutside then outside else everywhere
	end

	function walker.stop()
		target = nil
		pathTarget = nil
		table.clear(path)
		setRunning(false)
	end

	function walker.update()
		local now = os.clock()
		local here = { x = root.Position.X, z = root.Position.Z }
		local goal, currentGrid = target, grid
		if not goal or not currentGrid then
			return
		end
		local hasMoved = not pathTarget or getDistance(pathTarget, goal) > MOVED
		local isStuck = #path > 0 and now - lastMoveAt > STUCK_SECONDS
		if (hasMoved or isStuck) and now >= nextPathAt then
			nextPathAt = now + REPATH_SECONDS
			path = currentGrid.find(here, goal) or {}
			pathTarget = goal
			if isStuck then
				humanoid.Jump = true
				lastMoveAt = now
			end
		end
		while #path > 0 and getDistance(here, path[1]) < NEAR do
			table.remove(path, 1)
		end
		if #path == 0 then
			lastMoveAt = now
			setRunning(false)
			return
		end
		if getDistance(here, lastPlace) > 1 or not isRunning then
			lastPlace = here
			lastMoveAt = now
		end
		setRunning(true)
		-- Redit souvent : Roblox abandonne un trajet après 8 secondes.
		humanoid:MoveTo(Vector3.new(path[1].x, root.Position.Y, path[1].z))
	end

	return walker
end

return BotWalker
