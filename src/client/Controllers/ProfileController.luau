--!strict
-- Niveau et expérience du joueur, envoyés par le serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local TextController = require(script.Parent.TextController)

local ProfileController = {}

local current: Net.ProfileView? = nil
local listeners: { (profile: Net.ProfileView) -> () } = {}

function ProfileController.set(profile: Net.ProfileView)
	current = profile
	for _, listener in listeners do
		listener(profile)
	end
end

-- `listener` est appelé à chaque changement, et tout de suite si le profil est déjà là.
function ProfileController.onChange(listener: (profile: Net.ProfileView) -> ())
	table.insert(listeners, listener)
	if current then
		listener(current)
	end
end

function ProfileController.describe(profile: Net.ProfileView): string
	local texts = TextController.get()
	if profile.nextLevelXp then
		return string.format(texts.level, profile.level, profile.xp, profile.nextLevelXp)
	end
	return string.format(texts.lastLevel, profile.level, profile.xp)
end

return ProfileController
