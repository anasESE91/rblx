--!strict
-- Ce qu'un rôdeur voit de plus que les autres : les clones près de lui, la nuit. Il ne peut pas les
-- geler, et cherche ainsi une autre cible. Personne d'autre ne reçoit cette liste.

local Isolation = require("./Isolation")
local Roster = require("./Roster")

export type Request = {
	phase: string,
	viewerId: number,
	people: { Isolation.Person },
	getRole: (userId: number) -> Roster.Role?,
}

local CloneSight = {}

-- Numéros des clones visibles, dans l'ordre. Vide pour un humain ou un clone.
function CloneSight.list(request: Request, distance: number): { number }
	local found: { number } = {}
	if request.phase ~= "night" or request.getRole(request.viewerId) ~= "prowler" then
		return found
	end
	local viewer: Isolation.Person? = nil
	for _, person in request.people do
		if person.userId == request.viewerId then
			viewer = person
		end
	end
	if not viewer then
		return found
	end
	for _, person in request.people do
		if
			request.getRole(person.userId) == "clone"
			and Isolation.distance(viewer, person) <= distance
		then
			table.insert(found, person.userId)
		end
	end
	table.sort(found)
	return found
end

return CloneSight
