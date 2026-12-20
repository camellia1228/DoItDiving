--!strict
-- 각 버튼이 여는 창의 내용물.
-- 지금은 화면 확인용 데모 데이터이고, 실제 보상·구매는 나중에 서버(RemoteEvent, MarketplaceService)와 연결해야 한다.

local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

export type Context = {
	toast: (message: string) -> (),
	grant: (currency: string, amount: number) -> (),
	setBadge: (id: string, visible: boolean) -> (),
}

type Builder = (content: Frame, ctx: Context) -> ()

local C = Ui.Colors

local function scrollGrid(content: Frame, cellSize: UDim2, padding: number?): ScrollingFrame
	local frame = Ui.new("ScrollingFrame", {
		Name = "Grid",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Gray,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = content,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = cellSize,
			CellPadding = UDim2.fromOffset(padding or 10, padding or 10),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Ui.padding(6),
	})
	return frame
end

local function card(parent: Instance, order: number, color: Color3?): Frame
	return Ui.new("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = color or C.Card,
		Parent = parent,
	}, {
		Ui.corner(12),
		Ui.stroke(C.Outline, 2.5),
	})
end

local function icon(parent: Instance, image: string, position: UDim2, size: UDim2): ImageLabel
	return Ui.new("ImageLabel", {
		BackgroundTransparency = 1,
		Image = image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = size,
		Parent = parent,
	})
end

---------------------------------------------------------------- 상점

local SHOP_ITEMS = {
	{ icon = Icons.Coin, name = "코인 1,000", price = "R$ 49" },
	{ icon = Icons.Coin, name = "코인 10,000", price = "R$ 199" },
	{ icon = Icons.Gem, name = "젬 100", price = "R$ 99" },
	{ icon = Icons.Gem, name = "젬 1,000", price = "R$ 499" },
	{ icon = Icons.Coin, name = "코인 2배", price = "R$ 149", tag = "x2" },
	{ icon = Icons.Settings, name = "자동 수집", price = "R$ 299", tag = "AUTO" },
	{ icon = Icons.Backpack, name = "가방 확장", price = "R$ 99", tag = "+50" },
	{ icon = Icons.Crown, name = "VIP", price = "R$ 399" },
}

local function shop(content: Frame, ctx: Context)
	local grid = scrollGrid(content, UDim2.fromOffset(160, 170))
	for i, item in SHOP_ITEMS do
		local c = card(grid, i)
		local image = icon(c, item.icon, UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(64, 64))
		if item.tag then
			Ui.label({
				Text = item.tag,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.85, 0.85),
				Size = UDim2.fromOffset(50, 24),
				Rotation = -12,
				Parent = image,
			}, 22)
		end
		Ui.label({
			Text = item.name,
			TextColor3 = C.TextDark,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.55),
			Size = UDim2.new(1, -16, 0, 22),
			Parent = c,
		}, 20)
		local buy = Ui.button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.new(1, -24, 0, 36),
			Parent = c,
		}, C.Green, C.GreenDark, item.price)
		buy.MouseButton1Click:Connect(function()
			-- TODO: MarketplaceService:PromptProductPurchase / PromptGamePassPurchase 로 교체
			ctx.toast(`'{item.name}' 상품은 아직 연결되지 않았어요`)
		end)
	end
end

---------------------------------------------------------------- 일일 보상

local DAILY = {
	{ Icons.Coin, "코인 100", "Coins", 100 },
	{ Icons.Coin, "코인 250", "Coins", 250 },
	{ Icons.Gem, "젬 10", "Gems", 10 },
	{ Icons.Coin, "코인 500", "Coins", 500 },
	{ Icons.Gem, "젬 25", "Gems", 25 },
	{ Icons.Coin, "코인 1,000", "Coins", 1000 },
	{ Icons.Gift, "젬 100", "Gems", 100 },
}

local function daily(content: Frame, ctx: Context)
	local grid = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 1, -60),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(112, 120),
			CellPadding = UDim2.fromOffset(10, 10),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- 데모: 접속할 때마다 1일차부터. 실제로는 서버가 DataStore에 연속 출석일을 저장해야 한다.
	local today = 1
	local claimed = false
	local checks: { TextLabel } = {}

	for day, reward in DAILY do
		local c = card(grid, day, if day == today then Color3.fromRGB(255, 240, 160) else C.Card)
		Ui.label({
			Text = `{day}일차`,
			Position = UDim2.fromOffset(0, 6),
			Size = UDim2.new(1, 0, 0, 22),
			Parent = c,
		}, 20)
		icon(c, reward[1], UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(44, 44))
		Ui.label({
			Text = reward[2],
			TextColor3 = C.TextDark,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 4, 1, -6),
			Size = UDim2.new(1, -8, 0, 20),
			Parent = c,
		}, 18)
		checks[day] = Ui.label({
			Text = "받음!",
			TextColor3 = C.Text,
			Visible = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0.35,
			BackgroundColor3 = Color3.new(0, 0, 0),
			Rotation = -10,
			Parent = c,
		}, 30)
		checks[day].ZIndex = 5
		Ui.corner(12).Parent = checks[day]
	end

	local claim = Ui.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(220, 48),
		Parent = content,
	}, C.Green, C.GreenDark, "오늘 보상 받기!")

	claim.MouseButton1Click:Connect(function()
		if claimed then
			ctx.toast("내일 다시 와 주세요!")
			return
		end
		claimed = true
		local reward = DAILY[today]
		ctx.grant(reward[3], reward[4])
		checks[today].Visible = true
		claim.Label.Text = "내일 또 만나요"
		Ui.setButtonColor(claim, C.Gray, Color3.fromRGB(130, 135, 150))
		ctx.setBadge("Daily", false)
	end)
	ctx.setBadge("Daily", true)
end

---------------------------------------------------------------- 접속 선물 (플레이타임 보상)

local GIFTS = {
	{ minutes = 1, icon = Icons.Coin, text = "코인 200", reward = { "Coins", 200 } },
	{ minutes = 3, icon = Icons.Gem, text = "젬 5", reward = { "Gems", 5 } },
	{ minutes = 5, icon = Icons.Coin, text = "코인 500", reward = { "Coins", 500 } },
	{ minutes = 10, icon = Icons.Gem, text = "젬 15", reward = { "Gems", 15 } },
	{ minutes = 15, icon = Icons.Coin, text = "코인 2,000", reward = { "Coins", 2000 } },
	{ minutes = 20, icon = Icons.Gift, text = "젬 50", reward = { "Gems", 50 } },
}

local function gifts(content: Frame, ctx: Context)
	local grid = scrollGrid(content, UDim2.fromOffset(160, 150))
	local startTime = os.clock()
	local claimed: { boolean } = {}
	local buttons: { TextButton } = {}

	for i, gift in GIFTS do
		local c = card(grid, i)
		icon(c, gift.icon, UDim2.fromScale(0.5, 0.28), UDim2.fromOffset(52, 52))
		Ui.label({
			Text = gift.text,
			TextColor3 = C.TextDark,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -16, 0, 22),
			Parent = c,
		}, 20)
		local button = Ui.button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.new(1, -24, 0, 36),
			Parent = c,
		}, C.Gray, Color3.fromRGB(130, 135, 150), "--:--")
		buttons[i] = button
		button.MouseButton1Click:Connect(function()
			local remaining = gift.minutes * 60 - (os.clock() - startTime)
			if claimed[i] or remaining > 0 then
				return
			end
			claimed[i] = true
			ctx.grant(gift.reward[1], gift.reward[2])
		end)
	end

	task.spawn(function()
		while content.Parent do
			local elapsed = os.clock() - startTime
			local anyReady = false
			for i, gift in GIFTS do
				local button = buttons[i]
				local remaining = gift.minutes * 60 - elapsed
				if claimed[i] then
					button.Label.Text = "받음"
					Ui.setButtonColor(button, C.Gray, Color3.fromRGB(130, 135, 150))
				elseif remaining <= 0 then
					anyReady = true
					button.Label.Text = "받기!"
					Ui.setButtonColor(button, C.Green, C.GreenDark)
				else
					button.Label.Text = string.format("%d:%02d", remaining // 60, math.floor(remaining % 60))
				end
			end
			ctx.setBadge("Gifts", anyReady)
			task.wait(1)
		end
	end)
end

---------------------------------------------------------------- 코드

-- 데모용. 실제 코드는 클라이언트에 두면 다 보이므로 서버에서 검사해야 한다.
local CODES = {
	RELEASE = { "Coins", 500 },
	DIVE = { "Gems", 20 },
}

local function codes(content: Frame, ctx: Context)
	Ui.label({
		Text = "코드를 입력하고 보상을 받으세요!",
		TextColor3 = C.TextDark,
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = content,
	}, 24)
	local box = Ui.new("TextBox", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(360, 56),
		BackgroundColor3 = C.Card,
		PlaceholderText = "코드 입력...",
		PlaceholderColor3 = C.Gray,
		Text = "",
		TextColor3 = C.TextDark,
		FontFace = Ui.Font,
		TextSize = 26,
		ClearTextOnFocus = false,
		Parent = content,
	}, {
		Ui.corner(12),
		Ui.stroke(C.Outline, 3),
	})
	local used: { [string]: boolean } = {}
	local redeem = Ui.button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.75),
		Size = UDim2.fromOffset(200, 50),
		Parent = content,
	}, C.Green, C.GreenDark, "사용하기")
	redeem.MouseButton1Click:Connect(function()
		local code = string.upper((box.Text:gsub("%s", "")))
		local reward = CODES[code]
		if not reward then
			ctx.toast("잘못된 코드예요")
		elseif used[code] then
			ctx.toast("이미 사용한 코드예요")
		else
			used[code] = true
			ctx.grant(reward[1], reward[2])
		end
		box.Text = ""
	end)
end

---------------------------------------------------------------- 설정

local function settings(content: Frame, _ctx: Context)
	local list = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		Ui.new("UIListLayout", {
			Padding = UDim.new(0, 10),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local options = { "배경 음악", "효과음", "다른 플레이어 숨기기", "저사양 모드" }
	for i, name in options do
		local row = card(list, i)
		row.Size = UDim2.new(1, -20, 0, 60)
		Ui.label({
			Text = name,
			TextColor3 = C.TextDark,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -140, 1, 0),
			Parent = row,
		}, 24)
		local on = i <= 2
		local toggle = Ui.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(100, 40),
			Parent = row,
		}, C.Green, C.GreenDark, "켜짐")
		local function refresh()
			toggle.Label.Text = if on then "켜짐" else "꺼짐"
			if on then
				Ui.setButtonColor(toggle, C.Green, C.GreenDark)
			else
				Ui.setButtonColor(toggle, C.Red, Color3.fromRGB(200, 40, 40))
			end
		end
		refresh()
		toggle.MouseButton1Click:Connect(function()
			-- TODO: 실제 설정 적용 (SoundGroup 볼륨, 캐릭터 투명도 등)
			on = not on
			refresh()
		end)
	end
end

---------------------------------------------------------------- 환생

local function rebirth(content: Frame, ctx: Context)
	icon(content, Icons.Rebirth, UDim2.fromScale(0.5, 0.22), UDim2.fromOffset(100, 100))
	Ui.label({
		Text = "코인 1,000,000 을 모으면 환생할 수 있어요\n환생하면 코인이 초기화되고 영구 배율 +50%!",
		TextColor3 = C.TextDark,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.new(1, -40, 0, 70),
		Parent = content,
	}, 22)
	local button = Ui.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromOffset(220, 50),
		Parent = content,
	}, Color3.fromRGB(190, 110, 255), Color3.fromRGB(140, 60, 220), "환생하기")
	button.MouseButton1Click:Connect(function()
		ctx.toast("코인이 부족해요!")
	end)
end

---------------------------------------------------------------- 퀘스트

local QUESTS = {
	{ "물고기 10마리 잡기", 3, 10, "코인 300" },
	{ "수심 50m 도달하기", 22, 50, "젬 10" },
	{ "보물상자 3개 열기", 0, 3, "코인 1,000" },
}

local function quests(content: Frame, _ctx: Context)
	local list = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		Ui.new("UIListLayout", {
			Padding = UDim.new(0, 10),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, q in QUESTS do
		local row = card(list, i)
		row.Size = UDim2.new(1, -20, 0, 84)
		Ui.label({
			Text = q[1],
			TextColor3 = C.TextDark,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(16, 8),
			Size = UDim2.new(0.65, 0, 0, 28),
			Parent = row,
		}, 24)
		Ui.label({
			Text = `보상: {q[4]}`,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 8),
			Size = UDim2.new(0.3, 0, 0, 28),
			Parent = row,
		}, 20)
		local bar = Ui.new("Frame", {
			Position = UDim2.new(0, 16, 0, 46),
			Size = UDim2.new(1, -32, 0, 26),
			BackgroundColor3 = Color3.fromRGB(210, 215, 230),
			Parent = row,
		}, { Ui.corner(13), Ui.stroke(C.Outline, 2) })
		Ui.new("Frame", {
			Size = UDim2.fromScale(q[2] / q[3], 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = bar,
		}, { Ui.corner(13), Ui.gradient(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 160, 30)) })
		Ui.label({
			Text = `{q[2]} / {q[3]}`,
			Size = UDim2.fromScale(1, 1),
			Parent = bar,
		}, 18)
	end
end

---------------------------------------------------------------- 룰렛

local SPIN_REWARDS = {
	{ "Coins", 100 },
	{ "Coins", 500 },
	{ "Coins", 2500 },
	{ "Gems", 5 },
	{ "Gems", 25 },
}

local function spin(content: Frame, ctx: Context)
	local wheel = icon(content, Icons.Spin, UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(200, 200))
	local spins = 1
	local button = Ui.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromOffset(240, 52),
		Parent = content,
	}, Color3.fromRGB(255, 120, 80), Color3.fromRGB(230, 70, 40), "무료 스핀 (1회)")
	local spinning = false
	button.MouseButton1Click:Connect(function()
		if spinning then
			return
		end
		if spins <= 0 then
			ctx.toast("스핀이 없어요! 상점에서 더 구매하세요")
			return
		end
		spinning = true
		spins -= 1
		button.Label.Text = `무료 스핀 ({spins}회)`
		for i = 1, 24 do
			wheel.Rotation += 15 + i
			task.wait(0.03 + i * 0.004)
		end
		local reward = SPIN_REWARDS[math.random(#SPIN_REWARDS)]
		ctx.grant(reward[1], reward[2])
		spinning = false
		ctx.setBadge("Spin", spins > 0)
	end)
	ctx.setBadge("Spin", true)
end

---------------------------------------------------------------- VIP

local function vip(content: Frame, ctx: Context)
	local perks = {
		{ Icons.Crown, "이름 옆 VIP 태그" },
		{ Icons.Coin, "코인 획득 +50%" },
		{ Icons.Spin, "매일 룰렛 무료 스핀 +1" },
		{ Icons.Gift, "VIP 전용 선물 상자" },
	}
	for i, perk in perks do
		local y = 10 + (i - 1) * 50
		icon(content, perk[1], UDim2.fromOffset(60, y + 20), UDim2.fromOffset(40, 40))
		Ui.label({
			Text = perk[2],
			TextColor3 = C.TextDark,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(95, y + 2),
			Size = UDim2.new(1, -130, 0, 36),
			Parent = content,
		}, 26)
	end
	local buy = Ui.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = UDim2.fromOffset(240, 52),
		Parent = content,
	}, Color3.fromRGB(255, 215, 70), Color3.fromRGB(240, 160, 20), "R$ 399 구매")
	buy.MouseButton1Click:Connect(function()
		-- TODO: MarketplaceService:PromptGamePassPurchase
		ctx.toast("VIP 게임패스가 아직 연결되지 않았어요")
	end)
end

---------------------------------------------------------------- 빈 슬롯 (펫, 인벤토리)

local function slots(emptyText: string): Builder
	return function(content: Frame, _ctx: Context)
		local grid = scrollGrid(content, UDim2.fromOffset(96, 96), 8)
		for i = 1, 18 do
			local c = card(grid, i, Color3.fromRGB(215, 222, 240))
			if i == 1 then
				Ui.label({
					Text = emptyText,
					TextColor3 = C.Gray,
					Size = UDim2.fromScale(1, 1),
					Parent = c,
				}, 16)
			end
		end
	end
end

return {
	Shop = shop,
	Daily = daily,
	Gifts = gifts,
	Codes = codes,
	Settings = settings,
	Rebirth = rebirth,
	Quests = quests,
	Spin = spin,
	Vip = vip,
	Pets = slots("펫 없음"),
	Inventory = slots("비어 있음"),
} :: { [string]: Builder }
