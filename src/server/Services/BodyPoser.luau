--!strict
-- Donne une pose à la copie immobile d'un personnage.
--
-- Les pièces d'une copie sont ancrées : Roblox ne les déplace plus quand une articulation tourne.
-- On les replace donc une par une, du bassin vers les mains, avec tout ce qui y est attaché.

local ServerScriptService = game:GetService("ServerScriptService")

local FrozenPoses = require(ServerScriptService.Server.Domain.FrozenPoses)

type Link = {
	first: BasePart,
	second: BasePart,
	-- Place de l'articulation dans chacune des deux pièces.
	firstOffset: CFrame,
	secondOffset: CFrame,
}

local BodyPoser = {}

local function addLink(links: { Link }, first: any, second: any, a: CFrame, b: CFrame)
	if first and second and first:IsA("BasePart") and second:IsA("BasePart") then
		table.insert(links, { first = first, second = second, firstOffset = a, secondOffset = b })
	end
end

-- Les personnages récents utilisent des AnimationConstraint, les anciens des Motor6D.
local function findLinks(body: Model): { Link }
	local links: { Link } = {}
	for _, item in body:GetDescendants() do
		if item:IsA("JointInstance") then
			addLink(links, item.Part0, item.Part1, item.C0, item.C1)
		elseif item:IsA("AnimationConstraint") or item:IsA("RigidConstraint") then
			local a, b = item.Attachment0, item.Attachment1
			if a and b then
				addLink(links, a.Parent, b.Parent, a.CFrame, b.CFrame)
			end
		elseif item:IsA("WeldConstraint") and item.Part0 and item.Part1 then
			local offset = item.Part0.CFrame:ToObjectSpace(item.Part1.CFrame)
			addLink(links, item.Part0, item.Part1, offset, CFrame.identity)
		end
	end
	return links
end

function BodyPoser.apply(body: Model, pose: FrozenPoses.Pose)
	local root = body:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local function getTurn(part: BasePart): CFrame
		local angles = pose.limbs[part.Name]
		if not angles then
			return CFrame.identity
		end
		return CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
	end

	local links = findLinks(body)
	local placed: { [Instance]: boolean } = { [root] = true }
	local hasMoved = true
	while hasMoved do
		hasMoved = false
		for _, link in links do
			local first, second = link.first, link.second
			if placed[first] and not placed[second] then
				second.CFrame = first.CFrame
					* link.firstOffset
					* getTurn(second)
					* link.secondOffset:Inverse()
				placed[second] = true
				hasMoved = true
			elseif placed[second] and not placed[first] then
				first.CFrame = second.CFrame
					* link.secondOffset
					* getTurn(first)
					* link.firstOffset:Inverse()
				placed[first] = true
				hasMoved = true
			end
		end
	end
end

return BodyPoser
