--!strict
-- 맵 위 물건의 화려한 움직임 (각자 화면에서만 돌아서 서버 부담 없음)
--   해변 대형 룰렛: "LUCKY SPIN!" 글씨 무지개색 + 둥실, 받침 네온 색 바뀜
--   룰렛 ProximityPrompt 를 누르면 HUD 의 Spin 창을 연다 (진짜 돌아가는 건 창 안의 룰렛)

local RunService = game:GetService("RunService")

local Hud = require(script.Parent.Hud)

local WorldFx = {}

local function animateWheel(model: Model)
	local base = model:WaitForChild("Base") :: BasePart
	local trim = model:FindFirstChild("BaseTrim") :: BasePart?
	local board = base:WaitForChild("Title") :: BillboardGui
	local title = board:WaitForChild("Text") :: TextLabel
	local prompt = base:WaitForChild("SpinPrompt") :: ProximityPrompt
	local offset = board.StudsOffsetWorldSpace

	prompt.Triggered:Connect(function()
		Hud.open("Spin")
	end)

	local clock = 0
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		if not model.Parent then
			connection:Disconnect()
			return
		end
		clock += dt
		title.TextColor3 = Color3.fromHSV((clock * 0.25) % 1, 0.7, 1)
		board.StudsOffsetWorldSpace = offset + Vector3.new(0, math.sin(clock * 2.5) * 0.4, 0)
		if trim then
			trim.Color = Color3.fromHSV((clock * 0.25 + 0.5) % 1, 0.8, 1)
		end
	end)
end

function WorldFx.start()
	local lobby = workspace:WaitForChild("Lobby")
	local wheel = lobby:WaitForChild("SpinWheel", 30)
	if wheel and wheel:IsA("Model") then
		task.spawn(animateWheel, wheel)
	end
	lobby.ChildAdded:Connect(function(child)
		if child.Name == "SpinWheel" and child:IsA("Model") then
			task.spawn(animateWheel, child)
		end
	end)
end

return WorldFx
