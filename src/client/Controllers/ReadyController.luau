--!strict
-- État « Prêt » du joueur, partagé par le salon et par le bouton « Rejouer » de l'écran de fin.

local NetController = require(script.Parent.NetController)

local ReadyController = {}

local isReady = false
local listeners: { (isReady: boolean) -> () } = {}

local function set(ready: boolean)
	isReady = ready
	for _, listener in listeners do
		listener(ready)
	end
end

-- `listener` est appelé tout de suite, puis à chaque changement.
function ReadyController.onChange(listener: (isReady: boolean) -> ())
	table.insert(listeners, listener)
	listener(isReady)
end

function ReadyController.toggle()
	set(not isReady)
	NetController.request("SetReady", isReady)
end

-- Le serveur oublie les joueurs prêts quand la partie commence.
function ReadyController.setPhase(phase: string)
	if phase ~= "lobby" and phase ~= "result" then
		set(false)
	end
end

return ReadyController
