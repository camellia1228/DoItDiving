--!strict
-- ReplicatedStorage.Remotes 아래 RemoteEvent 를 이름으로 꺼낸다 (없으면 만든다).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local function folder(): Folder
	local f = ReplicatedStorage:FindFirstChild("Remotes")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Remotes"
		f.Parent = ReplicatedStorage
	end
	return f :: Folder
end

function Remotes.event(name: string): RemoteEvent
	local f = folder()
	local remote = f:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = f
	end
	return remote :: RemoteEvent
end

-- 플레이어 화면에 알림 문구 띄우기 (HUD 토스트)
function Remotes.notify(player: Player, message: string)
	Remotes.event("Notify"):FireClient(player, message)
end

return Remotes
