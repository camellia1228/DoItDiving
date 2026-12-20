--!strict
-- 해변의 대형 행운 룰렛 (사람 키의 약 3배).
-- 8칸짜리 팔각 바퀴 + 테두리 전구 + 금색 받침 + 위쪽 "LUCKY SPIN!" 간판 + 반짝이 파티클.
-- 바퀴 회전, 전구 깜빡임, 간판 색 바뀜은 클라이언트(WorldFx)가 한다 (서버 부담 없음).
-- ProximityPrompt 를 누르면 클라이언트가 HUD 의 Spin 창을 연다.

local Build = require(script.Parent.Build)

local SpinWheel = {}

SpinWheel.RADIUS = 7
local THICK = 1
local SLICES = 8

local SLICE_COLORS = {
	Color3.fromRGB(255, 50, 70),
	Color3.fromRGB(255, 150, 20),
	Color3.fromRGB(255, 230, 40),
	Color3.fromRGB(70, 230, 60),
	Color3.fromRGB(30, 220, 255),
	Color3.fromRGB(40, 100, 255),
	Color3.fromRGB(170, 70, 255),
	Color3.fromRGB(255, 70, 200),
}
local GOLD = Color3.fromRGB(255, 200, 40)
local GOLD_DARK = Color3.fromRGB(205, 140, 20)

-- 바퀴 평면 위 방향 (12시 = 0도, 시계방향). 바퀴는 월드 XY 평면에 서 있고 -Z(광장 쪽)를 본다.
local function dir(deg: number): Vector3
	local r = math.rad(deg)
	return Vector3.new(-math.sin(r), math.cos(r), 0) -- -Z 에서 볼 때 시계방향
end

-- 직각삼각형 쐐기: 직각 꼭짓점 m, m→p 다리(가로 b), m→중심 다리(세로 a)
local function triangle(parent: Instance, m: Vector3, u: Vector3, v: Vector3, b: number, a: number, color: Color3)
	local yAxis = u
	local zAxis = -v
	local xAxis = yAxis:Cross(zAxis)
	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.Size = Vector3.new(THICK, b, a)
	wedge.CFrame = CFrame.fromMatrix(m + u * (b / 2) + v * (a / 2), xAxis, yAxis, zAxis)
	wedge.Color = color
	wedge.Material = Enum.Material.SmoothPlastic
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Parent = parent
end

function SpinWheel.build(parent: Instance, base: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "SpinWheel"

	local R = SpinWheel.RADIUS
	local hubPos = base + Vector3.new(0, 3 + R, 0)

	-- 받침대: 금색 단 + 네온 테두리
	Build.box(model, "Base", base + Vector3.new(-8, 0, -3), base + Vector3.new(8, 1.6, 3), GOLD_DARK)
	local trim = Build.box(model, "BaseTrim", base + Vector3.new(-8.3, 1.6, -3.3), base + Vector3.new(8.3, 2, 3.3), Color3.fromRGB(255, 60, 200), Enum.Material.Neon)
	trim.Name = "BaseTrim"
	-- 바퀴 뒤 기둥 두 개
	for _, side in { -1, 1 } do
		Build.beam(model, "Leg", base + Vector3.new(side * 6, 1.6, 1.6), hubPos + Vector3.new(side * 0.8, 0, 1.4), 1.4, GOLD)
	end

	-- 돌아가는 바퀴
	local wheel = Instance.new("Model")
	wheel.Name = "Wheel"
	local a = R * math.cos(math.rad(180 / SLICES))
	local b = R * math.sin(math.rad(180 / SLICES))
	for i = 0, SLICES - 1 do
		local center = i * 360 / SLICES
		local m = hubPos + dir(center) * a
		local u = dir(center + 90)
		local v = -dir(center)
		local color = SLICE_COLORS[i + 1]
		triangle(wheel, m, u, v, b, a, color)
		triangle(wheel, m, -u, v, b, a, color)
		-- 칸 사이 흰 네온 칸막이
		local edge = hubPos + dir(center + 180 / SLICES) * R
		local spoke = Build.beam(wheel, "Spoke", hubPos - Vector3.new(0, 0, 0.6), edge - Vector3.new(0, 0, 0.6), 0.35, Color3.new(1, 1, 1))
		spoke.Material = Enum.Material.Neon
		spoke.CanCollide = false
	end
	-- 바깥 테두리 전구 (깜빡임은 클라이언트)
	local bulbs = Instance.new("Folder")
	bulbs.Name = "Bulbs"
	bulbs.Parent = wheel
	for i = 0, 15 do
		local bulb = Build.part({
			Name = "Bulb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(hubPos + dir(i * 22.5) * (R + 0.3) - Vector3.new(0, 0, 0.5)),
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = bulbs,
		})
		bulb:SetAttribute("Order", i)
	end
	-- 가운데 금색 축
	local hub = Build.part({
		Name = "Hub",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(THICK + 1.4, 2.6, 2.6),
		CFrame = CFrame.new(hubPos) * CFrame.Angles(0, math.rad(90), 0), -- 원기둥 축을 Z 방향으로
		Color = GOLD,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = wheel,
	})
	wheel.PrimaryPart = hub
	wheel.Parent = model

	-- 12시 방향 고정 화살표 (빨간 쐐기 두 개로 아래를 가리키는 삼각형)
	local tip = hubPos + Vector3.new(0, R - 1.2, -1)
	for _, side in { -1, 1 } do
		triangle(model, tip + Vector3.new(0, 2.4, 0), Vector3.new(side, 0, 0), Vector3.new(0, -1, 0), 1.2, 2.4, Color3.fromRGB(255, 30, 40))
	end

	-- 위쪽 간판
	local sign = Build.part({
		Name = "Sign",
		Size = Vector3.new(15, 3.6, 0.8),
		CFrame = CFrame.new(hubPos + Vector3.new(0, R + 3, 0.6)),
		Color = Color3.fromRGB(40, 20, 80),
		Parent = model,
	})
	local signText = Build.text(sign, Enum.NormalId.Front, "LUCKY SPIN!")
	signText.Name = "SignText"
	local signNeon = Build.box(model, "SignTrim", sign.Position - Vector3.new(7.8, 2.1, 0.2), sign.Position + Vector3.new(7.8, 2.1, 0.6), GOLD, Enum.Material.Neon)
	signNeon.Transparency = 0.2

	-- 반짝이 + 빛
	local glow = Instance.new("Attachment")
	glow.Name = "Glow"
	glow.Parent = trim
	glow.WorldPosition = hubPos - Vector3.new(0, 0, 1.5)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 120)
	light.Brightness = 3
	light.Range = 22
	light.Parent = glow
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 120, 220))
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new(0.6, 0)
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = 18
	sparkles.Speed = NumberRange.new(3, 7)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = glow

	-- 누르면 룰렛 창
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SpinPrompt"
	prompt.ObjectText = "Lucky Spin"
	prompt.ActionText = "Spin!"
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = model:FindFirstChild("Base")

	model.Parent = parent
	return model
end

return SpinWheel
