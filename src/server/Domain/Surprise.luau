--!strict
-- Surprise de la nuit : laquelle, et quand.

-- Rafale de neige, lampes éteintes, feu qui faiblit.
export type Kind = "gust" | "lampsOut" | "fireDip"

export type Settings = {
	earliest: number,
	latest: number,
}

local kinds: { Kind } = { "gust", "lampsOut", "fireDip" }

local Surprise = { kinds = kinds }

-- Moment de la surprise, en secondes après le début de la nuit. `roll` va de 0 à 1.
function Surprise.pickMoment(roll: number, settings: Settings): number
	return settings.earliest + (settings.latest - settings.earliest) * roll
end

-- Jamais la même deux nuits de suite. Un feu presque éteint ne peut plus faiblir : `canFireDip`.
function Surprise.pick(roll: number, last: Kind?, canFireDip: boolean): Kind
	local choices: { Kind } = {}
	for _, kind in kinds do
		if kind ~= last and (kind ~= "fireDip" or canFireDip) then
			table.insert(choices, kind)
		end
	end
	return choices[math.min(#choices, math.floor(roll * #choices) + 1)]
end

return Surprise
