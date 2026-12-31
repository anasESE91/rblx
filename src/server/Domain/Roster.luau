--!strict
-- Participants d'une partie et leur rôle. Cette liste reste sur le serveur : elle est secrète.
-- Elle est liée au joueur, pas à son personnage : mourir ou réapparaître ne change rien.

export type Role = "human" | "clone" | "prowler"

export type Participant = {
	userId: number,
	name: string,
	role: Role,
	-- Faux quand le joueur a quitté : il ne compte plus, mais l'écran de fin s'en souvient.
	isPresent: boolean,
	-- Nuit du remplacement, pour l'écran de fin.
	replacedNight: number?,
	-- Jour de l'exil.
	exiledDay: number?,
}

local Roster = {}

function Roster.new()
	local participants: { [number]: Participant } = {}
	local roster = {}

	function roster.join(userId: number, name: string, role: Role)
		participants[userId] = {
			userId = userId,
			name = name,
			role = role,
			isPresent = true,
			replacedNight = nil,
			exiledDay = nil,
		}
	end

	-- Arrivée ou retour en cours de partie. Un retour garde l'histoire du joueur pour l'écran de
	-- fin, mais pas son rôle : quitter ne doit pas permettre de redevenir humain.
	function roster.joinLate(userId: number, name: string)
		local participant = participants[userId]
		if participant then
			participant.isPresent = true
			participant.role = "prowler"
		else
			roster.join(userId, name, "prowler")
		end
	end

	function roster.leave(userId: number)
		local participant = participants[userId]
		if participant then
			participant.isPresent = false
		end
	end

	-- Un humain devient clone. Renvoie faux si le joueur n'est pas un humain présent.
	function roster.replace(userId: number, night: number): boolean
		local participant = participants[userId]
		if not participant or not participant.isPresent or participant.role ~= "human" then
			return false
		end
		participant.role = "clone"
		participant.replacedNight = night
		return true
	end

	-- Un exilé devient rôdeur, qu'il soit humain ou clone.
	function roster.exile(userId: number, day: number)
		local participant = participants[userId]
		if participant and participant.isPresent and participant.role ~= "prowler" then
			participant.role = "prowler"
			participant.exiledDay = day
		end
	end

	-- nil si le joueur ne participe pas ou s'il a quitté.
	function roster.get(userId: number): Participant?
		local participant = participants[userId]
		return if participant and participant.isPresent then participant else nil
	end

	-- Joueurs encore présents, d'un seul rôle si `role` est donné. L'ordre est toujours le même.
	function roster.list(role: Role?): { Participant }
		local found: { Participant } = {}
		for _, participant in participants do
			if participant.isPresent and (role == nil or participant.role == role) then
				table.insert(found, participant)
			end
		end
		table.sort(found, function(a: Participant, b: Participant)
			return a.userId < b.userId
		end)
		return found
	end

	-- Tous ceux qui ont joué, même partis. Sert à l'écran de fin.
	function roster.listAll(): { Participant }
		local everyone: { Participant } = {}
		for _, participant in participants do
			table.insert(everyone, participant)
		end
		return everyone
	end

	-- Humains et clones présents : le groupe du chalet, sans les rôdeurs.
	function roster.listGroup(): { Participant }
		local group: { Participant } = {}
		for _, participant in roster.list() do
			if participant.role ~= "prowler" then
				table.insert(group, participant)
			end
		end
		return group
	end

	function roster.clear()
		table.clear(participants)
	end

	return roster
end

return Roster
