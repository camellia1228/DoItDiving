--!strict
-- 재화(코인/젬)는 서버가 들고 있고, 플레이어 Attribute("Coins", "Gems")로 HUD에 보인다.
-- TODO: DataStore 저장. 지금은 나갔다 들어오면 0부터.

local Players = game:GetService("Players")

local Remotes = require(script.Parent.Remotes)

local Currency = {}

local NAMES = { Coins = true, Gems = true }

function Currency.get(player: Player, name: string): number
	return (player:GetAttribute(name) :: number?) or 0
end

function Currency.add(player: Player, name: string, amount: number)
	player:SetAttribute(name, Currency.get(player, name) + amount)
end

-- 잔액이 충분하면 빼고 true
function Currency.spend(player: Player, name: string, amount: number): boolean
	local balance = Currency.get(player, name)
	if balance < amount then
		return false
	end
	player:SetAttribute(name, balance - amount)
	return true
end

function Currency.start()
	local function init(player: Player)
		for name in NAMES do
			if player:GetAttribute(name) == nil then
				player:SetAttribute(name, 0)
			end
		end
	end
	Players.PlayerAdded:Connect(init)
	for _, player in Players:GetPlayers() do
		init(player)
	end

	-- TODO(출시 전 반드시 교체): HUD의 일일보상/선물/코드/룰렛은 아직 클라이언트 데모라서
	-- 보상을 이 리모트로 받는다. 클라이언트가 원하는 만큼 달라고 할 수 있으므로
	-- 보상 판정을 서버로 옮긴 뒤 이 리모트는 지워야 한다. 그 전까지 1회 1000, 0.5초 간격으로 제한.
	local lastGrant: { [Player]: number } = {}
	Remotes.event("DemoGrant").OnServerEvent:Connect(function(player, name: unknown, amount: unknown)
		if type(name) ~= "string" or not NAMES[name] then
			return
		end
		if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
			return
		end
		local now = os.clock()
		if lastGrant[player] and now - lastGrant[player] < 0.5 then
			return
		end
		lastGrant[player] = now
		Currency.add(player, name, math.min(math.floor(amount), 1000))
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastGrant[player] = nil
	end)
end

return Currency
