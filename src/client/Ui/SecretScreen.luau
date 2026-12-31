--!strict
-- Écran secret du joueur remplacé : une annonce courte, puis un rappel de son objectif.
-- L'annonce ne bloque pas les commandes : un joueur qui s'arrête net se ferait repérer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local TextController = require(script.Parent.Parent.Controllers.TextController)
local Theme = require(script.Parent.Theme)

local CENTER = Vector2.new(0.5, 0.5)

local SecretScreen = {}

function SecretScreen.create(playerGui: Instance)
	local texts = TextController.get()

	local screen = Theme.createScreen("SecretScreen", playerGui)
	local title = Theme.createLabel(UDim2.fromOffset(330, 40), UDim2.new(0.5, 0, 0.5, -26), CENTER)
	title.TextSize = 24
	title.TextColor3 = Theme.colors.danger
	title.Text = texts.takenTitle
	title.Visible = false
	title.Parent = screen
	local text = Theme.createLabel(UDim2.fromOffset(330, 64), UDim2.new(0.5, 0, 0.5, 30), CENTER)
	text.TextSize = 16
	text.Text = texts.takenText
	text.Visible = false
	text.Parent = screen

	-- Sous l'objectif commun à tous.
	local goal =
		Theme.createLabel(UDim2.fromOffset(330, 22), UDim2.new(0.5, 0, 0, 80), Vector2.new(0.5, 0))
	goal.TextSize = 15
	goal.TextColor3 = Theme.colors.danger
	goal.Text = texts.goalClone
	goal.Visible = false
	goal.Parent = screen

	local current: Net.Role = "human"

	-- L'annonce et le rappel ne sont jamais affichés ensemble : ils se chevauchent sur un téléphone.
	local function showNotice(visible: boolean)
		title.Visible = visible
		text.Visible = visible
		goal.Visible = current == "clone" and not visible
	end

	local secret = {}

	function secret.setRole(role: Net.Role)
		current = role
		showNotice(role == "clone")
		task.delay(Config.roles.noticeSeconds, showNotice, false)
	end

	-- Une nouvelle partie commence : tout le monde est humain.
	function secret.setPhase(phase: string)
		if phase == "lobby" or phase == "intro" then
			current = "human"
			showNotice(false)
		end
	end

	return secret
end

return SecretScreen
