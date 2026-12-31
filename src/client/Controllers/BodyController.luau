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

function BodyController.start(onShown: OnShown?)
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
		if onShown and type(sentAt) == "number" then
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
