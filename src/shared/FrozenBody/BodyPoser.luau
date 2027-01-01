--!strict
-- Donne une pose à la copie immobile d'un personnage.
--
-- Les pièces d'une copie sont ancrées : Roblox ne les déplace plus quand une articulation tourne.
-- On les replace donc une par une, du bassin vers les mains, avec tout ce qui y est attaché.
-- Les articulations reçoivent le même angle : Roblox n'a aucune raison de redresser un membre.

local FrozenPoses = require(script.Parent.FrozenPoses)

type Save = (firstOffset: CFrame, secondOffset: CFrame) -> ()
type Link = {
	first: BasePart,
	second: BasePart,
	-- Place de l'articulation dans chacune des deux pièces.
	firstOffset: CFrame,
	secondOffset: CFrame,
	-- Écrit les nouvelles places dans l'articulation.
	save: Save,
}

local BodyPoser = {}

local function addLink(links: { Link }, first: any, second: any, a: CFrame, b: CFrame, save: Save)
	if first and second and first:IsA("BasePart") and second:IsA("BasePart") then
		table.insert(links, {
			first = first,
			second = second,
			firstOffset = a,
			secondOffset = b,
			save = save,
		})
	end
end

-- Les personnages récents utilisent des AnimationConstraint, les anciens des Motor6D.
local function findLinks(body: Model): { Link }
	local links: { Link } = {}
	for _, item in body:GetDescendants() do
		if item:IsA("JointInstance") then
			addLink(links, item.Part0, item.Part1, item.C0, item.C1, function(first, second)
				item.C0 = first
				item.C1 = second
			end)
		elseif item:IsA("AnimationConstraint") or item:IsA("RigidConstraint") then
			local a, b = item.Attachment0, item.Attachment1
			if a and b then
				addLink(links, a.Parent, b.Parent, a.CFrame, b.CFrame, function(first, second)
					a.CFrame = first
					b.CFrame = second
				end)
			end
		elseif item:IsA("WeldConstraint") and item.Part0 and item.Part1 then
			-- Il retient seul l'écart entre ses deux pièces.
			local offset = item.Part0.CFrame:ToObjectSpace(item.Part1.CFrame)
			addLink(links, item.Part0, item.Part1, offset, CFrame.identity, function() end)
		end
	end
	return links
end

-- Place de chaque membre quand le personnage est debout sans bouger, vue depuis son centre. Son
-- animation du moment ne compte pas.
function BodyPoser.getRest(body: Model): { [string]: CFrame }
	local rest: { [string]: CFrame } = {}
	local root = body:FindFirstChild("HumanoidRootPart")
	if not root then
		return rest
	end
	local placed: { [Instance]: CFrame } = { [root] = CFrame.identity }
	local links = findLinks(body)
	local hasMoved = true
	while hasMoved do
		hasMoved = false
		for _, link in links do
			local first, second = placed[link.first], placed[link.second]
			if first and not second then
				placed[link.second] = first * link.firstOffset * link.secondOffset:Inverse()
				hasMoved = true
			elseif second and not first then
				placed[link.first] = second * link.secondOffset * link.firstOffset:Inverse()
				hasMoved = true
			end
		end
	end
	for part, place in placed do
		if part.Parent == body then
			rest[part.Name] = place
		end
	end
	return rest
end

function BodyPoser.apply(body: Model, pose: FrozenPoses.Pose)
	local root = body:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local function turn(offset: CFrame, part: BasePart): CFrame
		local angles = pose.limbs[part.Name]
		if not angles then
			return offset
		end
		return offset * CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
	end

	local links = findLinks(body)
	local placed: { [Instance]: boolean } = { [root] = true }
	local hasMoved = true
	while hasMoved do
		hasMoved = false
		for _, link in links do
			local first, second = link.first, link.second
			local a, b = link.firstOffset, link.secondOffset
			if placed[first] and not placed[second] then
				a = turn(a, second)
				second.CFrame = first.CFrame * a * b:Inverse()
				placed[second] = true
			elseif placed[second] and not placed[first] then
				b = turn(b, first)
				first.CFrame = second.CFrame * b * a:Inverse()
				placed[first] = true
			else
				continue
			end
			link.save(a, b)
			hasMoved = true
		end
	end
end

return BodyPoser
