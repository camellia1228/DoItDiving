--!strict
-- 양산형 시뮬레이터 스타일 HUD
--   왼쪽: 큰 상점/인덱스 버튼 + 아래 작은 버튼 2열 (선물, 일일보상, 코드, 설정)
--   오른쪽: 큰 펫 버튼 + VIP  (룰렛은 해변의 대형 룰렛을 눌러서 연다)
--   위쪽: 코인 표시 (+ 누르면 상점)
--   아래 가운데: 다이빙! / 로비로 순간이동 버튼
--   버튼을 누르면 가운데에 창이 뜬다. 창 내용은 Panels.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Ui)
local Panels = require(script.Panels)
local Icons = require(script.Icons)
local DiveZones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiveZones"))

local C = Ui.Colors

type MenuButton = { id: string, title: string, icon: string, top: Color3, bottom: Color3 }

-- 큰 버튼: 왼쪽 위 상점/인덱스, 오른쪽 위 펫. 전부 진한 색 + 광택 + 반짝임 + 아이콘 둥실
type BigButton = { id: string, title: string?, icon: string, iconColor: Color3?, top: Color3, bottom: Color3 }

local BIG_LEFT: { BigButton } = {
	{ id = "Shop", title = "Shop", icon = Icons.Shop, top = Color3.fromRGB(255, 95, 95), bottom = Color3.fromRGB(215, 20, 50) },
	{ id = "Index", title = "Index", icon = Icons.Book, top = Color3.fromRGB(80, 200, 255), bottom = Color3.fromRGB(30, 90, 235) },
}

local BIG_RIGHT: { BigButton } = {
	{
		id = "Pets",
		icon = Icons.PawWhite,
		iconColor = Color3.fromRGB(35, 120, 255),
		top = Color3.fromRGB(255, 225, 60),
		bottom = Color3.fromRGB(255, 135, 0),
	},
}

-- 작은 버튼. 가방/환생/퀘스트는 아직 기능이 없어 뺐다 (Panels 에 화면도 없음)
local LEFT_BUTTONS: { MenuButton } = {
	{ id = "Gifts", title = "Gifts", icon = Icons.Gift, top = Color3.fromRGB(255, 90, 210), bottom = Color3.fromRGB(205, 25, 150) },
	{ id = "Daily", title = "Daily", icon = Icons.Calendar, top = Color3.fromRGB(60, 215, 255), bottom = Color3.fromRGB(20, 110, 245) },
	{ id = "Codes", title = "Codes", icon = Icons.Codes, top = Color3.fromRGB(150, 255, 70), bottom = Color3.fromRGB(30, 185, 50) },
	{ id = "Settings", title = "Settings", icon = Icons.Settings, top = Color3.fromRGB(200, 120, 255), bottom = Color3.fromRGB(120, 40, 235) },
}

local RIGHT_BUTTONS: { MenuButton } = {
	{ id = "Vip", title = "VIP", icon = Icons.Crown, top = Color3.fromRGB(255, 240, 70), bottom = Color3.fromRGB(245, 150, 0) },
}

local PANEL_TITLES: { [string]: string } = {
	Index = "Index",
	Shop = "Shop",
	Gifts = "Playtime Gifts",
	Daily = "Daily Rewards",
	Pets = "Pets",
	Codes = "Codes",
	Settings = "Settings",
	Spin = "Lucky Spin",
	Vip = "VIP",
}

local BUTTON_SIZE = 76
local BIG_SIZE = 96
local GAP = 8

local Hud = {}

-- mount() 가 끝나면 진짜 창 열기 함수로 바뀐다
Hud.open = function(_id: string) end

function Hud.mount()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local old = playerGui:FindFirstChild("Hud")
	if old then
		old:Destroy()
	end

	local gui: ScreenGui = Ui.new("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})

	-------------------------------------------------- 화면 크기에 맞춘 배율
	local scalers: { UIScale } = {}
	local function responsive(frame: GuiObject)
		table.insert(scalers, Ui.new("UIScale", { Parent = frame }))
	end
	local function updateScale()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local scale = math.clamp(viewport.Y / 820, 0.55, 1.25)
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			scale = math.max(scale, 0.7) -- 폰에서는 손가락으로 누를 수 있게 너무 작아지지 않게
		end
		for _, s in scalers do
			s.Scale = scale
		end
	end

	-------------------------------------------------- 알림 토스트
	local toastLabel = Ui.label({
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(600, 40),
		TextTransparency = 1,
		ZIndex = 50,
		Parent = gui,
	}, 30)
	local toastStroke = toastLabel:FindFirstChildOfClass("UIStroke") :: UIStroke
	toastLabel.Text = ""
	toastStroke.Transparency = 1
	local toastId = 0
	local function toast(message: string)
		toastId += 1
		local myId = toastId
		toastLabel.Text = message
		toastLabel.TextTransparency = 0
		toastStroke.Transparency = 0
		task.delay(2, function()
			if toastId ~= myId then
				return
			end
			local info = TweenInfo.new(0.4)
			TweenService:Create(toastLabel, info, { TextTransparency = 1 }):Play()
			TweenService:Create(toastStroke, info, { Transparency = 1 }):Play()
		end)
	end

	-------------------------------------------------- 재화 표시 (위쪽)
	local topBar = Ui.new("Frame", {
		Name = "Currency",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(260, 58),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	responsive(topBar)

	-- 재화는 서버가 플레이어 Attribute("Coins")로 들고 있다 (Currency.luau)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local amountLabels: { [string]: TextLabel } = {}

	local openPanel: (id: string) -> ()

	local function currencyPill(id: string, image: string, color: Color3, order: number)
		local pill = Ui.new("Frame", {
			LayoutOrder = order,
			Size = UDim2.fromOffset(250, 54),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = topBar,
		}, {
			Ui.corner(27),
			Ui.stroke(Color3.fromRGB(255, 205, 40), 4), -- 금색 테두리
			Ui.bevel(Color3.fromRGB(40, 120, 60), Color3.fromRGB(15, 60, 30)),
		})
		Ui.gloss(pill, 27, 1)
		local cashIcon = Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = image,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -14, 0.5, 0),
			Size = UDim2.fromOffset(66, 66),
			ZIndex = 3,
			Parent = pill,
		})
		Ui.wobble(cashIcon, 10)
		amountLabels[id] = Ui.label({
			Text = "0",
			TextColor3 = C.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(58, 4),
			Size = UDim2.new(1, -110, 1, -8),
			ZIndex = 2,
			Parent = pill,
		}, 36)
		amountLabels[id].TextColor3 = color
		Ui.shine(pill, 27, 4)
		local plus = Ui.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			ZIndex = 5,
			Parent = pill,
		}, Color3.fromRGB(120, 255, 80), Color3.fromRGB(30, 175, 40), "+")
		plus.MouseButton1Click:Connect(function()
			openPanel("Shop")
		end)
	end
	currencyPill("Coins", Icons.Coin, Color3.fromRGB(200, 255, 90), 1)

	local currencyNames = { Coins = "Cash" }
	-- 잔액이 바뀌면 숫자 갱신 + 통통 튀는 효과
	for currency, label in amountLabels do
		local last: number? = nil
		local function refresh()
			local value = (player:GetAttribute(currency) :: number?) or 0
			label.Text = Ui.formatNumber(value)
			if last ~= nil and value ~= last then
				local scale = label:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Parent = label })
				scale.Scale = 1.35
				TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
			last = value
		end
		player:GetAttributeChangedSignal(currency):Connect(refresh)
		refresh()
	end

	-- TODO: 보상 판정이 클라이언트 데모라 서버에 지급을 요청한다 (Currency.luau 참고)
	local demoGrant = remotes:WaitForChild("DemoGrant") :: RemoteEvent
	local function grant(currency: string, amount: number)
		demoGrant:FireServer(currency, amount)
		toast(`+{Ui.formatNumber(amount)} {currencyNames[currency] or currency}!`)
	end
	;(remotes:WaitForChild("Notify") :: RemoteEvent).OnClientEvent:Connect(function(message: string)
		toast(message)
	end)

	-------------------------------------------------- 메뉴 버튼
	local badges: { [string]: GuiObject } = {}

	-- 메뉴 버튼 공통: 입체 그라데이션 + 광택 + 가끔 반짝 + 아이콘 움직임 + 두근거리는 알림 뱃지
	--   층 순서(ZIndex): 판 → 광택 1 → 아이콘 2 → 글씨 3 → 반짝임 4 → 뱃지 6
	local function fancyButton(
		def: { id: string, title: string?, icon: string, iconColor: Color3?, top: Color3, bottom: Color3 },
		parent: Instance,
		order: number,
		big: boolean
	)
		local size = if big then BIG_SIZE else BUTTON_SIZE
		local radius = if big then 20 else 18
		local button = Ui.new("TextButton", {
			Name = def.id,
			LayoutOrder = order,
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = parent,
		}, {
			Ui.corner(radius),
			Ui.stroke(C.Outline, if big then 4.5 else 3.5),
			Ui.bevel(def.top, def.bottom),
		})
		Ui.gloss(button, radius, 1)

		local iconSize, iconY
		if big and def.title then
			iconSize, iconY = 86, -14 -- 큰 아이콘이 판 위로 튀어나옴
		elseif big then
			iconSize, iconY = 70, 13
		else
			iconSize, iconY = 54, 1
		end
		local icon = Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = def.icon,
			ImageColor3 = def.iconColor or Color3.new(1, 1, 1),
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, iconY),
			Size = UDim2.fromOffset(iconSize, iconSize),
			ZIndex = 2,
			Parent = button,
		})
		if big then
			Ui.bob(icon, 5)
		else
			Ui.wobble(icon, 8)
		end

		if def.title then
			Ui.label({
				Text = def.title,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -3),
				Size = UDim2.new(1, -4, 0, if big then 28 else 22),
				ZIndex = 3,
				Parent = button,
			}, if big then 26 else 21)
		end
		Ui.shine(button, radius, 4)

		local badge = Ui.label({
			Name = "Badge",
			Text = "!",
			Visible = false,
			BackgroundTransparency = 0,
			BackgroundColor3 = C.Red,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(if big then 30 else 26, if big then 30 else 26),
			ZIndex = 6,
			Parent = button,
		}, 22)
		Ui.corner(16).Parent = badge
		Ui.stroke(C.Outline, 2.5).Parent = badge
		Ui.pulse(badge, 1.2)
		badges[def.id] = badge

		Ui.addPress(button)
		button.MouseButton1Click:Connect(function()
			openPanel(def.id)
		end)
	end

	local function menuButton(def: MenuButton, parent: Instance, order: number)
		fancyButton(def, parent, order, false)
	end

	local function bigButton(def: BigButton, parent: Instance, order: number)
		fancyButton(def, parent, order, true)
	end

	-- 왼쪽: 큰 상점/인덱스 + 그 아래 작은 버튼 2열
	local gridRows = math.ceil(#LEFT_BUTTONS / 2)
	local gridHeight = BUTTON_SIZE * gridRows + GAP * (gridRows - 1)
	local leftColumn = Ui.new("Frame", {
		Name = "LeftMenu",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -16),
		Size = UDim2.fromOffset(BUTTON_SIZE * 2 + GAP, (BIG_SIZE + GAP) * #BIG_LEFT + gridHeight),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.new("UIListLayout", {
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	responsive(leftColumn)
	for i, def in BIG_LEFT do
		bigButton(def, leftColumn, i)
	end
	local leftGrid = Ui.new("Frame", {
		Name = "Grid",
		LayoutOrder = #BIG_LEFT + 1,
		Size = UDim2.fromOffset(BUTTON_SIZE * 2 + GAP, gridHeight),
		BackgroundTransparency = 1,
		Parent = leftColumn,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
			CellPadding = UDim2.fromOffset(GAP, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, def in LEFT_BUTTONS do
		menuButton(def, leftGrid, i)
	end

	-- 오른쪽: 큰 펫 버튼 + 그 아래 작은 버튼
	local rightHeight = (BIG_SIZE + GAP) * #BIG_RIGHT + BUTTON_SIZE * #RIGHT_BUTTONS + GAP * (#RIGHT_BUTTONS - 1)
	local rightColumn = Ui.new("Frame", {
		Name = "RightMenu",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(BIG_SIZE, rightHeight),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.new("UIListLayout", {
			Padding = UDim.new(0, GAP),
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	responsive(rightColumn)
	for i, def in BIG_RIGHT do
		bigButton(def, rightColumn, i)
	end
	for i, def in RIGHT_BUTTONS do
		menuButton(def, rightColumn, #BIG_RIGHT + i)
	end

	-------------------------------------------------- 가운데 창
	local backdrop = Ui.new("TextButton", {
		Name = "Backdrop",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})

	local holder = Ui.new("Frame", {
		Name = "PanelHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(620, 460),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 11,
		Parent = gui,
	})
	responsive(holder)

	local window = Ui.new("Frame", {
		Name = "Window",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.PanelBody,
		Parent = holder,
	}, {
		Ui.corner(20),
		Ui.stroke(C.Outline, 5),
		Ui.new("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 225, 255)),
			Rotation = 90,
		}),
	})
	local popScale = Ui.new("UIScale", { Parent = window })

	-- 헤더: 가로 그라데이션 (덮개도 같은 가로 그라데이션이라 이음새가 안 보임)
	local function headerGradient(): UIGradient
		return Ui.new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 220, 255)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(40, 120, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 70, 255)),
			}),
		})
	end
	local header = Ui.new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = window,
	}, {
		Ui.corner(20),
		headerGradient(),
	})
	-- 헤더 아래쪽 모서리는 각지게 보이도록 덮개
	Ui.new("Frame", {
		Position = UDim2.new(0, 0, 1, -20),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = header,
	}, {
		headerGradient(),
	})
	Ui.shine(header, 20, 2)

	local titleLabel = Ui.label({
		Text = "",
		Position = UDim2.fromOffset(20, 8),
		Size = UDim2.new(1, -100, 1, -16),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = header,
	}, 36)

	local closeButton = Ui.button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(48, 48),
		ZIndex = 3,
		Parent = window,
	}, Color3.fromRGB(255, 90, 90), Color3.fromRGB(210, 40, 40), "X")

	local body = Ui.new("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(16, 72),
		Size = UDim2.new(1, -32, 1, -88),
		BackgroundTransparency = 1,
		Parent = window,
	})

	local ctx: Panels.Context = {
		toast = toast,
		grant = grant,
		setBadge = function(id: string, visible: boolean)
			local badge = badges[id]
			if badge then
				badge.Visible = visible
			end
		end,
	}

	-- 창 내용은 미리 다 만들어 둔다 (선물 타이머, 알림 배지가 창을 안 열어도 돌아가게)
	local pages: { [string]: Frame } = {}
	for id, build in Panels do
		local page = Ui.new("Frame", {
			Name = id,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = body,
		})
		pages[id] = page
		task.spawn(build, page, ctx)
	end

	local currentId: string? = nil

	local function closePanel()
		if not currentId then
			return
		end
		currentId = nil
		local tween = TweenService:Create(popScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.6 })
		tween:Play()
		tween.Completed:Wait()
		if not currentId then
			holder.Visible = false
			backdrop.Visible = false
		end
	end

	openPanel = function(id: string)
		if currentId == id then
			closePanel()
			return
		end
		currentId = id
		for pageId, page in pages do
			page.Visible = pageId == id
		end
		titleLabel.Text = PANEL_TITLES[id] or id
		holder.Visible = true
		backdrop.Visible = true
		popScale.Scale = 0.6
		TweenService:Create(popScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	closeButton.MouseButton1Click:Connect(closePanel)
	backdrop.MouseButton1Click:Connect(closePanel)
	-- 맵 위 물건(해변 룰렛 등)이 창을 열 수 있게
	Hud.open = function(id: string)
		if currentId ~= id then
			openPanel(id)
		end
	end

	-------------------------------------------------- 다이빙 / 로비로 버튼 (아래 가운데)
	local travelHolder = Ui.new("Frame", {
		Name = "Travel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(270, 82),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	responsive(travelHolder)
	local travelButton = Ui.new("TextButton", {
		Name = "TravelButton",
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = travelHolder,
	}, {
		Ui.corner(24),
		Ui.stroke(C.Outline, 4.5),
		Ui.bevel(Color3.fromRGB(60, 215, 255), Color3.fromRGB(20, 95, 235)),
	})
	Ui.gloss(travelButton, 24, 1)
	local travelIcon = Ui.new("ImageLabel", {
		BackgroundTransparency = 1,
		Image = Icons.Wave,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(68, 68),
		ZIndex = 2,
		Parent = travelButton,
	})
	Ui.wobble(travelIcon, 12)
	local travelLabel = Ui.label({
		Text = "Dive!",
		Position = UDim2.fromOffset(80, 8),
		Size = UDim2.new(1, -92, 1, -16),
		ZIndex = 3,
		Parent = travelButton,
	}, 48)
	Ui.shine(travelButton, 24, 4)
	Ui.addPress(travelButton)
	-- 눌러 달라고 계속 두근두근
	Ui.loop(travelButton, 0.6, { Size = UDim2.fromScale(1.07, 1.07) }, Enum.EasingStyle.Quad)

	local teleportRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Teleport") :: RemoteEvent
	local inSea = false
	local function refreshTravel()
		if inSea then
			travelLabel.Text = "Lobby"
			travelIcon.Image = Icons.Home
			Ui.setButtonColor(travelButton, Color3.fromRGB(120, 255, 80), Color3.fromRGB(25, 170, 40))
		else
			travelLabel.Text = "Dive!"
			travelIcon.Image = Icons.Wave
			Ui.setButtonColor(travelButton, Color3.fromRGB(60, 215, 255), Color3.fromRGB(20, 95, 235))
		end
	end
	travelButton.MouseButton1Click:Connect(function()
		teleportRemote:FireServer(if inSea then "Lobby" else "Dive")
	end)
	task.spawn(function()
		while gui.Parent do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			-- 수면 바로 위(부두에서 떨어지는 중)도 바다로 친다
			local now = root ~= nil and DiveZones.isInSea(root.Position - Vector3.new(0, 4, 0))
			if now ~= inSea then
				inSea = now
				refreshTravel()
			end
			task.wait(0.25)
		end
	end)

	-------------------------------------------------- 배율 갱신 연결
	updateScale()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateScale)
	local function watchCamera()
		local camera = workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
		end
		updateScale()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	watchCamera()

	return gui
end

return Hud
