--!strict
-- 맵 위 물건의 화려한 움직임 (각자 화면에서만 돌아서 서버 부담 없음)
--   해변 대형 룰렛: 바퀴 회전, 테두리 전구 깜빡임, 간판 무지개 색
--   룰렛 ProximityPrompt 를 누르면 HUD 의 Spin 창을 연다

local RunService = game:GetService("RunService")

local Hud = require(script.Parent.Hud)

local WorldFx = {}

local BULB_COLORS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 230, 60),
	Color3.fromRGB(255, 80, 200),
	Color3.fromRGB(60, 230, 255),
}

local function animateWheel(model: Model)
	local wheel = model:WaitForChild("Wheel") :: Model
	local hub = wheel:WaitForChild("Hub") :: BasePart
	local bulbs = wheel:WaitForChild("Bulbs")
	local signText = model:FindFirstChild("SignText", true) :: TextLabel?
	local prompt = model:FindFirstChild("SpinPrompt", true) :: ProximityPrompt?

	-- 바퀴의 처음 자세 (축 방향 = 월드 Z)
	local hubCFrame = CFrame.new(hub.Position)
	local offsets: { [BasePart]: CFrame } = {}
	for _, part in wheel:GetDescendants() do
		if part:IsA("BasePart") then
			offsets[part] = hubCFrame:ToObjectSpace(part.CFrame)
		end
	end

	local angle = 0
	local speed = 0.6 -- 평소엔 천천히, 누르면 휙
	local boostUntil = 0
	local clock = 0

	if prompt then
		prompt.Triggered:Connect(function()
			boostUntil = os.clock() + 1.2
			Hud.open("Spin")
		end)
	end

	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		if not model.Parent then
			connection:Disconnect()
			return
		end
		clock += dt
		local target = if os.clock() < boostUntil then 9 else 0.6
		speed += (target - speed) * math.min(dt * 3, 1)
		angle += speed * dt

		-- 바퀴 회전 (부품마다 CFrame 계산; 32개 정도라 가볍다)
		local spin = hubCFrame * CFrame.Angles(0, 0, -angle)
		for part, offset in offsets do
			part.CFrame = spin * offset
		end

		-- 전구: 순서대로 색이 흘러감
		local step = math.floor(clock * 8)
		for _, bulb in bulbs:GetChildren() do
			local order = (bulb:GetAttribute("Order") :: number?) or 0
			(bulb :: BasePart).Color = BULB_COLORS[(order + step) % #BULB_COLORS + 1]
		end

		-- 간판 무지개
		if signText then
			signText.TextColor3 = Color3.fromHSV((clock * 0.25) % 1, 0.75, 1)
		end
	end)
end

function WorldFx.start()
	local lobby = workspace:WaitForChild("Lobby")
	local wheel = lobby:WaitForChild("SpinWheel", 30)
	if wheel and wheel:IsA("Model") then
		task.spawn(animateWheel, wheel)
	end
	-- 서버가 로비를 다시 지으면 새 룰렛에도 연결
	lobby.ChildAdded:Connect(function(child)
		if child.Name == "SpinWheel" and child:IsA("Model") then
			task.spawn(animateWheel, child)
		end
	end)
end

return WorldFx
