--!strict
-- Choisit l'unique objectif affiché. Il ne dépend que d'informations publiques :
-- un clone voit exactement la même chose qu'un humain.

local Objective = {}

local surprises: { [string]: string } = {
	gust = "surpriseGust",
	lampsOut = "surpriseLampsOut",
	fireDip = "surpriseFireDip",
}

-- Clé du texte qui annonce une surprise de la nuit.
function Objective.announce(surprise: string): string?
	return surprises[surprise]
end

-- Renvoie la clé du texte à afficher, ou nil s'il n'y a rien à faire.
function Objective.pick(
	phase: string,
	fireLevel: number,
	isGeneratorBroken: boolean,
	lowFire: number
): string?
	if phase == "lobby" then
		return "goalReady"
	elseif phase == "intro" then
		return "goalIntro"
	elseif phase == "day" then
		return "goalDay"
	elseif phase == "night" then
		if fireLevel <= 0 then
			return "goalRelight"
		elseif isGeneratorBroken then
			return "goalRepair"
		elseif fireLevel < lowFire then
			return "goalWood"
		end
		return "goalNight"
	end
	return nil
end

return Objective
