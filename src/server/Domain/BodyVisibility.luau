--!strict
-- Décide si un joueur doit recevoir un corps gelé, selon sa distance.

export type Limits = {
	showWithin: number,
	hideBeyond: number,
}

local BodyVisibility = {}

-- `distance` vaut nil quand le joueur n'a pas de personnage.
function BodyVisibility.shouldSee(seesNow: boolean, distance: number?, limits: Limits): boolean
	if distance == nil then
		return false
	end
	return distance < (if seesNow then limits.hideBeyond else limits.showWithin)
end

return BodyVisibility
