--!strict
-- Personnage d'un robot : le corps simple de Roblox, sans avatar, et ses deux animations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Bots = require(ReplicatedStorage.Shared.Bots)
local FrozenBodyModel = require(ReplicatedStorage.Shared.FrozenBody.FrozenBodyModel)

-- Animations de base de Roblox, celles que les avatars utilisent sans réglage.
local IDLE = "rbxassetid://507766388"
local RUN = "rbxassetid://507767714"
local SKINS = { "f0cfae", "d8a47a", "a8734c", "70492f" }

export type Moves = { idle: AnimationTrack, run: AnimationTrack }

local BotBody = {}

function BotBody.getFolder(): Instance
	local folder = workspace:FindFirstChild(Bots.folderName)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = Bots.folderName
		folder.Parent = workspace
	end
	return folder :: Instance
end

-- Attend une réponse de Roblox. nil s'il ne répond pas.
function BotBody.create(userId: number, name: string): Model?
	local look = Instance.new("HumanoidDescription")
	local skin = Color3.fromHex(SKINS[-userId % #SKINS + 1])
	look.HeadColor = skin
	look.TorsoColor = skin
	look.LeftArmColor = skin
	look.RightArmColor = skin
	look.LeftLegColor = skin
	look.RightLegColor = skin
	local isDone, result = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
	end)
	if not isDone then
		warn(`[Robots] Personnage non créé : {result}`)
		return nil
	end
	local character = result :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		warn("[Robots] Personnage incomplet")
		character:Destroy()
		return nil
	end
	character.Name = name
	humanoid.DisplayName = name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- Comme le nom d'un joueur : lisible de près seulement.
	humanoid.NameDisplayDistance = StarterPlayer.NameDisplayDistance
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
	-- Tout le personnage arrive d'un coup chez les joueurs.
	character.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Son numéro, pour que l'écran des joueurs le compte parmi les gens proches. Il est public.
	character:SetAttribute("BotId", userId)
	FrozenBodyModel.allowCopy(character)
	return character
end

-- À appeler une fois le personnage dans la carte. Le serveur garde le contrôle de ses mouvements.
function BotBody.animate(character: Model): Moves?
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root:SetNetworkOwner(nil)
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local function load(id: string, priority: Enum.AnimationPriority): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = (animator :: Animator):LoadAnimation(animation)
		track.Looped = true
		track.Priority = priority
		return track
	end
	local moves = {
		idle = load(IDLE, Enum.AnimationPriority.Idle),
		run = load(RUN, Enum.AnimationPriority.Movement),
	}
	moves.idle:Play()
	return moves
end

return BotBody
