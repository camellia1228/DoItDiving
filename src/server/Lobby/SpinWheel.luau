--!strict
-- 해변의 대형 행운 룰렛 (사람 키의 약 3배).
-- 모양은 크리에이터 스토어 무료 모델 "Prize Wheel Carnival Lucky Spin Game"
-- (deanreal23, 모델 89823397954703)의 부품 배치를 그대로 옮겨 적은 것.
--   스크립트는 빼고 부품만 가져왔고, 칸 색은 더 쨍하게 바꿨다.
--   메시 부품은 AssetService:CreateMeshPartAsync 로 불러온다.
-- 바퀴(칸·원판)는 "Wheel" 모델로 묶어 두고, 돌리는 건 클라이언트(WorldFx)가 한다.
-- 누르면 클라이언트가 HUD 의 Spin 창을 연다.

local AssetService = game:GetService("AssetService")

local Build = require(script.Parent.Build)

local SpinWheel = {}

local SOURCE_HEIGHT = 16 -- 아래 좌표가 잡힌 높이
local HEIGHT = 17 -- 사람(약 5.5) 의 3배
local PLINTH = 1.8 -- 받침 단 높이

-- 원판 중심 (돌리는 축). 로컬 -Z 가 앞면(칸이 보이는 쪽)
local HUB = Vector3.new(0.116, 9.504, 0)

-- 칸 색 (원래 칙칙한 색을 쨍하게)
local SLICE_COLORS: { [string]: Color3 } = {
	["pembe"] = Color3.fromRGB(255, 40, 200),
	["yeşil"] = Color3.fromRGB(60, 255, 60),
	["kırmızı"] = Color3.fromRGB(255, 40, 40),
	["bebek mavisi"] = Color3.fromRGB(40, 215, 255),
	["koyu yeşil"] = Color3.fromRGB(255, 150, 0),
	["mavi"] = Color3.fromRGB(255, 235, 40),
	["lacivert"] = Color3.fromRGB(50, 90, 255),
	["mor"] = Color3.fromRGB(175, 60, 255),
}
local GOLD = Color3.fromRGB(255, 200, 30)

type PartDef = {
	kind: string,
	mesh: string?,
	shape: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	spin: boolean,
	slice: string?,
}

-- stylua: ignore
local PARTS: { PartDef } = {
	{ kind = "MeshPart", mesh = "rbxassetid://87551201412417", shape = "", size = Vector3.new(1.369, 8.204, 1.977), cf = CFrame.new(0.116, 11.898, -0.029, 1, 0, 0, 0, 1, 0, 0, 0, 1), color = GOLD, spin = false },
	{ kind = "MeshPart", mesh = "rbxassetid://120558751256984", shape = "", size = Vector3.new(0.728, 1.545, 0.382), cf = CFrame.new(0.128, 14.999, -1.209, 1, 0, 0, 0, 1, 0, 0, 0, 1), color = Color3.fromRGB(255, 40, 40), spin = false },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.928, 1.064, 0.150), cf = CFrame.new(2.393, 11.879, -0.414, -0.707, 0.707, -0.000, -0.707, -0.707, 0.000, -0.000, 0.000, 1.000), color = Color3.new(), spin = true, slice = "pembe" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.156, 4.119, 1.725), cf = CFrame.new(3.298, 10.838, -0.414, 0.000, -0.707, -0.707, 0.000, -0.707, 0.707, -1.000, -0.000, -0.000), color = Color3.new(), spin = true, slice = "pembe" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.151, 3.787, 1.573), cf = CFrame.new(2.074, 12.258, -0.414, -0.000, -0.384, -0.923, 0.001, -0.923, 0.384, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "pembe" },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.928, 1.064, 0.150), cf = CFrame.new(-0.033, 12.790, -0.414, 0.000, 1.000, -0.000, -1.000, 0.000, 0.000, 0.000, 0.000, 1.000), color = Color3.new(), spin = true, slice = "yeşil" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.156, 4.119, 1.725), cf = CFrame.new(1.344, 12.695, -0.414, 0.000, 0.000, -1.000, 0.000, -1.000, 0.000, -1.000, 0.000, -0.000), color = Color3.new(), spin = true, slice = "yeşil" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.151, 3.787, 1.573), cf = CFrame.new(-0.526, 12.833, -0.414, -0.001, 0.382, -0.924, 0.000, -0.924, -0.382, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "yeşil" },
	{ kind = "MeshPart", mesh = "rbxassetid://112538128310314", shape = "", size = Vector3.new(11.842, 15.448, 3.203), cf = CFrame.new(0.116, 7.724, 0.012, 1, 0, 0, 0, 1, 0, 0, 0, 1), color = GOLD, spin = false },
	{ kind = "MeshPart", mesh = "rbxassetid://130578983349473", shape = "", size = Vector3.new(11.498, 11.473, 0.188), cf = CFrame.new(0.112, 9.520, -0.642, 1, 0, 0, 0, 1, 0, 0, 0, 1), color = Color3.fromRGB(255, 30, 60), spin = true },
	{ kind = "MeshPart", mesh = "rbxassetid://123676025819479", shape = "", size = Vector3.new(9.724, 9.721, 0.120), cf = CFrame.new(0.101, 9.529, -0.488, 1, 0, 0, 0, 1, 0, 0, 0, 1), color = Color3.fromRGB(255, 255, 255), spin = true },
	{ kind = "Part", shape = "Cylinder", size = Vector3.new(0.834, 11.285, 11.576), cf = CFrame.new(0.116, 9.504, 0.080, 0, 0, 1, 0, 1, 0, -1, 0, 0), color = GOLD, spin = true },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.929, 1.105, 0.155), cf = CFrame.new(-3.151, 9.544, -0.414, 1.000, 0.000, -0.000, 0.000, 1.000, 0.000, 0.000, 0.000, 1.000), color = Color3.new(), spin = true, slice = "kırmızı" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.156, 3.772, 1.618), cf = CFrame.new(-3.176, 10.907, -0.414, 0.000, 1.000, 0.000, 0.000, 0.000, -1.000, -1.000, 0.000, 0.000), color = Color3.new(), spin = true, slice = "kırmızı" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.156, 3.772, 1.618), cf = CFrame.new(-3.277, 9.094, -0.414, -0.000, 0.924, 0.382, -0.001, 0.382, -0.924, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "kırmızı" },
	{ kind = "Part", shape = "Block", size = Vector3.new(4.024, 1.090, 0.153), cf = CFrame.new(2.431, 7.197, -0.414, -0.707, -0.707, -0.000, 0.707, -0.707, 0.000, -0.000, -0.000, 1.000), color = Color3.new(), spin = true, slice = "bebek mavisi" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.159, 4.220, 1.768), cf = CFrame.new(1.365, 6.269, -0.414, 0.000, -0.707, 0.707, 0.000, 0.707, 0.707, -1.000, -0.000, 0.000), color = Color3.new(), spin = true, slice = "bebek mavisi" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.155, 3.983, 1.611), cf = CFrame.new(2.867, 7.504, -0.414, 0.001, -0.923, 0.384, 0.000, 0.384, 0.923, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "bebek mavisi" },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.979, 1.078, 0.152), cf = CFrame.new(0.169, 6.345, -0.416, 0.000, -1.000, -0.000, 1.000, 0.000, 0.000, 0.000, -0.000, 1.000), color = Color3.new(), spin = true, slice = "koyu yeşil" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.158, 4.173, 1.748), cf = CFrame.new(-1.225, 6.442, -0.416, 0.000, 0.000, 1.000, 0.000, 1.000, 0.000, -1.000, 0.000, 0.000), color = Color3.new(), spin = true, slice = "koyu yeşil" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.153, 3.939, 1.593), cf = CFrame.new(0.688, 6.254, -0.416, 0.001, -0.382, 0.924, -0.000, 0.924, 0.382, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "koyu yeşil" },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.928, 1.064, 0.150), cf = CFrame.new(-2.264, 11.795, -0.414, 0.707, 0.707, -0.000, -0.707, 0.707, 0.000, 0.000, 0.000, 1.000), color = Color3.new(), spin = true, slice = "mavi" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.156, 4.119, 1.725), cf = CFrame.new(-1.223, 12.701, -0.414, 0.000, 0.707, -0.707, 0.000, -0.707, -0.707, -1.000, 0.000, -0.000), color = Color3.new(), spin = true, slice = "mavi" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.151, 3.787, 1.573), cf = CFrame.new(-2.642, 11.477, -0.414, -0.000, 0.923, -0.384, -0.000, -0.384, -0.923, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "mavi" },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.898, 1.056, 0.149), cf = CFrame.new(3.322, 9.583, -0.414, -1.000, 0.000, -0.000, 0.000, -1.000, 0.000, -0.000, 0.000, 1.000), color = Color3.new(), spin = true, slice = "lacivert" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.154, 4.087, 1.712), cf = CFrame.new(3.227, 8.217, -0.414, 0.000, -1.000, 0.000, 0.000, 0.000, 1.000, -1.000, -0.000, 0.000), color = Color3.new(), spin = true, slice = "lacivert" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.150, 3.858, 1.560), cf = CFrame.new(3.410, 10.091, -0.414, 0.000, -0.924, -0.382, 0.001, -0.382, 0.924, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "lacivert" },
	{ kind = "Part", shape = "Block", size = Vector3.new(3.979, 1.078, 0.152), cf = CFrame.new(-2.260, 7.223, -0.415, 0.707, -0.707, -0.000, 0.707, 0.707, 0.000, 0.000, -0.000, 1.000), color = Color3.new(), spin = true, slice = "mor" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.158, 4.173, 1.748), cf = CFrame.new(-3.178, 8.278, -0.415, 0.000, 0.707, 0.707, 0.000, 0.707, -0.707, -1.000, 0.000, 0.000), color = Color3.new(), spin = true, slice = "mor" },
	{ kind = "Part", shape = "Wedge", size = Vector3.new(0.153, 3.939, 1.593), cf = CFrame.new(-1.957, 6.792, -0.415, 0.000, 0.384, 0.923, -0.001, 0.923, -0.384, -1.000, -0.000, 0.001), color = Color3.new(), spin = true, slice = "mor" },
	{ kind = "MeshPart", mesh = "rbxassetid://89268060513854", shape = "", size = Vector3.new(8.693, 4.032, 3.771), cf = CFrame.new(0.084, 2.016, -0.016, 1, 0, 0, 0, 1, 0, 0, 0, 1), color = Color3.fromRGB(70, 40, 150), spin = false },
}

-- 반올림한 회전 행렬을 다시 직교로 맞춘다
local function clean(cf: CFrame): CFrame
	return CFrame.fromMatrix(cf.Position, cf.XVector.Unit, cf.YVector.Unit)
end

local function makePart(def: PartDef): BasePart?
	local part: BasePart
	if def.kind == "MeshPart" then
		local ok, mesh = pcall(function()
			return AssetService:CreateMeshPartAsync(def.mesh :: string)
		end)
		if not ok or not mesh then
			warn("[SpinWheel] 메시를 못 불러옴:", def.mesh, mesh)
			return nil
		end
		part = mesh
	else
		local p = Instance.new("Part")
		p.Shape = (Enum.PartType :: any)[def.shape]
		part = p
	end
	part.Anchored = true
	part.CanCollide = not def.spin
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Color = if def.slice then SLICE_COLORS[def.slice] else def.color
	return part
end

function SpinWheel.build(parent: Instance, base: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "SpinWheel"

	-- 받침 단: 금색 + 네온 테두리 (색은 클라이언트가 바꿈)
	local plinth = Build.box(model, "Base", base + Vector3.new(-7.5, 0, -4.5), base + Vector3.new(7.5, 1.4, 4.5), GOLD)
	local trim = Build.box(model, "BaseTrim", base + Vector3.new(-7.8, 1.4, -4.8), base + Vector3.new(7.8, PLINTH, 4.8), Color3.fromRGB(255, 60, 200), Enum.Material.Neon)
	trim.CanCollide = false

	-- 에셋 부품: 받침 위 기준점에서 로컬 좌표 * 크기 배율
	local scale = HEIGHT / SOURCE_HEIGHT
	local origin = CFrame.new(base + Vector3.new(0, PLINTH, 0))
	local wheel = Instance.new("Model")
	wheel.Name = "Wheel"
	for _, def in PARTS do
		local part = makePart(def)
		if part then
			local cf = clean(def.cf)
			part.Size = def.size * scale
			part.CFrame = origin * CFrame.new(cf.Position * scale) * cf.Rotation
			part.Parent = if def.spin then wheel else model
		end
	end
	wheel:SetAttribute("Hub", origin * (HUB * scale)) -- 돌리는 축 중심 (축 방향 = 월드 Z)
	wheel.Parent = model

	-- 빛 + 반짝이
	local hubWorld = origin * (HUB * scale)
	local glow = Instance.new("Attachment")
	glow.Name = "Glow"
	glow.Parent = plinth
	glow.WorldPosition = hubWorld - Vector3.new(0, 0, 3)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 120)
	light.Brightness = 3
	light.Range = 24
	light.Parent = glow
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 120, 220))
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new(0.7, 0)
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = 20
	sparkles.Speed = NumberRange.new(4, 8)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = glow

	-- 위에 떠 있는 "LUCKY SPIN!" 글씨 (클라이언트가 무지개색으로 바꿈)
	local board = Instance.new("BillboardGui")
	board.Name = "Title"
	board.Size = UDim2.fromScale(16, 4)
	board.StudsOffsetWorldSpace = Vector3.new(0, PLINTH + HEIGHT + 2.5, 0)
	board.LightInfluence = 0
	board.MaxDistance = 250
	board.Parent = plinth
	local title = Instance.new("TextLabel")
	title.Name = "Text"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 1)
	title.Font = Enum.Font.FredokaOne
	title.Text = "LUCKY SPIN!"
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 230, 60)
	title.Parent = board
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(60, 20, 90)
	stroke.Parent = title

	-- 누르면 룰렛 창
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SpinPrompt"
	prompt.ObjectText = "Lucky Spin"
	prompt.ActionText = "Spin!"
	prompt.MaxActivationDistance = 18
	prompt.RequiresLineOfSight = false
	prompt.Parent = plinth

	model.PrimaryPart = plinth
	model.Parent = parent
	return model
end

return SpinWheel
