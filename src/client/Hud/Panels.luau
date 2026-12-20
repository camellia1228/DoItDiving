--!strict
-- 각 버튼이 여는 창의 내용물.
-- 지금은 화면 확인용 데모 데이터이고, 실제 보상·구매는 나중에 서버(RemoteEvent, MarketplaceService)와 연결해야 한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local DiveZones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiveZones"))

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
	{ icon = Icons.Coin, name = "1,000 Cash", price = "R$ 49" },
	{ icon = Icons.Coin, name = "10,000 Cash", price = "R$ 199" },
	{ icon = Icons.Coin, name = "50,000 Cash", price = "R$ 499" },
	{ icon = Icons.Coin, name = "2x Cash", price = "R$ 149", tag = "x2" },
	{ icon = Icons.Settings, name = "Auto Collect", price = "R$ 299", tag = "AUTO" },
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
			ctx.toast(`'{item.name}' isn't available yet`)
		end)
	end
end

---------------------------------------------------------------- 일일 보상

local DAILY = {
	{ Icons.Coin, "100 Cash", "Coins", 100 },
	{ Icons.Coin, "250 Cash", "Coins", 250 },
	{ Icons.Coin, "300 Cash", "Coins", 300 },
	{ Icons.Coin, "500 Cash", "Coins", 500 },
	{ Icons.Coin, "750 Cash", "Coins", 750 },
	{ Icons.Coin, "1,000 Cash", "Coins", 1000 },
	{ Icons.Gift, "3,000 Cash", "Coins", 3000 },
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
			Text = `Day {day}`,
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
			Text = "Claimed!",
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
	}, C.Green, C.GreenDark, "Claim Today's Reward!")

	claim.MouseButton1Click:Connect(function()
		if claimed then
			ctx.toast("Come back tomorrow!")
			return
		end
		claimed = true
		local reward = DAILY[today]
		ctx.grant(reward[3], reward[4])
		checks[today].Visible = true
		claim.Label.Text = "See you tomorrow"
		Ui.setButtonColor(claim, C.Gray, Color3.fromRGB(130, 135, 150))
		ctx.setBadge("Daily", false)
	end)
	ctx.setBadge("Daily", true)
end

---------------------------------------------------------------- 접속 선물 (플레이타임 보상)

local GIFTS = {
	{ minutes = 1, icon = Icons.Coin, text = "200 Cash", reward = { "Coins", 200 } },
	{ minutes = 3, icon = Icons.Coin, text = "300 Cash", reward = { "Coins", 300 } },
	{ minutes = 5, icon = Icons.Coin, text = "500 Cash", reward = { "Coins", 500 } },
	{ minutes = 10, icon = Icons.Coin, text = "1,000 Cash", reward = { "Coins", 1000 } },
	{ minutes = 15, icon = Icons.Coin, text = "2,000 Cash", reward = { "Coins", 2000 } },
	{ minutes = 20, icon = Icons.Gift, text = "5,000 Cash", reward = { "Coins", 5000 } },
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
					button.Label.Text = "Claimed"
					Ui.setButtonColor(button, C.Gray, Color3.fromRGB(130, 135, 150))
				elseif remaining <= 0 then
					anyReady = true
					button.Label.Text = "Claim!"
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
	DIVE = { "Coins", 1000 },
}

local function codes(content: Frame, ctx: Context)
	Ui.label({
		Text = "Enter a code to get rewards!",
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
		PlaceholderText = "Enter code...",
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
	}, C.Green, C.GreenDark, "Redeem")
	redeem.MouseButton1Click:Connect(function()
		local code = string.upper((box.Text:gsub("%s", "")))
		local reward = CODES[code]
		if not reward then
			ctx.toast("Invalid code")
		elseif used[code] then
			ctx.toast("Code already used")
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
	local options = { "Music", "Sound Effects", "Hide Other Players", "Low Graphics" }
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
		}, C.Green, C.GreenDark, "On")
		local function refresh()
			toggle.Label.Text = if on then "On" else "Off"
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

---------------------------------------------------------------- 룰렛

-- 바퀴 이미지(Icons.WheelFace)는 8칸. 12시 바로 오른쪽 칸부터 시계방향 순서.
-- weight 는 뽑힐 확률 비율 (큰 돈일수록 드물게)
local SPIN_SLICES = {
	{ amount = 100, weight = 30 },
	{ amount = 500, weight = 16 },
	{ amount = 250, weight = 24 },
	{ amount = 5000, weight = 2 },
	{ amount = 150, weight = 28 },
	{ amount = 1000, weight = 9 },
	{ amount = 300, weight = 22 },
	{ amount = 2500, weight = 4 },
}
local SLICE_ANGLE = 360 / #SPIN_SLICES
local WHEEL_SIZE = 330

local function shortAmount(n: number): string
	if n >= 1000 then
		return `{n / 1000}K`
	end
	return tostring(n)
end

local function pickSlice(): number
	local total = 0
	for _, s in SPIN_SLICES do
		total += s.weight
	end
	local r = math.random() * total
	for i, s in SPIN_SLICES do
		r -= s.weight
		if r <= 0 then
			return i
		end
	end
	return 1
end

local function spin(content: Frame, ctx: Context)
	local spins = 3 -- TODO: 서버에서 무료 스핀 개수 관리 (지금은 데모)

	------------------------------------------------ 왼쪽: 룰렛
	local stage = Ui.new("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, WHEEL_SIZE / 2 + 18, 0.5, 6),
		Size = UDim2.fromOffset(WHEEL_SIZE, WHEEL_SIZE),
		Parent = content,
	})
	-- 뒤에서 도는 빛살
	local rays = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.22, 1.22),
		BackgroundColor3 = Color3.fromRGB(255, 230, 90),
		BackgroundTransparency = 0.35,
		Parent = stage,
	}, {
		Ui.corner(999),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 250, 180), Color3.fromRGB(255, 170, 40)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.7, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	Ui.loop(rays, 1.2, { Size = UDim2.fromScale(1.3, 1.3) }, Enum.EasingStyle.Sine)
	-- 금색 테두리 + 전구
	local rim = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 22, 1, 22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = stage,
	}, {
		Ui.corner(999),
		Ui.stroke(C.Outline, 4),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 235, 110), Color3.fromRGB(230, 140, 10)),
			Rotation = 90,
		}),
	})
	local bulbs: { Frame } = {}
	for i = 1, 16 do
		local a = math.rad((i - 1) * 22.5)
		local r = (WHEEL_SIZE + 22) / 2 - 6
		bulbs[i] = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r),
			Size = UDim2.fromOffset(9, 9),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 2,
			Parent = rim,
		}, { Ui.corner(5) })
	end

	-- 바퀴 (칸 글씨는 바퀴 자식이라 같이 돈다)
	local wheel = Ui.new("ImageLabel", {
		Name = "Wheel",
		BackgroundTransparency = 1,
		Image = Icons.WheelFace,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Parent = stage,
	})
	local slotLabels: { TextLabel } = {}
	for i, slice in SPIN_SLICES do
		local slot = Ui.new("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Rotation = (i - 0.5) * SLICE_ANGLE,
			ZIndex = 4,
			Parent = wheel,
		})
		Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = Icons.Coin,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.08),
			Size = UDim2.fromOffset(38, 38),
			ZIndex = 4,
			Parent = slot,
		})
		slotLabels[i] = Ui.label({
			Text = shortAmount(slice.amount),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.2),
			Size = UDim2.fromOffset(70, 26),
			ZIndex = 5,
			Parent = slot,
		}, 24)
		Ui.new("UIScale", { Parent = slotLabels[i] })
	end

	-- 가운데 금색 단추
	local hub = Ui.new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(78, 78),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 6,
		Parent = stage,
	}, {
		Ui.corner(999),
		Ui.stroke(C.Outline, 4),
		Ui.bevel(Color3.fromRGB(255, 225, 80), Color3.fromRGB(235, 140, 0)),
	})
	Ui.label({
		Text = "SPIN",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 7,
		Parent = hub,
	}, 24)

	-- 12시 바늘 (빨간 마름모, 칸을 지날 때마다 툭툭 튕김)
	local pointer = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, -6),
		Size = UDim2.fromOffset(34, 34),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 8,
		Parent = stage,
	}, {
		Ui.corner(6),
		Ui.stroke(C.Outline, 3.5),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 110, 110), Color3.fromRGB(215, 20, 30)),
			Rotation = 45,
		}),
	})

	------------------------------------------------ 오른쪽: 설명 + 버튼
	local side = Ui.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(1, -(WHEEL_SIZE + 60), 1, -10),
		Parent = content,
	})
	local title = Ui.label({
		Text = "SPIN TO WIN!",
		Size = UDim2.new(1, 0, 0, 52),
		Parent = side,
	}, 44)
	title.TextColor3 = Color3.fromRGB(255, 225, 60)
	Ui.label({
		Text = "Win up to 5,000 Cash!",
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = side,
	}, 24)
	local countLabel = Ui.label({
		Text = "",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = side,
	}, 30)
	local button = Ui.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(1, -10, 0, 72),
		Parent = side,
	}, Color3.fromRGB(120, 255, 80), Color3.fromRGB(25, 170, 40), "SPIN!")
	Ui.shine(button, 10, 5)
	Ui.loop(button, 0.55, { Size = UDim2.new(1, -2, 0, 78) }, Enum.EasingStyle.Sine) -- addPress 의 UIScale 과 안 겹치게 Size 로 두근

	-- 당첨 글씨 (가운데 위로 튀어나옴)
	local winLabel = Ui.label({
		Text = "",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 80),
		ZIndex = 20,
		Parent = stage,
	}, 64)
	winLabel.TextColor3 = Color3.fromRGB(255, 230, 60)
	local winScale = Ui.new("UIScale", { Parent = winLabel })

	local function refresh()
		countLabel.Text = `Spins left: {spins}`
		ctx.setBadge("Spin", spins > 0)
	end
	refresh()

	-- 전구 깜빡임 (돌 때는 빠르게)
	local spinning = false
	task.spawn(function()
		local step = 0
		while stage.Parent do
			step += 1
			for i, bulb in bulbs do
				local on = (i + step) % 2 == 0
				bulb.BackgroundColor3 = if on then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(255, 70, 70)
			end
			task.wait(if spinning then 0.08 else 0.4)
		end
	end)

	local function confetti()
		local colors = { Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 220, 50), Color3.fromRGB(70, 220, 255), Color3.fromRGB(120, 255, 90), Color3.fromRGB(220, 90, 255) }
		for _ = 1, 28 do
			local piece = Ui.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22)),
				Rotation = math.random(0, 360),
				BackgroundColor3 = colors[math.random(#colors)],
				ZIndex = 19,
				Parent = stage,
			})
			local a = math.random() * math.pi * 2
			local d = math.random(160, 300)
			local tween = TweenService:Create(piece, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d),
				Rotation = piece.Rotation + math.random(-360, 360),
				BackgroundTransparency = 1,
			})
			tween:Play()
			tween.Completed:Once(function()
				piece:Destroy()
			end)
		end
	end

	local function doSpin()
		if spinning then
			return
		end
		if spins <= 0 then
			ctx.toast("No spins left! Get more in the Shop")
			return
		end
		spinning = true
		spins -= 1
		refresh()
		winLabel.Visible = false

		local index = pickSlice()
		local center = (index - 0.5) * SLICE_ANGLE
		local current = wheel.Rotation % 360
		local final = wheel.Rotation + ((360 - center) - current) % 360 + 360 * 6
		-- 칸 안에서 살짝 비껴 서게 (딱 가운데만 서면 가짜 같음)
		final += (math.random() - 0.5) * SLICE_ANGLE * 0.6

		local value = Instance.new("NumberValue")
		value.Value = wheel.Rotation
		local lastSlot = math.floor(wheel.Rotation / SLICE_ANGLE)
		local conn = value.Changed:Connect(function(v)
			wheel.Rotation = v
			local slot = math.floor(v / SLICE_ANGLE)
			if slot ~= lastSlot then
				lastSlot = slot
				pointer.Rotation = 20
				TweenService:Create(pointer, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Rotation = 45 }):Play()
			end
		end)
		local tween = TweenService:Create(value, TweenInfo.new(5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Value = final })
		tween:Play()
		tween.Completed:Wait()
		conn:Disconnect()
		value:Destroy()
		wheel.Rotation = final % 360

		-- 당첨 연출
		local amount = SPIN_SLICES[index].amount
		local slotScale = slotLabels[index]:FindFirstChildOfClass("UIScale") :: UIScale
		TweenService:Create(slotScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 3, true), { Scale = 1.6 }):Play()
		confetti()
		winLabel.Text = `+{Ui.formatNumber(amount)} Cash!`
		winLabel.Visible = true
		winScale.Scale = 0.2
		TweenService:Create(winScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		ctx.grant("Coins", amount)
		task.delay(2.2, function()
			if not spinning then
				winLabel.Visible = false
			end
		end)
		spinning = false
	end

	button.MouseButton1Click:Connect(doSpin)
	hub.MouseButton1Click:Connect(doSpin)
end

---------------------------------------------------------------- VIP

local function vip(content: Frame, ctx: Context)
	local perks = {
		{ Icons.Crown, "VIP tag next to your name" },
		{ Icons.Coin, "+50% Cash" },
		{ Icons.Spin, "+1 free spin every day" },
		{ Icons.Gift, "VIP-only gift chest" },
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
	}, Color3.fromRGB(255, 215, 70), Color3.fromRGB(240, 160, 20), "Buy for R$ 399")
	buy.MouseButton1Click:Connect(function()
		-- TODO: MarketplaceService:PromptGamePassPurchase
		ctx.toast("VIP Game Pass isn't set up yet")
	end)
end

---------------------------------------------------------------- 빈 슬롯 (펫)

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

---------------------------------------------------------------- 인덱스 (도감)
-- 구역마다 칸 하나. 아직 발견한 게 없으니 전부 "?" 로 잠겨 있다.
-- TODO: 바다 생물/아이템이 생기면 발견 기록(서버 저장)과 연결

local function index(content: Frame, _ctx: Context)
	Ui.label({
		Text = "Discover creatures in every zone to complete your Index!",
		TextColor3 = C.TextDark,
		Size = UDim2.new(1, 0, 0, 26),
		Parent = content,
	}, 20)
	local area = Ui.new("Frame", {
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.new(1, 0, 1, -32),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local grid = scrollGrid(area, UDim2.fromOffset(100, 110), 8)
	for _, zone in DiveZones.Zones do
		local c = card(grid, zone.index, Color3.fromRGB(215, 222, 240))
		Ui.label({
			Text = "?",
			TextColor3 = zone.color,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(60, 56),
			Parent = c,
		}, 50)
		Ui.label({
			Text = zone.name,
			TextColor3 = C.Gray,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.new(1, -8, 0, 20),
			Parent = c,
		}, 16)
	end
end

return {
	Index = index,
	Shop = shop,
	Daily = daily,
	Gifts = gifts,
	Codes = codes,
	Settings = settings,
	Spin = spin,
	Vip = vip,
	Pets = slots("No pets"),
} :: { [string]: Builder }
