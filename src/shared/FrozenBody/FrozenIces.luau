--!strict
-- Glaces vendues dans la boutique. Couleurs en hexadécimal.

export type Layer = {
	color: string,
	-- Part de la hauteur du bloc.
	height: number,
}
export type Ice = {
	name: string,
	-- Couleur du givre posé sur le corps.
	frost: string,
	-- De bas en haut.
	layers: { Layer },
}

local FrozenIces = {}

local ices: { Ice } = {
	{
		name = "gold",
		frost = "f0b432",
		layers = { { color = "ffc83c", height = 1 } },
	},
	{
		name = "rainbow",
		frost = "d2d2f0",
		layers = {
			{ color = "8c5ae6", height = 0.2 },
			{ color = "3c96ff", height = 0.2 },
			{ color = "50dc78", height = 0.2 },
			{ color = "ffdc46", height = 0.2 },
			{ color = "ff5a5a", height = 0.2 },
		},
	},
	{
		-- Une tranche posée sur son écorce.
		name = "watermelon",
		frost = "ff7882",
		layers = {
			{ color = "2f9e44", height = 0.18 },
			{ color = "e6ffe0", height = 0.07 },
			{ color = "ff4d5e", height = 0.75 },
		},
	},
}

FrozenIces.ices = ices

-- nil pour la glace normale.
function FrozenIces.find(name: string?): Ice?
	for _, ice in ices do
		if ice.name == name then
			return ice
		end
	end
	return nil
end

return FrozenIces
