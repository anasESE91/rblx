--!strict
-- Vérifie la forme d'une demande : un tricheur peut envoyer n'importe quel contenu.
-- Savoir si la demande est permise (rôle, phase, distance) reste le travail de chaque service.

local MAX_SAFE_INTEGER = 2 ^ 53

export type Contents = { n: number, [number]: unknown }

local RequestShape = {}

-- Les joueurs simulés par Studio ont un identifiant négatif.
local function isUserId(value: unknown): boolean
	return type(value) == "number" and value % 1 == 0 and math.abs(value) < MAX_SAFE_INTEGER
end

local function isKind(kind: string, value: unknown, maxTextLength: number): boolean
	if kind == "boolean" then
		return type(value) == "boolean"
	elseif kind == "userId" then
		return isUserId(value)
	elseif kind == "userId?" then
		return value == nil or isUserId(value)
	elseif kind == "shortText" then
		return type(value) == "string" and #value >= 1 and #value <= maxTextLength
	end
	-- Un type inconnu est refusé.
	return false
end

-- `contents` vient de table.pack : `n` compte aussi les valeurs nil.
function RequestShape.isValid(kinds: { string }, contents: Contents, maxTextLength: number): boolean
	if contents.n > #kinds then
		return false
	end
	for index, kind in kinds do
		if not isKind(kind, contents[index], maxTextLength) then
			return false
		end
	end
	return true
end

return RequestShape
