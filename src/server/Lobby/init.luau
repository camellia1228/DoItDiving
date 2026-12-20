--!strict
-- 로비 맵 생성.
--   북쪽(-Z): 플레이어 구역 6칸이 한 줄로
--   가운데: 광장 + 분수 + 스폰
--   동/서/북: 계단식 언덕이 둘러쌈
--   남쪽(+Z): 광장 끝 바로 앞이 좁은 모래사장 → 바다(Sea.luau). 부두가 바다 위로 뻗어 있음.
-- 서버가 시작할 때 Workspace.Lobby 를 지우고 새로 만든다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Build)
local Plot = require(script.Plot)
local DiveZones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiveZones"))

local C = Build.Colors

local Lobby = {}

Lobby.PLOT_COUNT = 6
Lobby.HALF_X = 150 -- 광장 가로 절반
Lobby.HALF_Z = 60 -- 광장 중심에서 남쪽 끝까지 (구역 앞쪽 위치 기준)
Lobby.BACK_SPACE = 40 -- 구역 울타리 뒤 확장 공간 (울타리 업그레이드용)
Lobby.TILE = 10 -- 잔디 체크무늬 한 칸
Lobby.TIER_DEPTH = 16
Lobby.TIER_HEIGHT = 10
Lobby.TIERS = 3
Lobby.SEA_START_Z = DiveZones.MIN_Z -- 여기서부터 남쪽이 바다

-- 구역 줄의 앞쪽 경계 z (구역 바로 앞 가로 길이 여기서 시작)
local function plotFrontZ(): number
	return -Lobby.HALF_Z + 8 + Plot.SIZE
end

-- 광장 북쪽 끝 z (구역 뒤 확장 공간까지 포함)
local function northZ(): number
	return -Lobby.HALF_Z - Lobby.BACK_SPACE
end

local function buildGround(folder: Folder)
	local hx, hz = Lobby.HALF_X, Lobby.HALF_Z
	local nz = northZ()
	Build.box(folder, "Plaza", Vector3.new(-hx, -4, nz), Vector3.new(hx, -0.05, hz), C.Grass)

	-- 두 가지 색 잔디 타일
	local tiles = Instance.new("Folder")
	tiles.Name = "Tiles"
	tiles.Parent = folder
	local tile = Lobby.TILE
	for x = -hx, hx - tile, tile do
		for z = nz, hz - tile, tile do
			local even = ((x + hx) / tile + (z - nz) / tile) % 2 == 0
			Build.box(tiles, "Tile", Vector3.new(x, -0.05, z), Vector3.new(x + tile, 0, z + tile), if even then C.Grass else C.GrassLight)
		end
	end

	local front = plotFrontZ()
	-- 구역 앞을 지나는 가로 길
	Build.box(folder, "PlotPath", Vector3.new(-hx + 6, 0, front + 2), Vector3.new(hx - 6, 0.1, front + 12), C.Sand)
	-- 가운데 세로 길 (가로 길 → 출구)
	Build.box(folder, "MainPath", Vector3.new(-10, 0, front + 12), Vector3.new(10, 0.1, hz), C.Sand)
end

local function buildTiers(folder: Folder)
	local hx, hz = Lobby.HALF_X, Lobby.HALF_Z
	local nz = northZ()
	local d, h = Lobby.TIER_DEPTH, Lobby.TIER_HEIGHT
	for i = 1, Lobby.TIERS do
		local top = h * i
		local inner, outer = d * (i - 1), d * i
		local grass = if i % 2 == 0 then C.GrassDark else C.Grass
		-- 북쪽 (모서리까지 덮음)
		Build.grassBlock(folder, `North{i}`, Vector3.new(-hx - outer, -4, nz - outer), Vector3.new(hx + outer, top, nz - inner), grass)
		-- 동/서 (남쪽은 바다로 열려 있음)
		Build.grassBlock(folder, `West{i}`, Vector3.new(-hx - outer, -4, nz - inner), Vector3.new(-hx - inner, top, hz), grass)
		Build.grassBlock(folder, `East{i}`, Vector3.new(hx + inner, -4, nz - inner), Vector3.new(hx + outer, top, hz), grass)
	end

	-- 언덕 위 나무
	local deco = Instance.new("Folder")
	deco.Name = "Trees"
	deco.Parent = folder
	local topY = h * Lobby.TIERS
	local back = nz - d * (Lobby.TIERS - 0.5)
	for x = -hx, hx, 56 do
		Build.tree(deco, Vector3.new(x + 14, topY, back), 1.2)
	end
	local sideX = hx + d * 1.5
	for z = nz + 20, hz - 20, 50 do
		Build.tree(deco, Vector3.new(sideX, h * 2, z))
		Build.tree(deco, Vector3.new(-sideX, h * 2, z + 25))
	end
end

local function buildPlots(folder: Folder): Folder
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = folder
	local gap = 6
	local step = Plot.SIZE + gap
	local startX = -(Lobby.PLOT_COUNT - 1) * step / 2
	local z = plotFrontZ() - Plot.SIZE / 2
	-- 울타리 뒤 확장 공간: 나중에 업그레이드하면 구역이 여기까지 커진다
	local expandDepth = Lobby.BACK_SPACE - 6
	local backZ = z - Plot.SIZE / 2
	for i = 1, Lobby.PLOT_COUNT do
		local x = startX + (i - 1) * step
		Plot.build(plots, i, Vector3.new(x, 0, z))
		local model = plots:FindFirstChild(`Plot{i}`)
		local area = Build.box(
			model or plots,
			"ExpansionArea",
			Vector3.new(x - Plot.SIZE / 2, 0, backZ - expandDepth),
			Vector3.new(x + Plot.SIZE / 2, 0.08, backZ),
			C.Sand
		)
		area.Transparency = 0.45
		area.CanCollide = false
		area:SetAttribute("Depth", expandDepth)
		local label = Build.part({
			Name = "ExpansionLabel",
			Size = Vector3.new(30, 0.1, 8),
			CFrame = CFrame.new(x, 0.12, backZ - expandDepth / 2),
			Transparency = 1,
			CanCollide = false,
			Parent = area,
		})
		Build.text(label, Enum.NormalId.Top, "확장 구역")
	end
	return plots
end

local function buildPlaza(folder: Folder)
	-- 스폰
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(0, 0.5, 46)
	spawn.Color = C.WoodLight
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = folder

	-- 분수
	local fountain = Instance.new("Model")
	fountain.Name = "Fountain"
	local center = Vector3.new(0, 0, 22)
	local upright = CFrame.Angles(0, 0, math.rad(90)) -- 원기둥을 세움
	local function disc(name: string, diameter: number, height: number, y: number, color: Color3, material: Enum.Material?)
		return Build.part({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, diameter, diameter),
			CFrame = CFrame.new(center + Vector3.new(0, y + height / 2, 0)) * upright,
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
			Parent = fountain,
		})
	end
	disc("Basin", 24, 2.5, 0, C.Stone)
	local water = disc("Water", 21, 0.3, 2.3, C.Water, Enum.Material.Glass)
	water.Transparency = 0.25
	water.CanCollide = false
	disc("Pillar", 3, 7, 2.5, C.Stone)
	disc("Bowl", 9, 1.2, 9, C.Stone)
	local top = disc("TopWater", 7.5, 0.3, 10, C.Water, Enum.Material.Glass)
	top.Transparency = 0.25
	fountain.Parent = folder
end

local function buildShore(folder: Folder)
	local hz = Lobby.HALF_Z
	local seaZ = Lobby.SEA_START_Z
	local ex = 12 -- 아치 절반 폭

	-- 모래사장: 광장 남쪽 끝부터 바다까지, 언덕 바깥 끝까지 가로로
	local beachHalf = Lobby.HALF_X + Lobby.TIER_DEPTH * Lobby.TIERS
	Build.box(folder, "Beach", Vector3.new(-beachHalf, -4, hz), Vector3.new(beachHalf, 0, seaZ), C.Sand)

	-- 바다 쪽 아치 (가운데 길 끝)
	local archZ = hz - 2
	for _, x in { -ex - 1, ex + 1 } do
		Build.part({
			Name = "ArchPillar",
			Size = Vector3.new(3, 18, 3),
			CFrame = CFrame.new(x, 9, archZ),
			Color = C.Wood,
			Parent = folder,
		})
	end
	local sign = Build.part({
		Name = "ArchSign",
		Size = Vector3.new(ex * 2 + 6, 5, 1.2),
		CFrame = CFrame.new(0, 17, archZ),
		Color = C.Water,
		Parent = folder,
	})
	Build.text(sign, Enum.NormalId.Front, "바다로 다이빙!")
	Build.text(sign, Enum.NormalId.Back, "로비로")

	-- 부두: 바다 위로 뻗어 나감. 끝에서 다이빙
	local pier = Instance.new("Model")
	pier.Name = "Pier"
	local pierHalf = 8
	local pierEnd = seaZ + 36
	Build.box(pier, "Deck", Vector3.new(-pierHalf, -0.2, seaZ - 4), Vector3.new(pierHalf, 0.6, pierEnd), C.Wood)
	for z = seaZ, pierEnd, 12 do
		for _, x in { -pierHalf + 1, pierHalf - 1 } do
			Build.box(pier, "Pile", Vector3.new(x - 0.8, -14, z - 0.8), Vector3.new(x + 0.8, 2.5, z + 0.8), C.Wood)
		end
	end
	local divePad = Build.box(pier, "DivePad", Vector3.new(-5, 0.6, pierEnd - 10), Vector3.new(5, 0.8, pierEnd - 2), C.Glow, Enum.Material.Neon)
	divePad.CanCollide = false
	pier.Parent = folder
end

function Lobby.build(): Folder
	local old = workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"

	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = folder
	buildGround(ground)
	buildTiers(ground)
	buildPlaza(folder)
	buildPlots(folder)
	buildShore(folder)

	folder.Parent = workspace
	return folder
end

return Lobby
