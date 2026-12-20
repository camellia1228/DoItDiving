--!strict
-- 맵 위 물건의 화려한 움직임 (각자 화면에서만 돌아서 서버 부담 없음)
--   해변 대형 룰렛: 바퀴 회전(누르면 휙), "LUCKY SPIN!" 글씨 무지개색 + 둥실, 받침 네온 색 바뀜
--   룰렛 ProximityPrompt 를 누르면 HUD 의 Spin 창을 연다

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

	-- 바퀴: Hub 를 중심으로 월드 Z 축을 따라 돈다
	local wheel = model:WaitForChild("Wheel") :: Model
	local hub = wheel:GetAttribute("Hub") :: Vector3?
	local hubCFrame = CFrame.new(hub or wheel:GetPivot().Position)
	local offsets: { [BasePart]: CFrame } = {}
	for _, part in wheel:GetDescendants() do
		if part:IsA("BasePart") then
			offsets[part] = hubCFrame:ToObjectSpace(part.CFrame)
		end
	end
	local angle, speed, boostUntil = 0, 0.8, 0

	prompt.Triggered:Connect(function()
		boostUntil = os.clock() + 1.5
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
		local target = if os.clock() < boostUntil then 10 else 0.8
		speed += (target - speed) * math.min(dt * 3, 1)
		angle += speed * dt
		local spin = hubCFrame * CFrame.Angles(0, 0, -angle)
		for part, rel in offsets do
			part.CFrame = spin * rel
		end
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
