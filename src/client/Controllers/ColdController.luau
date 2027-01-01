--!strict
-- Givre et cœur qui bat quand le joueur est seul dehors la nuit. Tout se passe sur son appareil :
-- rien n'est envoyé, et les autres ne voient ni n'entendent rien.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cold = require(ReplicatedStorage.Shared.Cold)
local ColdScreen = require(script.Parent.Parent.Ui.ColdScreen)
local Config = require(ReplicatedStorage.Shared.Config)
local SituationController = require(script.Parent.SituationController)
local SoundController = require(script.Parent.SoundController)

local ColdController = {}

function ColdController.start(playerGui: Instance)
	local settings = Config.cold
	local fullSeconds = Config.isolation.seconds
	local draw = ColdScreen.create(playerGui)

	local isCold = false
	local untilCheck = 0
	local seconds = 0
	local untilBeat = 0
	local pulse = 0

	RunService.Heartbeat:Connect(function(elapsed)
		untilCheck -= elapsed
		if untilCheck <= 0 then
			untilCheck = settings.checkSeconds
			local situation = SituationController.get()
			isCold = situation ~= nil and Cold.isFelt(situation)
		end
		seconds = Cold.addTime(seconds, isCold, elapsed, fullSeconds, settings)
		local level = Cold.getLevel(seconds, fullSeconds, settings)

		untilBeat = math.max(0, untilBeat - elapsed)
		pulse = math.max(0, pulse - elapsed / settings.pulseSeconds)
		if level > 0 and untilBeat == 0 then
			untilBeat = Cold.getBeatSeconds(level, settings)
			pulse = 1
			SoundController.beat(level)
		end
		draw(level, pulse)
	end)
end

return ColdController
