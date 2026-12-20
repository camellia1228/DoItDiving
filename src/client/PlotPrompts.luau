--!strict
-- 구역 업그레이드 판의 ProximityPrompt 는 내 구역 것만 보이게 한다.
-- (서버에서는 꺼져 있고, 각자 화면에서 자기 구역 것만 켠다. 구매 판정은 서버가 다시 확인함)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotUpgrades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlotUpgrades"))

local PlotPrompts = {}

function PlotPrompts.start()
	local player = Players.LocalPlayer
	local plots = workspace:WaitForChild("Lobby"):WaitForChild("Plots")

	local function refresh(plot: Instance)
		local prompt = plot:FindFirstChild("UpgradePrompt", true)
		if not prompt or not prompt:IsA("ProximityPrompt") then
			return
		end
		local mine = plot:GetAttribute("OwnerId") == player.UserId
		local level = (plot:GetAttribute("Level") :: number?) or 1
		prompt.Enabled = mine and level < PlotUpgrades.maxLevel()
	end

	local function watch(plot: Instance)
		plot:GetAttributeChangedSignal("OwnerId"):Connect(function()
			refresh(plot)
		end)
		plot:GetAttributeChangedSignal("Level"):Connect(function()
			refresh(plot)
		end)
		-- 판은 스트리밍 등으로 늦게 들어올 수 있다
		plot.DescendantAdded:Connect(function(child)
			if child:IsA("ProximityPrompt") then
				refresh(plot)
			end
		end)
		refresh(plot)
	end

	for _, plot in plots:GetChildren() do
		watch(plot)
	end
	plots.ChildAdded:Connect(watch)
end

return PlotPrompts
