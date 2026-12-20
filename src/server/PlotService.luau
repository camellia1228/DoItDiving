--!strict
-- 접속한 플레이어에게 빈 구역을 하나씩 나눠 주고, 이름판/아바타를 표시한다.
-- 리스폰하면 자기 구역 안에서 태어난다.

local Players = game:GetService("Players")

local PlotService = {}

local plotOf: { [Player]: Model } = {}

local function sortedPlots(folder: Folder): { Model }
	local list = {}
	for _, child in folder:GetChildren() do
		if child:IsA("Model") then
			table.insert(list, child)
		end
	end
	table.sort(list, function(a, b)
		return (a:GetAttribute("Index") :: number) < (b:GetAttribute("Index") :: number)
	end)
	return list
end

local function setSign(plot: Model, player: Player?)
	local board = plot:FindFirstChild("Board") :: BasePart
	local nameLabel = board:FindFirstChild("OwnerName", true) :: TextLabel
	local info = board:FindFirstChild("Info") :: BillboardGui
	local avatar = info:FindFirstChild("Avatar") :: ImageLabel
	local income = info:FindFirstChild("Income") :: TextLabel

	if not player then
		nameLabel.Text = "빈 자리"
		avatar.Visible = false
		avatar.Image = ""
		income.Text = ""
		return
	end

	nameLabel.Text = player.DisplayName
	income.Text = "$0/s" -- TODO: 수입 시스템이 생기면 갱신
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and plotOf[player] == plot then
			avatar.Image = image
			avatar.Visible = true
		end
	end)
end

local function spawnAtPlot(player: Player, character: Model)
	local plot = plotOf[player]
	if not plot then
		return
	end
	local point = plot:FindFirstChild("SpawnPoint") :: BasePart
	task.defer(function()
		if character.Parent then
			character:PivotTo(point.CFrame + Vector3.new(0, 3, 0))
		end
	end)
end

function PlotService.start(folder: Folder)
	local plots = sortedPlots(folder)

	local function assign(player: Player)
		for _, plot in plots do
			if plot:GetAttribute("OwnerId") == 0 then
				plot:SetAttribute("OwnerId", player.UserId)
				player:SetAttribute("PlotIndex", plot:GetAttribute("Index"))
				plotOf[player] = plot
				setSign(plot, player)
				break
			end
		end
		-- 구역이 다 찼으면 광장 스폰에서 시작 (구역 없음)

		player.CharacterAdded:Connect(function(character)
			spawnAtPlot(player, character)
		end)
		if player.Character then
			spawnAtPlot(player, player.Character)
		end
	end

	local function release(player: Player)
		local plot = plotOf[player]
		if plot then
			plotOf[player] = nil
			plot:SetAttribute("OwnerId", 0)
			setSign(plot, nil)
		end
	end

	Players.PlayerAdded:Connect(assign)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		assign(player)
	end
end

function PlotService.getPlot(player: Player): Model?
	return plotOf[player]
end

return PlotService
