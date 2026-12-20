--!strict
-- 접속한 플레이어에게 빈 구역을 하나씩 나눠 주고, 이름판/아바타를 표시한다.
-- 리스폰하면 자기 구역 안에서 태어난다.
-- 구역 뒤 업그레이드 판(ProximityPrompt)으로 코인을 내고 울타리를 넓힌다 (PlotUpgrades).
-- TODO: 구역 레벨 DataStore 저장. 지금은 나가면 Lv.1 로 돌아간다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plot = require(script.Parent.Lobby.Plot)
local Currency = require(script.Parent.Currency)
local Remotes = require(script.Parent.Remotes)
local PlotUpgrades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlotUpgrades"))

local PlotService = {}

local plotOf: { [Player]: Model } = {}

local function applyLevel(plot: Model, level: number)
	local info = PlotUpgrades.get(level)
	if not info then
		return
	end
	local nextInfo = PlotUpgrades.get(level + 1)
	plot:SetAttribute("Level", level)
	Plot.setExtra(plot, info.extra, if nextInfo then level + 1 else nil, if nextInfo then nextInfo.cost else nil)
end

local function tryUpgrade(player: Player, plot: Model)
	if plotOf[player] ~= plot then
		return -- 남의 구역
	end
	local level = (plot:GetAttribute("Level") :: number?) or 1
	local nextInfo = PlotUpgrades.get(level + 1)
	if not nextInfo then
		Remotes.notify(player, "Already at max level!")
		return
	end
	if not Currency.spend(player, "Coins", nextInfo.cost) then
		Remotes.notify(player, `Not enough Cash! (Need {nextInfo.cost})`)
		return
	end
	applyLevel(plot, level + 1)
	player:SetAttribute("PlotLevel", level + 1)
	Remotes.notify(player, `Plot expanded! Lv.{level + 1}`)
end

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
		nameLabel.Text = "Empty"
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
	Remotes.event("Notify") -- 클라이언트가 기다리기 전에 만들어 둔다

	for _, plot in plots do
		applyLevel(plot, 1)
		local prompt = plot:FindFirstChild("UpgradePrompt", true) :: ProximityPrompt
		prompt.Triggered:Connect(function(player)
			tryUpgrade(player, plot)
		end)
	end

	local function assign(player: Player)
		for _, plot in plots do
			if plot:GetAttribute("OwnerId") == 0 then
				plot:SetAttribute("OwnerId", player.UserId)
				player:SetAttribute("PlotIndex", plot:GetAttribute("Index"))
				player:SetAttribute("PlotLevel", 1)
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
			applyLevel(plot, 1)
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
