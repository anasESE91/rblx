local Config = require("../src/shared/Config")
local FrozenPoses = require("../src/shared/FrozenBody/FrozenPoses")

local poses = table.clone(FrozenPoses.poses)
table.move(FrozenPoses.shopPoses, 1, #FrozenPoses.shopPoses, #poses + 1, poses)

-- Membres d'un personnage R15 qui peuvent tourner.
local LIMBS = {}
for _, name in { "LowerTorso", "UpperTorso", "Head" } do
	LIMBS[name] = true
end
for _, side in { "Left", "Right" } do
	for _, name in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		LIMBS[side .. name] = true
	end
end

return {
	["il y a plusieurs poses, toutes différentes"] = function()
		local seen = {}
		assert(#FrozenPoses.poses >= 3)
		for _, pose in poses do
			assert(not seen[pose.name], `{pose.name} existe deux fois`)
			seen[pose.name] = true
			assert(next(pose.limbs), `{pose.name} ne change rien`)
		end
	end,

	["chaque pose bouge de vrais membres, avec des angles possibles"] = function()
		for _, pose in poses do
			for limb, angles in pose.limbs do
				local where = `{pose.name}, {limb}`
				assert(LIMBS[limb], `{where} : membre inconnu`)
				assert(#angles == 3, `{where} : il faut trois angles`)
				for _, angle in angles do
					assert(math.abs(angle) <= 170, `{where} : angle impossible`)
				end
				if string.find(limb, "LowerLeg") then
					assert(angles[1] <= 0, `{where} : genou à l'envers`)
				end
			end
		end
	end,

	["chaque pose vendue existe, et l'inverse"] = function()
		local items = Config.shop.passes.poses.items
		assert(#items == #FrozenPoses.shopPoses)
		for _, id in items do
			assert(FrozenPoses.pick(id, 0).name == id, `{id} n'existe pas`)
		end
	end,

	["une pose vendue ne sort jamais au hasard"] = function()
		for index = 0, 100 do
			local pose = FrozenPoses.pick(nil, index / 100)
			assert(table.find(FrozenPoses.poses, pose), `{pose.name} est à vendre`)
		end
		assert(FrozenPoses.pick(Config.shop.free.pose, 0) == FrozenPoses.poses[1])
		assert(FrozenPoses.pick("inconnue", 0.99) == FrozenPoses.poses[#FrozenPoses.poses])
	end,
}
