--!strict
-- 구역(울타리) 확장 업그레이드 단계.
--   extra: 기본 구역보다 뒤쪽(-Z)으로 늘어나는 길이 (스터드)
--   cost : 이 단계로 올리는 데 드는 코인
-- 마지막 단계의 extra 가 로비의 확장 공간 깊이가 된다 (Lobby 가 이 값으로 공간을 잡음).

local PlotUpgrades = {}

PlotUpgrades.LEVELS = {
	{ extra = 0, cost = 0 }, -- Lv.1 기본
	{ extra = 10, cost = 100 },
	{ extra = 20, cost = 300 },
	{ extra = 34, cost = 800 },
}

function PlotUpgrades.maxLevel(): number
	return #PlotUpgrades.LEVELS
end

function PlotUpgrades.maxExtra(): number
	return PlotUpgrades.LEVELS[#PlotUpgrades.LEVELS].extra
end

function PlotUpgrades.get(level: number): { extra: number, cost: number }?
	return PlotUpgrades.LEVELS[level]
end

return PlotUpgrades
