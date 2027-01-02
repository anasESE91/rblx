--!strict
-- Joueurs et robots à portée de vue, d'après les positions déjà présentes sur cet appareil.
-- C'est une aide à l'affichage : le serveur refait le calcul de son côté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bots = require(ReplicatedStorage.Shared.Bots)
local Config = require(ReplicatedStorage.Shared.Config)

local NearbyController = {}

function NearbyController.getRootPosition(character: Instance?): Vector3?
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- nil tant que le joueur n'a pas de personnage.
function NearbyController.getPosition(player: Player): Vector3?
	return NearbyController.getRootPosition(player.Character)
end

-- Personnages des autres, joueurs et robots, par numéro.
function NearbyController.listOthers(): { [number]: Instance }
	local others: { [number]: Instance } = {}
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and player.Character then
			others[player.UserId] = player.Character
		end
	end
	local folder = workspace:FindFirstChild(Bots.folderName)
	if folder then
		for _, character in folder:GetChildren() do
			local userId = character:GetAttribute("BotId")
			if type(userId) == "number" then
				others[userId] = character
			end
		end
	end
	return others
end

-- Un rôdeur se reconnaît à son apparence. Il n'est ni une cible ni un témoin.
function NearbyController.isProwler(character: Instance): boolean
	return character:FindFirstChild("ProwlerLook") ~= nil
end

-- Quelqu'un d'autre est rôdeur. Tout le monde le sait : son apparence est publique.
function NearbyController.hasProwler(): boolean
	for _, character in NearbyController.listOthers() do
		if NearbyController.isProwler(character) then
			return true
		end
	end
	return false
end

-- Combien de personnes protègent le joueur de cet appareil. nil s'il n'a pas de personnage.
function NearbyController.countWitnesses(): number?
	local here = NearbyController.getPosition(Players.LocalPlayer)
	if not here then
		return nil
	end
	local count = 0
	for _, character in NearbyController.listOthers() do
		local position = NearbyController.getRootPosition(character)
		if position and not NearbyController.isProwler(character) then
			-- À plat, comme le serveur.
			local distance = ((position - here) * Vector3.new(1, 0, 1)).Magnitude
			count += if distance <= Config.isolation.witnessDistance then 1 else 0
		end
	end
	return count
end

return NearbyController
