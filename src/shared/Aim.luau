--!strict
-- Visée à la souris : reconnaît un clic court, et un clic posé sur un joueur.

local Aim = {}

-- Garder le bouton enfoncé ou bouger la souris tourne la caméra : ce n'est pas un clic.
function Aim.isClick(
	heldSeconds: number,
	movedPixels: number,
	limits: {
		clickSeconds: number,
		clickPixels: number,
	}
): boolean
	return heldSeconds <= limits.clickSeconds and movedPixels <= limits.clickPixels
end

-- Vrai si la ligne qui part de la caméra passe à moins de `radius` studs de la cible.
-- `direction` est de longueur 1. Une cible derrière la caméra ne compte pas.
function Aim.isOnTarget(
	origin: Vector3,
	direction: Vector3,
	target: Vector3,
	radius: number
): boolean
	local along = (target - origin):Dot(direction)
	return along > 0 and (origin + direction * along - target).Magnitude <= radius
end

return Aim
