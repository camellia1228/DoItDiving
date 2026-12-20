--!strict
-- 바다 깊이 구역 설정. 서버(지형 생성)와 클라이언트(깊이 표시 등)가 같이 쓴다.
-- 깊이 1m = 1스터드. 구역 1이 수면 바로 아래, 구역 30이 가장 깊은 곳.

export type Zone = {
	index: number,
	name: string,
	topDepth: number, -- 이 구역이 시작하는 깊이 (m)
	bottomDepth: number, -- 이 구역이 끝나는 깊이 (m)
	wallMaterial: Enum.Material, -- 이 구역 벽에 쓰는 지형 재질
	color: Color3, -- 경계선/표지판 색
}

local DiveZones = {}

DiveZones.ZONE_COUNT = 30
DiveZones.ZONE_HEIGHT = 40
DiveZones.SURFACE_Y = -1 -- 수면 높이

-- 바다 영역 (월드 좌표). 로비 광장 남쪽 끝(z=60) 바로 앞 모래사장 다음부터 시작.
-- 가로는 로비 언덕 바깥 끝(±198)에 벽 두께 8을 뺀 만큼.
DiveZones.MIN_X = -190
DiveZones.MAX_X = 190
DiveZones.MIN_Z = 68
DiveZones.MAX_Z = 368

DiveZones.MAX_DEPTH = DiveZones.ZONE_COUNT * DiveZones.ZONE_HEIGHT

-- 5구역마다 벽 재질이 바뀐다: 얕은 모래 → 석회암 → 바위 → 점판암 → 현무암 → 용암 심해
local MATERIAL_GROUPS = {
	Enum.Material.Sand,
	Enum.Material.Limestone,
	Enum.Material.Rock,
	Enum.Material.Slate,
	Enum.Material.Basalt,
	Enum.Material.CrackedLava,
}

local SHALLOW = Color3.fromRGB(110, 235, 255)
local DEEP = Color3.fromRGB(190, 60, 255)

local zones: { Zone } = {}
for i = 1, DiveZones.ZONE_COUNT do
	local group = math.ceil(i / 5)
	zones[i] = {
		index = i,
		name = `Zone {i}`, -- TODO: 구역 이름 정하기
		topDepth = (i - 1) * DiveZones.ZONE_HEIGHT,
		bottomDepth = i * DiveZones.ZONE_HEIGHT,
		wallMaterial = MATERIAL_GROUPS[math.min(group, #MATERIAL_GROUPS)],
		color = SHALLOW:Lerp(DEEP, (i - 1) / (DiveZones.ZONE_COUNT - 1)),
	}
end
DiveZones.Zones = zones

-- 월드 Y → 깊이(m). 물 위면 0.
function DiveZones.depthAt(y: number): number
	return math.max(0, DiveZones.SURFACE_Y - y)
end

-- 깊이(m) → 구역. 물 위면 nil.
function DiveZones.zoneAtDepth(depth: number): Zone?
	if depth <= 0 then
		return nil
	end
	local index = math.clamp(math.ceil(depth / DiveZones.ZONE_HEIGHT), 1, DiveZones.ZONE_COUNT)
	return zones[index]
end

-- 위치가 바다 영역 안인지
function DiveZones.isInSea(position: Vector3): boolean
	return position.X >= DiveZones.MIN_X
		and position.X <= DiveZones.MAX_X
		and position.Z >= DiveZones.MIN_Z
		and position.Z <= DiveZones.MAX_Z
		and position.Y < DiveZones.SURFACE_Y
end

return DiveZones
