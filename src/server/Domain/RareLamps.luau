--!strict
-- Lampes vendues dans la boutique. Seul leur aspect change : la lumière est celle de toutes les
-- autres lampes.

export type Lamp = { name: string, color: string }

local RareLamps = {}

local lamps: { Lamp } = {
	{ name = "flame", color = "ff6a1a" },
	{ name = "stars", color = "fff0a0" },
	{ name = "pumpkin", color = "ff8a1e" },
}

RareLamps.lamps = lamps

-- nil pour une lampe gratuite.
function RareLamps.find(name: string): Lamp?
	for _, lamp in lamps do
		if lamp.name == name then
			return lamp
		end
	end
	return nil
end

return RareLamps
