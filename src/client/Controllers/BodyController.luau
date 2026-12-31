--!strict
-- Affiche les corps gelés que le serveur a placés dans le PlayerGui, et les retire avec eux.
-- Ils apparaissent et disparaissent en fondu, comme s'ils sortaient de la tempête.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type OnShown = (body: Model, seconds: number) -> ()

local BodyController = {}

-- Un modèle peut arriver en plusieurs fois : on attend le compte annoncé par le serveur.
local function waitForPieces(received: Model, pieceCount: number)
	local deadline = os.clock() + Config.body.receiveSeconds
	while #received:GetDescendants() < pieceCount do
		if os.clock() > deadline then
			local count = #received:GetDescendants()
			warn(`[Remplacé] Corps incomplet : {count} pièces sur {pieceCount}`)
			return
		end
		task.wait()
	end
end

-- `from` et `to` : 0 invisible, 1 normal.
local function fade(body: Model, from: number, to: number)
	local frost = body:FindFirstChild("Frost") :: Highlight?
	local startedAt = os.clock()
	local progress = 0
	while progress < 1 and body.Parent do
		progress = math.min(1, (os.clock() - startedAt) / Config.body.fadeSeconds)
		local visible = from + (to - from) * progress
		for _, item in body:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then
				item.LocalTransparencyModifier = 1 - visible
			end
		end
		if frost then
			frost.FillTransparency = 1 - (1 - Config.body.frostTransparency) * visible
		end
		task.wait()
	end
end

-- Distance entre le joueur et un point. Très grande s'il n'a pas de personnage.
local function getDistance(point: Vector3): number
	local character = Players.LocalPlayer.Character
	return if character then (character:GetPivot().Position - point).Magnitude else math.huge
end

-- De loin, toutes les glaces se ressemblent : une glace achetée ne montre sa couleur que de près.
local function revealIce(body: Model)
	local plain = Color3.fromHex(Config.body.iceColor)
	local paints: { { item: any, property: string, color: Color3 } } = {}
	for _, item in body:GetChildren() do
		if item.Name == "Ice" and item:IsA("BasePart") then
			table.insert(paints, { item = item, property = "Color", color = item.Color })
		elseif item:IsA("Highlight") then
			table.insert(paints, { item = item, property = "FillColor", color = item.FillColor })
		end
	end
	local from, full = Config.body.iceRevealFrom, Config.body.iceRevealFull
	local point = body:GetPivot().Position
	while body.Parent do
		local nearness = math.clamp((from - getDistance(point)) / (from - full), 0, 1)
		for _, paint in paints do
			paint.item[paint.property] = plain:Lerp(paint.color, nearness)
		end
		task.wait(0.1)
	end
end

function BodyController.start(onShown: OnShown)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local shown: { [Instance]: Model } = {}

	local container = Instance.new("Folder")
	container.Name = "NearbyBodies"
	container.Parent = workspace

	local function show(received: Instance)
		local pieceCount = received:GetAttribute("PieceCount")
		local sentAt = received:GetAttribute("SentAt")
		if not received:IsA("Model") or type(pieceCount) ~= "number" then
			return
		end
		waitForPieces(received, pieceCount)
		-- Le joueur a pu s'éloigner pendant l'attente.
		if received.Parent ~= playerGui then
			return
		end

		local body = received:Clone() :: Model
		body.Parent = container
		shown[received] = body
		task.spawn(fade, body, 0, 1)
		task.spawn(revealIce, body)
		if type(sentAt) == "number" then
			onShown(body, workspace:GetServerTimeNow() - sentAt)
		end
	end

	local function hide(received: Instance)
		local body = shown[received]
		if body then
			shown[received] = nil
			fade(body, 1, 0)
			body:Destroy()
		end
	end

	playerGui.ChildAdded:Connect(show)
	playerGui.ChildRemoved:Connect(hide)
	for _, child in playerGui:GetChildren() do
		task.spawn(show, child)
	end
end

return BodyController
