--!strict
-- Gerenciador Central de RemoteEvents (Shared)
local RunService = game:GetService("RunService")

local Remotes = {}
local sharedRoot = script.Parent

local function getRemotesFolder(): Folder
	if RunService:IsServer() then
		local existing = sharedRoot:FindFirstChild("Remotes")
		if existing and existing:IsA("Folder") then
			return existing
		end
		local folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = sharedRoot
		return folder
	else
		return sharedRoot:WaitForChild("Remotes") :: Folder
	end
end

function Remotes.GetEvent(name: string): RemoteEvent
	local folder = getRemotesFolder()
	if RunService:IsServer() then
		local existing = folder:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			return existing
		end
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
		return event
	else
		return folder:WaitForChild(name) :: RemoteEvent
	end
end

return Remotes
