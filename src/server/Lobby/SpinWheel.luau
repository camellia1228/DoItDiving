--!strict
-- 해변의 대형 행운 룰렛 (사람 키의 약 3배).
-- 모양은 크리에이터 스토어 무료 모델 "Fortune Wheel" (cube3D, 모델 85984806139899)의 메시+텍스처를
-- 코드로 불러와서 쓴다 (스크립트 없는 메시 하나짜리 모델이라 안전).
-- 둘레에 금색 네온 받침, 빛, 반짝이를 더하고, 누르면 클라이언트가 HUD 의 Spin 창을 연다.

local AssetService = game:GetService("AssetService")

local Build = require(script.Parent.Build)

local SpinWheel = {}

local MESH_ID = "rbxassetid://109456462837294"
local TEXTURE_ID = "rbxassetid://73354851744225"
local MESH_SIZE = Vector3.new(5.99, 9.55, 3) -- 원래 메시 크기
local HEIGHT = 17 -- 사람(약 5.5) 의 3배
-- 메시의 앞면(바퀴 무늬)이 로컬 +Z 쪽이라, 광장(-Z)을 보게 Y 축으로 180도 돌린다
local FACE_ROTATION = CFrame.Angles(0, math.rad(180), 0)

local GOLD = Color3.fromRGB(255, 200, 40)

function SpinWheel.build(parent: Instance, base: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "SpinWheel"

	-- 받침 단: 금색 + 핑크 네온 테두리
	local plinth = Build.box(model, "Base", base + Vector3.new(-6.5, 0, -4.5), base + Vector3.new(6.5, 1.4, 4.5), GOLD)
	local trim = Build.box(model, "BaseTrim", base + Vector3.new(-6.8, 1.4, -4.8), base + Vector3.new(6.8, 1.8, 4.8), Color3.fromRGB(255, 60, 200), Enum.Material.Neon)
	trim.CanCollide = false

	local scale = HEIGHT / MESH_SIZE.Y
	local ok, mesh = pcall(function()
		return AssetService:CreateMeshPartAsync(MESH_ID)
	end)
	if ok and mesh then
		local wheel = mesh :: MeshPart
		wheel.Name = "Wheel"
		wheel.TextureID = TEXTURE_ID
		wheel.Size = MESH_SIZE * scale
		wheel.Anchored = true
		wheel.CFrame = CFrame.new(base + Vector3.new(0, 1.8 + wheel.Size.Y / 2, 0)) * FACE_ROTATION
		wheel.Parent = model
	else
		warn("[SpinWheel] 룰렛 메시를 못 불러옴:", mesh)
	end

	-- 빛 + 반짝이
	local glow = Instance.new("Attachment")
	glow.Name = "Glow"
	glow.Parent = plinth
	glow.WorldPosition = base + Vector3.new(0, 1.8 + HEIGHT * 0.62, -2.5)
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
	board.StudsOffsetWorldSpace = Vector3.new(0, 1.8 + HEIGHT + 2.5, 0)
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
