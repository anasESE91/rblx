--!strict
-- Joueurs à portée de vue, d'après les positions déjà présentes sur cet appareil.
-- C'est une aide à l'affichage : le serveur refait le calcul de son côté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Neighbor = { player: Player, distance: number }

local NearbyController = {}

-- nil tant que le joueur n'a pas de personnage.
function NearbyController.getPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Un rôdeur se reconnaît à son apparence. Il n'est ni une cible ni un témoin.
local function isProwler(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:FindFirstChild("ProwlerLook") ~= nil
end

-- Un autre joueur est rôdeur. Tout le monde le sait : son apparence est publique.
function NearbyController.hasProwler(): boolean
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and isProwler(player) then
			return true
		end
	end
	return false
end

-- Joueurs qui protègent celui de cet appareil. nil s'il n'a pas de personnage.
function NearbyController.listWitnesses(): { Neighbor }?
	local here = NearbyController.getPosition(Players.LocalPlayer)
	if not here then
		return nil
	end
	local witnesses: { Neighbor } = {}
	for _, player in Players:GetPlayers() do
		local isOther = player ~= Players.LocalPlayer and not isProwler(player)
		local position = if isOther then NearbyController.getPosition(player) else nil
		if position then
			-- À plat, comme le serveur.
			local distance = ((position - here) * Vector3.new(1, 0, 1)).Magnitude
			if distance <= Config.isolation.witnessDistance then
				table.insert(witnesses, { player = player, distance = distance })
			end
		end
	end
	return witnesses
end

return NearbyController
