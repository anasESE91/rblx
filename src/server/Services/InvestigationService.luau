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
local FrozenBodyModel = require(ReplicatedStorage.Shared.FrozenBody.FrozenBodyModel)
local FrozenIces = require(ReplicatedStorage.Shared.FrozenBody.FrozenIces)
local FrozenPoses = require(ReplicatedStorage.Shared.FrozenBody.FrozenPoses)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local PeopleService = require(ServerScriptService.Server.Services.PeopleService)
local PositionService = require(ServerScriptService.Server.Services.PositionService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)

type Body = {
	model: Model,
	-- Secret : reste sur le serveur.
	victimId: number?,
	position: Vector3,
	copies: { [Player]: Model },
	-- Témoins qui étaient tout près : ils ne doivent pas voir le corps surgir. Chacun le verra
	-- après s'être éloigné une fois.
	hiddenFrom: { [Player]: true },
}

local InvestigationService = {}

local bodies: { Body } = {}
local random = Random.new()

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
			if not distance or distance > Config.body.hideBeyond then
				body.hiddenFrom[player] = nil
			end
			local shouldSee = not body.hiddenFrom[player]
				and BodyVisibility.shouldSee(seesNow, distance, Config.body)
			if shouldSee and not seesNow then
				sendCopy(body, player)
			elseif not shouldSee then
				removeCopy(body, player)
			end
		end
	end
end

-- Un joueur pris en plein saut laisse un corps posé au sol, pas en l'air.
local function putOnGround(model: Model)
	local ignored: { Instance } = {}
	for _, person in PeopleService.list() do
		if person.Character then
			table.insert(ignored, person.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored

	local pivot = model:GetPivot()
	local ground = workspace:Raycast(pivot.Position, Vector3.new(0, -100, 0), params)
	if ground then
		local gap = FrozenBodyModel.getBottom(model) - ground.Position.Y
		model:PivotTo(pivot + Vector3.new(0, -gap, 0))
	end
end

-- Laisse une copie gelée du personnage à l'endroit `at`.
function InvestigationService.freeze(character: Model, at: CFrame, witnesses: { Player })
	local victim = PeopleService.findByCharacter(character)
	local player = if victim then PeopleService.asPlayer(victim) else nil
	local poseId = if player then ProgressionService.getChoice(player, "pose") else nil
	local iceId = if player then ProgressionService.getChoice(player, "ice") else nil
	local pose = FrozenPoses.pick(poseId, random:NextNumber())
	local model = FrozenBodyModel.create(character, pose, FrozenIces.find(iceId))
	model:PivotTo(at)
	putOnGround(model)
	local hiddenFrom: { [Player]: true } = {}
	for _, witness in witnesses do
		hiddenFrom[witness] = true
	end
	local body: Body = {
		model = model,
		victimId = if victim then victim.UserId else nil,
		position = model:GetPivot().Position,
		copies = {},
		hiddenFrom = hiddenFrom,
	}
	table.insert(bodies, body)
end

-- Ceux dont le corps est visible depuis `position`. Sert aux robots, qui n'ont pas d'écran.
function InvestigationService.listVictims(position: Vector3): { number }
	local victims = {}
	for _, body in bodies do
		local isNear = (body.position - position).Magnitude <= Config.body.showWithin
		if body.victimId and isNear then
			table.insert(victims, body.victimId)
		end
	end
	return victims
end

local function removeAllBodies()
	for _, body in bodies do
		for player in table.clone(body.copies) do
			removeCopy(body, player)
		end
		body.model:Destroy()
	end
	table.clear(bodies)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(FrozenBodyModel.allowCopy)
	if player.Character then
		FrozenBodyModel.allowCopy(player.Character)
	end
end

function InvestigationService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, body in bodies do
			removeCopy(body, player)
			body.hiddenFrom[player] = nil
		end
	end)
	-- Les corps restent jusqu'à l'écran de fin, puis disparaissent avant la partie suivante.
	MatchService.onPhase(function(state)
		if state.phase == "lobby" then
			removeAllBodies()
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
