--!strict
-- Corps gelés : le serveur les garde pour lui et n'en donne une copie qu'aux joueurs proches.
--
-- La copie est placée dans le PlayerGui du joueur, le seul endroit que Roblox n'envoie qu'à lui.
-- Un corps placé dans le Workspace du serveur serait lisible par un tricheur à l'autre bout de
-- la carte.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BodyVisibility = require(ServerScriptService.Server.Domain.BodyVisibility)
local Config = require(ReplicatedStorage.Shared.Config)
local FrozenBodyModel = require(ServerScriptService.Server.Services.FrozenBodyModel)
local PositionService = require(ServerScriptService.Server.Services.PositionService)

type Body = {
	model: Model,
	position: Vector3,
	copies: { [Player]: Model },
}

local InvestigationService = {}

local bodies: { Body } = {}

local function distanceTo(player: Player, position: Vector3): number?
	local playerPosition = PositionService.getPosition(player)
	return if playerPosition then (playerPosition - position).Magnitude else nil
end

local function sendCopy(body: Body, player: Player)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	local copy = body.model:Clone() :: Model
	-- Permet au joueur d'attendre toutes les pièces et de mesurer le temps d'affichage.
	copy:SetAttribute("PieceCount", #copy:GetDescendants())
	copy:SetAttribute("SentAt", workspace:GetServerTimeNow())
	copy.Parent = playerGui
	body.copies[player] = copy
end

local function removeCopy(body: Body, player: Player)
	local copy = body.copies[player]
	if copy then
		copy:Destroy()
		body.copies[player] = nil
	end
end

local function updateCopies()
	for _, body in bodies do
		for _, player in Players:GetPlayers() do
			local copy = body.copies[player]
			-- Roblox vide le PlayerGui quand un joueur réapparaît : la copie est alors à renvoyer.
			local seesNow = copy ~= nil and copy.Parent ~= nil
			local distance = distanceTo(player, body.position)
			local shouldSee = BodyVisibility.shouldSee(seesNow, distance, Config.body)
			if shouldSee and not seesNow then
				sendCopy(body, player)
			elseif not shouldSee then
				removeCopy(body, player)
			end
		end
	end
end

function InvestigationService.freeze(character: Model)
	local model = FrozenBodyModel.create(character)
	local body: Body = {
		model = model,
		position = model:GetPivot().Position,
		copies = {},
	}
	table.insert(bodies, body)
end

function InvestigationService.start()
	Players.PlayerRemoving:Connect(function(player)
		for _, body in bodies do
			removeCopy(body, player)
		end
	end)

	task.spawn(function()
		while true do
			updateCopies()
			task.wait(Config.body.checkSeconds)
		end
	end)
end

return InvestigationService
