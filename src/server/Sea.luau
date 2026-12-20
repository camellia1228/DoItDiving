--!strict
-- 다이빙용 바다: Terrain 물로 채운 깊은 수직 구덩이.
--   물: DiveZones 의 X/Z 영역, 수면(y=-1)부터 30구역 × 40m = 1200m 아래까지
--   벽/바닥: 물을 두르는 지형 벽 (5구역마다 재질이 바뀜)
--   구역 표시: 구역이 시작하는 깊이마다 벽에 빛나는 선 + 남/북 벽에 "구역 N · 깊이" 표지판
-- 서버 시작 시 지형을 지우고 새로 만든다. 무거워서 구역별로 나눠 만들며 중간에 양보한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DiveZones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiveZones"))

local Sea = {}

local WALL = 8 -- 벽 두께

local function fill(terrain: Terrain, min: Vector3, max: Vector3, material: Enum.Material)
	terrain:FillBlock(CFrame.new((min + max) / 2), max - min, material)
end

local function newPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

local function sign(parent: Instance, cframe: CFrame, text: string, color: Color3)
	local board = newPart({
		Name = "Sign",
		Size = Vector3.new(36, 9, 0.4),
		CFrame = cframe,
		Color = Color3.fromRGB(20, 30, 50),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.2,
		Parent = parent,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(10, 15, 30)
	stroke.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = label
end

-- 구역 경계: 벽 네 면을 따라 빛나는 띠 + 표지판 2개
local function buildMarker(parent: Instance, zone: DiveZones.Zone)
	local folder = Instance.new("Folder")
	folder.Name = `Zone{zone.index}`
	folder:SetAttribute("Zone", zone.index)
	folder:SetAttribute("TopDepth", zone.topDepth)
	folder:SetAttribute("BottomDepth", zone.bottomDepth)

	local y = DiveZones.SURFACE_Y - zone.topDepth
	local x0, x1 = DiveZones.MIN_X, DiveZones.MAX_X
	local z0, z1 = DiveZones.MIN_Z, DiveZones.MAX_Z
	local w, d = x1 - x0, z1 - z0
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local t = 0.6
	local inset = 2.5 -- 매끄러운 지형 벽이 안쪽으로 살짝 튀어나와서 그만큼 띄운다

	if zone.index > 1 then -- 구역 1의 위쪽은 수면이라 띠를 생략
		for _, spec in {
			{ Vector3.new(w - inset * 2, t, t), Vector3.new(cx, y, z0 + inset) },
			{ Vector3.new(w - inset * 2, t, t), Vector3.new(cx, y, z1 - inset) },
			{ Vector3.new(t, t, d - inset * 2), Vector3.new(x0 + inset, y, cz) },
			{ Vector3.new(t, t, d - inset * 2), Vector3.new(x1 - inset, y, cz) },
		} do
			newPart({ Name = "Line", Size = spec[1], CFrame = CFrame.new(spec[2]), Color = zone.color, Parent = folder })
		end
	end

	local text = `{zone.name}  ·  {zone.topDepth}m`
	local signY = y - 8
	-- 남쪽 벽 (북쪽을 바라봄), 북쪽 벽 (남쪽을 바라봄)
	sign(folder, CFrame.lookAt(Vector3.new(cx, signY, z1 - inset - 0.5), Vector3.new(cx, signY, z0)), text, zone.color)
	sign(folder, CFrame.lookAt(Vector3.new(cx, signY, z0 + inset + 0.5), Vector3.new(cx, signY, z1)), text, zone.color)

	folder.Parent = parent
end

function Sea.build(): Model
	local terrain = workspace.Terrain
	local old = workspace:FindFirstChild("Sea")
	if old then
		old:Destroy()
	end
	terrain:Clear()

	terrain.WaterColor = Color3.fromRGB(0, 170, 255)
	terrain.WaterTransparency = 0.55
	terrain.WaterReflectance = 0.4
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8

	local model = Instance.new("Model")
	model.Name = "Sea"
	model:SetAttribute("SurfaceY", DiveZones.SURFACE_Y)
	model:SetAttribute("MaxDepth", DiveZones.MAX_DEPTH)
	local markers = Instance.new("Folder")
	markers.Name = "Zones"
	markers.Parent = model
	model.Parent = workspace

	local x0, x1 = DiveZones.MIN_X, DiveZones.MAX_X
	local z0, z1 = DiveZones.MIN_Z, DiveZones.MAX_Z
	local top = DiveZones.SURFACE_Y

	for _, zone in DiveZones.Zones do
		local yTop = top - zone.topDepth
		local yBottom = top - zone.bottomDepth
		-- 벽 재질로 넓게 채우고, 안쪽을 비운 뒤 물로 채운다 (물은 단단한 지형을 덮어쓰지 않음)
		local innerMin, innerMax = Vector3.new(x0, yBottom, z0), Vector3.new(x1, yTop, z1)
		fill(terrain, Vector3.new(x0 - WALL, yBottom, z0 - WALL), Vector3.new(x1 + WALL, yTop, z1 + WALL), zone.wallMaterial)
		fill(terrain, innerMin, innerMax, Enum.Material.Air)
		fill(terrain, innerMin, innerMax, Enum.Material.Water)
		buildMarker(markers, zone)
		task.wait()
	end

	-- 바닥
	local floorTop = top - DiveZones.MAX_DEPTH
	local deepest = DiveZones.Zones[DiveZones.ZONE_COUNT]
	fill(terrain, Vector3.new(x0 - WALL, floorTop - WALL, z0 - WALL), Vector3.new(x1 + WALL, floorTop, z1 + WALL), deepest.wallMaterial)

	return model
end

return Sea
