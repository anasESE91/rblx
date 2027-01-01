--!strict
-- Envoie les demandes au serveur et reçoit ses messages.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)

local NetController = {}

local function getMessage(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(Net.folderName)
	return folder:WaitForChild(name) :: RemoteEvent
end

function NetController.request(name: Net.RequestName, ...: any)
	getMessage(name):FireServer(...)
end

-- Une seule fois par message : ceux qui arrivent avant tout écouteur ne vont qu'au premier.
function NetController.onEvent(
	name: Net.PublicEventName | Net.PrivateEventName,
	handler: (...any) -> ()
)
	getMessage(name).OnClientEvent:Connect(handler)
end

return NetController
