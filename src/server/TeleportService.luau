--!strict
-- 클라이언트의 "다이빙!" / "로비로" 버튼 요청을 받아 캐릭터를 옮긴다.
--   Dive  → 부두 끝 바로 앞 바다 위 (떨어지면서 입수)
--   Lobby → 내 구역 스폰 지점 (없으면 광장 스폰)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotService = require(script.Parent.PlotService)

local TeleportService = {}

local COOLDOWN = 1

local function getRemote(): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	local remote = folder:FindFirstChild("Teleport")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "Teleport"
		remote.Parent = folder
	end
	return remote :: RemoteEvent
end

local function diveCFrame(): CFrame?
	local pad = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("Pier") and workspace.Lobby.Pier:FindFirstChild("DivePad")
	if not pad then
		return nil
	end
	local from = (pad :: BasePart).Position + Vector3.new(0, 6, 14)
	return CFrame.lookAt(from, from + Vector3.new(0, 0, 1))
end

local function lobbyCFrame(player: Player): CFrame?
	local plot = PlotService.getPlot(player)
	local point = plot and plot:FindFirstChild("SpawnPoint")
	if point then
		return (point :: BasePart).CFrame + Vector3.new(0, 3, 0)
	end
	local spawn = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("LobbySpawn")
	if spawn then
		return (spawn :: BasePart).CFrame + Vector3.new(0, 4, 0)
	end
	return nil
end

function TeleportService.start()
	local remote = getRemote()
	local lastUse: { [Player]: number } = {}

	remote.OnServerEvent:Connect(function(player: Player, destination: unknown)
		if destination ~= "Dive" and destination ~= "Lobby" then
			return
		end
		local now = os.clock()
		if lastUse[player] and now - lastUse[player] < COOLDOWN then
			return
		end
		lastUse[player] = now

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then
			return
		end

		local target = if destination == "Dive" then diveCFrame() else lobbyCFrame(player)
		if target then
			character:PivotTo(target)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
end

return TeleportService
