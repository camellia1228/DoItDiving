--!strict
-- 각 버튼이 여는 창의 내용물.
-- 지금은 화면 확인용 데모 데이터이고, 실제 보상·구매는 나중에 서버(RemoteEvent, MarketplaceService)와 연결해야 한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
	local spinning = false

	------------------------------------------------ 배경: 진한 보라 + 도는 빛살 + 반짝이는 별
	-- CanvasGroup 은 돌아간 자식도 잘라 줘서 빛살이 창 밖으로 안 샌다
	local bg = Ui.new("CanvasGroup", {
		Name = "Backdrop",
		Position = UDim2.fromOffset(-16, -32),
		Size = UDim2.new(1, 32, 1, 48),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 0,
		Parent = content,
	}, {
		Ui.corner(18),
		Ui.new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 30, 200)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(60, 10, 130)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 30, 150)),
			}),
			Rotation = 35,
		}),
	})
	local rays = Ui.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, WHEEL_SIZE / 2 + 34, 0.5, 14),
		Size = UDim2.fromOffset(10, 10),
		Parent = bg,
	})
	for i = 0, 11 do
		Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(70, 1100),
			Rotation = i * 15,
			BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(255, 220, 80) else Color3.fromRGB(255, 120, 220),
			BorderSizePixel = 0,
			Parent = rays,
		}, {
			Ui.new("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.35, 0.35),
					NumberSequenceKeypoint.new(0.5, 0.1),
					NumberSequenceKeypoint.new(0.65, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	-- 반짝이는 별
	local stars: { Frame } = {}
	for i = 1, 22 do
		local size = math.random(5, 11)
		stars[i] = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(math.random(), math.random()),
			Size = UDim2.fromOffset(size, size),
			Rotation = 45,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = math.random(),
			BorderSizePixel = 0,
			Parent = bg,
		})
	end

	------------------------------------------------ 룰렛
	local stage = Ui.new("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, WHEEL_SIZE / 2 + 18, 0.5, 6),
		Size = UDim2.fromOffset(WHEEL_SIZE, WHEEL_SIZE),
		Parent = content,
	})
	-- 뒤쪽 금빛 후광 (두근두근)
	local halo = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.18, 1.18),
		BackgroundColor3 = Color3.fromRGB(255, 230, 90),
		Parent = stage,
	}, {
		Ui.corner(999),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 200), Color3.fromRGB(255, 170, 40)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(0.6, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	Ui.loop(halo, 0.9, { Size = UDim2.fromScale(1.3, 1.3) }, Enum.EasingStyle.Sine)

	-- 무지개 네온 고리 (그라데이션이 빙글빙글 돈다)
	local neonRing = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 42, 1, 42),
		BackgroundTransparency = 1,
		Parent = stage,
	}, { Ui.corner(999) })
	local ringStroke = Ui.new("UIStroke", {
		Thickness = 7,
		Color = Color3.new(1, 1, 1),
		Parent = neonRing,
	})
	local ringGradient = Ui.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 80)),
			ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 40)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(80, 255, 90)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(40, 210, 255)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 70, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 50, 80)),
		}),
		Parent = ringStroke,
	})

	-- 금색 테두리 + 전구
	local rim = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 28, 1, 28),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
		Parent = stage,
	}, {
		Ui.corner(999),
		Ui.stroke(C.Outline, 4),
		Ui.new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 150)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 190, 30)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 110, 0)),
			}),
			Rotation = 90,
		}),
	})
	local bulbs: { Frame } = {}
	for i = 1, 20 do
		local a = math.rad((i - 1) * 18)
		local r = (WHEEL_SIZE + 28) / 2 - 7
		bulbs[i] = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 3,
			Parent = rim,
		}, {
			Ui.corner(6),
			Ui.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(255, 255, 200), Transparency = 0.3 }),
		})
	end

	-- 바퀴 (칸 글씨는 바퀴 자식이라 같이 돈다)
	local wheel = Ui.new("ImageLabel", {
		Name = "Wheel",
		BackgroundTransparency = 1,
		Image = Icons.WheelFace,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
		Parent = stage,
	})
	local slotLabels: { TextLabel } = {}
	for i, slice in SPIN_SLICES do
		local slot = Ui.new("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Rotation = (i - 0.5) * SLICE_ANGLE,
			ZIndex = 5,
			Parent = wheel,
		})
		local jackpot = slice.amount >= 5000
		Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = if jackpot then Icons.Crown else Icons.Coin,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.07),
			Size = UDim2.fromOffset(42, 42),
			ZIndex = 5,
			Parent = slot,
		})
		slotLabels[i] = Ui.label({
			Text = shortAmount(slice.amount),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.2),
			Size = UDim2.fromOffset(76, 28),
			ZIndex = 6,
			Parent = slot,
		}, 26)
		if jackpot then
			slotLabels[i].TextColor3 = Color3.fromRGB(255, 235, 60)
		end
		Ui.new("UIScale", { Parent = slotLabels[i] })
	end

	-- 가운데 금색 단추
	local hub = Ui.new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(84, 84),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 7,
		Parent = stage,
	}, {
		Ui.corner(999),
		Ui.stroke(C.Outline, 4),
		Ui.bevel(Color3.fromRGB(255, 225, 80), Color3.fromRGB(235, 140, 0)),
	})
	Ui.gloss(hub, 42, 7)
	Ui.label({
		Text = "SPIN",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 8,
		Parent = hub,
	}, 26)
	Ui.loop(hub, 0.5, { Size = UDim2.fromOffset(92, 92) }, Enum.EasingStyle.Sine)

	-- 12시 바늘: 큰 빨간 보석 (칸을 지날 때마다 툭툭)
	local pointer = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, -10),
		Size = UDim2.fromOffset(42, 42),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 9,
		Parent = stage,
	}, {
		Ui.corner(8),
		Ui.stroke(C.Outline, 4),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 140, 140), Color3.fromRGB(200, 0, 20)),
			Rotation = 45,
		}),
	})
	Ui.gloss(pointer, 8, 9)

	------------------------------------------------ 오른쪽: 제목 + 버튼
	local side = Ui.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.new(1, -(WHEEL_SIZE + 56), 1, -6),
		Parent = content,
	})
	local title = Ui.label({
		Text = "SPIN TO\nWIN!",
		Size = UDim2.new(1, 0, 0, 110),
		Parent = side,
	}, 52)
	local titleGradient = Ui.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 80)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 120, 200)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(100, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 80)),
		}),
		Parent = title,
	})
	Ui.wobble(title, 4)
	local sub = Ui.label({
		Text = "JACKPOT 5,000 Cash!",
		Position = UDim2.fromOffset(0, 112),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = side,
	}, 24)
	sub.TextColor3 = Color3.fromRGB(255, 230, 60)
	local countLabel = Ui.label({
		Text = "",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -100),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = side,
	}, 30)
	local button = Ui.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -10, 0, 76),
		Parent = side,
	}, Color3.fromRGB(120, 255, 80), Color3.fromRGB(25, 170, 40), "SPIN!")
	local buttonLabel = button:FindFirstChild("Label", true)
	local sizeLimit = buttonLabel and buttonLabel:FindFirstChildOfClass("UITextSizeConstraint")
	if sizeLimit then
		sizeLimit.MaxTextSize = 46
	end
	Ui.shine(button, 10, 5)
	Ui.loop(button, 0.5, { Size = UDim2.new(1, 0, 0, 84) }, Enum.EasingStyle.Sine) -- addPress 의 UIScale 과 안 겹치게 Size 로 두근

	------------------------------------------------ 당첨 연출용
	local flash = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		ZIndex = 18,
		Parent = bg,
	})
	local winLabel = Ui.label({
		Text = "",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(460, 90),
		ZIndex = 20,
		Parent = stage,
	}, 72)
	Ui.new("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 250, 150), Color3.fromRGB(255, 170, 20)),
		Rotation = 90,
		Parent = winLabel,
	})
	local winScale = Ui.new("UIScale", { Parent = winLabel })

	local function refresh()
		countLabel.Text = `Spins left: {spins}`
		ctx.setBadge("Spin", spins > 0)
	end
	refresh()

	-- 계속 움직이는 것들: 빛살 회전, 무지개 고리, 제목 색, 별 반짝, 전구
	local clock = 0
	local step = 0
	local bulbTimer = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not content.Parent then
			conn:Disconnect()
			return
		end
		if not content.Visible then
			return
		end
		clock += dt
		local fast = if spinning then 4 else 1
		rays.Rotation = (rays.Rotation + dt * 18 * fast) % 360
		ringGradient.Rotation = (ringGradient.Rotation + dt * 120 * fast) % 360
		titleGradient.Offset = Vector2.new(math.sin(clock * 1.5) * 0.5, 0)
		for i, star in stars do
			star.BackgroundTransparency = 0.5 + 0.5 * math.sin(clock * 3 + i * 1.7)
		end
		bulbTimer += dt
		if bulbTimer >= (if spinning then 0.06 else 0.25) then
			bulbTimer = 0
			step += 1
			for i, bulb in bulbs do
				local k = (i + step) % 3
				bulb.BackgroundColor3 = if k == 0
					then Color3.fromRGB(255, 255, 255)
					elseif k == 1 then Color3.fromRGB(255, 60, 90)
					else Color3.fromRGB(255, 220, 40)
			end
		end
	end)

	local function burst()
		local colors = { Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 220, 50), Color3.fromRGB(70, 220, 255), Color3.fromRGB(120, 255, 90), Color3.fromRGB(220, 90, 255) }
		for _ = 1, 60 do
			local piece = Ui.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 24)),
				Rotation = math.random(0, 360),
				BackgroundColor3 = colors[math.random(#colors)],
				ZIndex = 19,
				Parent = stage,
			})
			local a = math.random() * math.pi * 2
			local d = math.random(160, 380)
			local tween = TweenService:Create(piece, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d + 60),
				Rotation = piece.Rotation + math.random(-540, 540),
				BackgroundTransparency = 1,
			})
			tween:Play()
			tween.Completed:Once(function()
				piece:Destroy()
			end)
		end
		-- 지폐가 위로 우수수
		for _ = 1, 14 do
			local cash = Ui.new("ImageLabel", {
				BackgroundTransparency = 1,
				Image = Icons.Coin,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, math.random(-80, 80), 0.5, math.random(-20, 40)),
				Size = UDim2.fromOffset(44, 44),
				Rotation = math.random(-30, 30),
				ZIndex = 19,
				Parent = stage,
			})
			local tween = TweenService:Create(cash, TweenInfo.new(0.9 + math.random() * 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, math.random(-220, 220), 0, -320),
				Rotation = math.random(-200, 200),
				ImageTransparency = 0.3,
			})
			task.delay(math.random() * 0.25, function()
				tween:Play()
			end)
			tween.Completed:Once(function()
				cash:Destroy()
			end)
		end
		-- 번쩍
		flash.BackgroundTransparency = 0.2
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	end

	local function shake()
		local origin = stage.Position
		for i = 1, 8 do
			stage.Position = origin + UDim2.fromOffset(math.random(-7, 7), math.random(-7, 7))
			task.wait(0.03)
		end
		stage.Position = origin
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
		local final = wheel.Rotation + ((360 - center) - current) % 360 + 360 * 7
		-- 칸 안에서 살짝 비껴 서게 (딱 가운데만 서면 가짜 같음)
		final += (math.random() - 0.5) * SLICE_ANGLE * 0.6

		local value = Instance.new("NumberValue")
		value.Value = wheel.Rotation
		local lastSlot = math.floor(wheel.Rotation / SLICE_ANGLE)
		local tickConn = value.Changed:Connect(function(v)
			wheel.Rotation = v
			local slot = math.floor(v / SLICE_ANGLE)
			if slot ~= lastSlot then
				lastSlot = slot
				pointer.Rotation = 15
				TweenService:Create(pointer, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Rotation = 45 }):Play()
			end
		end)
		local tween = TweenService:Create(value, TweenInfo.new(5.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Value = final })
		tween:Play()
		tween.Completed:Wait()
		tickConn:Disconnect()
		value:Destroy()
		wheel.Rotation = final % 360

		-- 당첨 연출
		local amount = SPIN_SLICES[index].amount
		local slotScale = slotLabels[index]:FindFirstChildOfClass("UIScale") :: UIScale
		TweenService:Create(slotScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 5, true), { Scale = 1.8 }):Play()
		burst()
		task.spawn(shake)
		winLabel.Text = if amount >= 5000 then "JACKPOT!!" else `+{Ui.formatNumber(amount)} Cash!`
		winLabel.Visible = true
		winScale.Scale = 0.1
		TweenService:Create(winScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
		ctx.grant("Coins", amount)
		spinning = false
		task.delay(2.4, function()
			if not spinning then
				winLabel.Visible = false
			end
		end)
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
	Spin = spin,
	Vip = vip,
	Pets = slots("No pets"),
} :: { [string]: Builder }
