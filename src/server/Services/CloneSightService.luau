--!strict
-- Dit à un rôdeur, et à lui seul, quels joueurs proches sont déjà des clones. C'est le seul message
-- qui donne le rôle d'un autre joueur pendant la partie : voir docs/ARCHITECTURE.md, section 8.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CloneSight = require(ServerScriptService.Server.Domain.CloneSight)
local Config = require(ReplicatedStorage.Shared.Config)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local MovementService = require(ServerScriptService.Server.Services.MovementService)
local NetService = require(ServerScriptService.Server.Services.NetService)
local ReplacementService = require(ServerScriptService.Server.Services.ReplacementService)
local Roster = require(ServerScriptService.Server.Domain.Roster)

local CloneSightService = {}

local roster = MatchService.roster
-- Dernière liste envoyée à chaque joueur, en une ligne. Absente si elle était vide.
local lastSent: { [Player]: string } = {}

local function getRole(userId: number): Roster.Role?
	local participant = roster.get(userId)
	return if participant then participant.role else nil
end

local function send(player: Player, clones: { number })
	local line = table.concat(clones, ",")
	if line ~= (lastSent[player] or "") then
		lastSent[player] = if line == "" then nil else line
		NetService.sendTo(player, "NearbyClones", clones)
	end
end

local function update()
	local phase = MatchService.getPhase()
	local people = if phase == "night" then ReplacementService.listPeople() else {}
	for _, player in Players:GetPlayers() do
		local clones: { number } = {}
		-- Un tricheur ne doit pas faire le tour de la carte en se téléportant.
		if getRole(player.UserId) == "prowler" and MovementService.isTrusted(player) then
			clones = CloneSight.list({
				phase = phase,
				viewerId = player.UserId,
				people = people,
				getRole = getRole,
			}, Config.cloneSight.distance)
		end
		send(player, clones)
	end
end

function CloneSightService.start()
	Players.PlayerRemoving:Connect(function(player)
		lastSent[player] = nil
	end)
	task.spawn(function()
		while true do
			-- Dans un fil à part : une erreur ne doit pas arrêter les contrôles suivants.
			task.spawn(update)
			task.wait(Config.cloneSight.checkSeconds)
		end
	end)
end

return CloneSightService
