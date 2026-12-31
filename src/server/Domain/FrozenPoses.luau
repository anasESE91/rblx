--!strict
-- Poses ridicules des corps gelés, en degrés autour de l'articulation de chaque membre.
--
-- x : un bras ou une jambe se lève devant, un coude se plie. Un genou se plie avec un x négatif.
-- y : le membre tourne sur lui-même.
-- z : le membre droit s'écarte du corps. Un membre gauche s'écarte avec un z négatif.

export type Angles = { number }
export type Pose = { name: string, limbs: { [string]: Angles } }

local FrozenPoses = {}

local poses: { Pose } = {
	{
		name = "panique",
		limbs = {
			UpperTorso = { 8, 0, 0 },
			Head = { 18, 0, 8 },
			RightUpperArm = { 0, 0, 145 },
			RightLowerArm = { 0, 0, 40 },
			LeftUpperArm = { 0, 0, -145 },
			LeftLowerArm = { 0, 0, -40 },
			RightUpperLeg = { 70, 0, 15 },
			RightLowerLeg = { -85, 0, 0 },
		},
	},
	{
		name = "ballerine",
		limbs = {
			UpperTorso = { 0, 0, 12 },
			Head = { 0, 0, 14 },
			RightUpperArm = { 0, 0, 100 },
			LeftUpperArm = { 0, 0, -155 },
			LeftLowerArm = { 0, 0, -45 },
			RightUpperLeg = { 0, 0, 75 },
			RightFoot = { -35, 0, 0 },
		},
	},
	{
		name = "sprint",
		limbs = {
			UpperTorso = { -18, 0, 0 },
			Head = { 12, 0, 0 },
			RightUpperArm = { 75, 0, 0 },
			RightLowerArm = { 95, 0, 0 },
			LeftUpperArm = { -55, 0, 0 },
			LeftLowerArm = { 95, 0, 0 },
			RightUpperLeg = { -35, 0, 0 },
			RightLowerLeg = { -75, 0, 0 },
			LeftUpperLeg = { 80, 0, 0 },
			LeftLowerLeg = { -70, 0, 0 },
		},
	},
	{
		name = "selfie",
		limbs = {
			UpperTorso = { 10, 0, -10 },
			Head = { 0, 0, -18 },
			RightUpperArm = { 125, 0, 20 },
			RightLowerArm = { 25, 0, 0 },
			LeftUpperArm = { 0, 0, -50 },
			LeftLowerArm = { 0, 0, 95 },
			LeftUpperLeg = { 0, 0, -14 },
		},
	},
	{
		name = "accroupi",
		limbs = {
			UpperTorso = { -20, 0, 0 },
			Head = { 25, 0, 0 },
			RightUpperArm = { 60, 0, 10 },
			RightLowerArm = { 115, 0, 0 },
			LeftUpperArm = { 60, 0, -10 },
			LeftLowerArm = { 115, 0, 0 },
			RightUpperLeg = { 105, 0, 18 },
			RightLowerLeg = { -115, 0, 0 },
			LeftUpperLeg = { 105, 0, -18 },
			LeftLowerLeg = { -115, 0, 0 },
		},
	},
}

-- Vendues dans la boutique. Elles ne sortent jamais au hasard.
local shopPoses: { Pose } = {
	{
		name = "statue",
		limbs = {
			Head = { 8, 0, 0 },
			RightUpperArm = { 0, 0, 168 },
			LeftUpperArm = { 35, 0, -12 },
			LeftLowerArm = { 95, 0, 0 },
			LeftUpperLeg = { 12, 0, -6 },
			LeftLowerLeg = { -18, 0, 0 },
		},
	},
	{
		name = "dance",
		limbs = {
			LowerTorso = { 0, 0, -8 },
			UpperTorso = { 0, 0, 20 },
			Head = { 0, 0, -16 },
			RightUpperArm = { 0, 0, 130 },
			LeftUpperArm = { 20, 0, -30 },
			LeftLowerArm = { 0, 0, 100 },
			RightUpperLeg = { 0, 0, 30 },
			LeftUpperLeg = { 40, 0, -20 },
			LeftLowerLeg = { -60, 0, 0 },
		},
	},
	{
		-- La tête la première dans la neige.
		name = "fall",
		limbs = {
			LowerTorso = { 165, 0, 0 },
			Head = { 15, 0, 0 },
			RightUpperArm = { 0, 0, 95 },
			LeftUpperArm = { 0, 0, -95 },
			RightUpperLeg = { 45, 0, 25 },
			RightLowerLeg = { -70, 0, 0 },
			LeftUpperLeg = { -20, 0, -35 },
			LeftLowerLeg = { -35, 0, 0 },
		},
	},
}

FrozenPoses.poses = poses
FrozenPoses.shopPoses = shopPoses

-- `chosen` est la pose achetée et choisie. Sinon, `roll`, entre 0 et 1, tire une pose gratuite.
function FrozenPoses.pick(chosen: string?, roll: number): Pose
	for _, pose in shopPoses do
		if pose.name == chosen then
			return pose
		end
	end
	return poses[math.min(#poses, math.floor(roll * #poses) + 1)]
end

return FrozenPoses
