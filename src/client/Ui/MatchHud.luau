--!strict
-- Haut de l'écran : phase et temps restant, feu, et un seul objectif.
-- Le contenu ne dépend jamais du rôle du joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Objective = require(ReplicatedStorage.Shared.Objective)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local WIDTH = 330
local TOP = Vector2.new(0.5, 0)

local MatchHud = {}

local function getFireLevel(): number
	local level = workspace:GetAttribute("FireLevel")
	return if typeof(level) == "number" then level else Config.fire.max
end

function MatchHud.create(playerGui: Instance): (state: Net.MatchState) -> ()
	local texts = TextController.get()
	local names: { [string]: string } = {
		lobby = texts.lobby,
		intro = texts.intro,
		day = texts.day,
		dawn = texts.dawn,
		result = texts.result,
	}
	local phase = "lobby"
	local title = ""
	local endsAt: number? = nil
	local surprise: string? = nil
	local noticeUntil = 0

	local screen = Theme.createScreen("MatchHud", playerGui)
	local phaseLabel = Theme.createLabel(UDim2.fromOffset(WIDTH, 30), UDim2.new(0.5, 0, 0, 4), TOP)
	phaseLabel.Parent = screen

	-- La barre de feu change aussi de texte : la couleur seule ne suffit pas à tout le monde.
	local fireLabel = Theme.createLabel(UDim2.fromOffset(WIDTH, 18), UDim2.new(0.5, 0, 0, 36), TOP)
	fireLabel.TextSize = 14
	fireLabel.ZIndex = 2
	fireLabel.BackgroundTransparency = 1
	fireLabel.Parent = screen
	local fireTrack = Theme.createLabel(UDim2.fromOffset(WIDTH, 18), UDim2.new(0.5, 0, 0, 36), TOP)
	fireTrack.Text = ""
	fireTrack.Parent = screen
	local fireBar = Theme.createLabel(UDim2.fromScale(1, 1), UDim2.new(), Vector2.zero)
	fireBar.Text = ""
	fireBar.BackgroundTransparency = 0.2
	fireBar.Parent = fireTrack

	local objectiveLabel =
		Theme.createLabel(UDim2.fromOffset(WIDTH, 22), UDim2.new(0.5, 0, 0, 56), TOP)
	objectiveLabel.TextSize = 15
	objectiveLabel.Font = Enum.Font.GothamMedium
	objectiveLabel.Parent = screen

	RunService.Heartbeat:Connect(function()
		if endsAt then
			local left = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
			phaseLabel.Text = string.format("%s · %d:%02d", title, left // 60, left % 60)
		else
			phaseLabel.Text = title
		end

		local level = getFireLevel()
		local showFire = phase == "intro" or phase == "night" or phase == "day" or phase == "dawn"
		fireTrack.Visible = showFire
		fireLabel.Visible = showFire
		fireLabel.Text = `{texts.fire} · {math.ceil(100 * level / Config.fire.max)} %`
		fireBar.Size = UDim2.fromScale(level / Config.fire.max, 1)
		fireBar.BackgroundColor3 = if level < Config.fire.low
			then Theme.colors.danger
			else Theme.colors.fire

		-- Une surprise prend la place de l'objectif pendant quelques secondes.
		local nextSurprise = workspace:GetAttribute("Surprise") :: string?
		if nextSurprise ~= surprise then
			surprise = nextSurprise
			noticeUntil = os.clock() + Config.surprise.noticeSeconds
		end
		local notice = if surprise and os.clock() < noticeUntil
			then Objective.announce(surprise)
			else nil
		local isBroken = workspace:GetAttribute("GeneratorBroken") == true
		local key = notice or Objective.pick(phase, level, isBroken, Config.fire.low)
		objectiveLabel.BackgroundColor3 = if notice then Theme.colors.danger else Theme.colors.panel
		objectiveLabel.Visible = key ~= nil
		objectiveLabel.Text = if key then (texts :: any)[key] else ""
		-- Sans barre de feu, l'objectif remonte.
		objectiveLabel.Position = UDim2.new(0.5, 0, 0, if showFire then 56 else 36)
	end)

	return function(state)
		phase = state.phase
		title = if phase == "night"
			then string.format(texts.night, state.night, Config.match.nights)
			else names[phase] or ""
		endsAt = state.endsAt
	end
end

return MatchHud
