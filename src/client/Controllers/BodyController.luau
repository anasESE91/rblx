--!strict
-- Affiche les corps gelés que le serveur a placés dans le PlayerGui, et les retire avec eux.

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
		if onShown and type(sentAt) == "number" then
			onShown(body, workspace:GetServerTimeNow() - sentAt)
		end
	end

	local function hide(received: Instance)
		local body = shown[received]
		if body then
			body:Destroy()
			shown[received] = nil
		end
	end

	playerGui.ChildAdded:Connect(show)
	playerGui.ChildRemoved:Connect(hide)
	for _, child in playerGui:GetChildren() do
		task.spawn(show, child)
	end
end

return BodyController
