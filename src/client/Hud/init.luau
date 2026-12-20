--!strict
-- 양산형 시뮬레이터 스타일 HUD
--   왼쪽: 큰 상점/인덱스 버튼 + 아래 작은 버튼 2열 (선물, 일일보상, 가방, 환생, 코드, 설정)
--   오른쪽: 큰 펫 버튼 + 룰렛, 퀘스트, VIP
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

-- 큰 버튼: 왼쪽 위 상점/인덱스 (어두운 판 + 큰 아이콘 + 아래 글씨), 오른쪽 위 펫 (주황 판 + 파란 발바닥)
type BigButton = { id: string, title: string?, icon: string, iconColor: Color3?, top: Color3?, bottom: Color3? }

local BIG_LEFT: { BigButton } = {
	{ id = "Shop", title = "Shop", icon = Icons.Shop },
	{ id = "Index", title = "Index", icon = Icons.Book },
}

local BIG_RIGHT: { BigButton } = {
	{
		id = "Pets",
		icon = Icons.PawWhite,
		iconColor = Color3.fromRGB(35, 120, 255),
		top = Color3.fromRGB(255, 215, 70),
		bottom = Color3.fromRGB(255, 145, 20),
	},
}

local LEFT_BUTTONS: { MenuButton } = {
	{ id = "Gifts", title = "Gifts", icon = Icons.Gift, top = Color3.fromRGB(255, 120, 200), bottom = Color3.fromRGB(230, 60, 150) },
	{ id = "Daily", title = "Daily", icon = Icons.Calendar, top = Color3.fromRGB(90, 190, 255), bottom = Color3.fromRGB(40, 120, 240) },
	{ id = "Inventory", title = "Bag", icon = Icons.Backpack, top = Color3.fromRGB(230, 170, 110), bottom = Color3.fromRGB(180, 110, 60) },
	{ id = "Rebirth", title = "Rebirth", icon = Icons.Rebirth, top = Color3.fromRGB(190, 120, 255), bottom = Color3.fromRGB(130, 60, 220) },
	{ id = "Codes", title = "Codes", icon = Icons.Codes, top = Color3.fromRGB(80, 230, 210), bottom = Color3.fromRGB(20, 170, 160) },
	{ id = "Settings", title = "Settings", icon = Icons.Settings, top = Color3.fromRGB(190, 195, 210), bottom = Color3.fromRGB(120, 125, 145) },
}

local RIGHT_BUTTONS: { MenuButton } = {
	{ id = "Spin", title = "Spin", icon = Icons.Spin, top = Color3.fromRGB(255, 140, 90), bottom = Color3.fromRGB(235, 70, 40) },
	{ id = "Quests", title = "Quests", icon = Icons.Quest, top = Color3.fromRGB(110, 220, 255), bottom = Color3.fromRGB(40, 160, 220) },
	{ id = "Vip", title = "VIP", icon = Icons.Crown, top = Color3.fromRGB(255, 225, 80), bottom = Color3.fromRGB(240, 165, 20) },
}

local PANEL_TITLES: { [string]: string } = {
	Index = "Index",
	Shop = "Shop",
	Gifts = "Playtime Gifts",
	Daily = "Daily Rewards",
	Pets = "Pets",
	Inventory = "Inventory",
	Rebirth = "Rebirth",
	Codes = "Codes",
	Settings = "Settings",
	Spin = "Lucky Spin",
	Quests = "Quests",
	Vip = "VIP",
}

local BUTTON_SIZE = 76
local BIG_SIZE = 96
local GAP = 8

local Hud = {}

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
		Size = UDim2.fromOffset(2 * 200 + 16, 48),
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
			Size = UDim2.fromOffset(200, 44),
			BackgroundColor3 = Color3.fromRGB(30, 34, 50),
			BackgroundTransparency = 0.25,
			Parent = topBar,
		}, {
			Ui.corner(22),
			Ui.stroke(C.Outline, 3),
		})
		Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = image,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -6, 0.5, 0),
			Size = UDim2.fromOffset(50, 50),
			Parent = pill,
		})
		amountLabels[id] = Ui.label({
			Text = "0",
			TextColor3 = C.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(50, 4),
			Size = UDim2.new(1, -100, 1, -8),
			Parent = pill,
		}, 28)
		amountLabels[id].TextColor3 = color
		local plus = Ui.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			Size = UDim2.fromOffset(34, 34),
			Parent = pill,
		}, C.Green, C.GreenDark, "+")
		plus.MouseButton1Click:Connect(function()
			openPanel("Shop")
		end)
	end
	currencyPill("Coins", Icons.Coin, Color3.fromRGB(255, 225, 90), 1)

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

	local function menuButton(def: MenuButton, parent: Instance, order: number)
		local button = Ui.new("TextButton", {
			Name = def.id,
			LayoutOrder = order,
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = parent,
		}, {
			Ui.corner(18),
			Ui.stroke(C.Outline, 3),
			Ui.gradient(def.top, def.bottom),
		})
		Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = def.icon,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 4),
			Size = UDim2.fromOffset(48, 48),
			Parent = button,
		})
		Ui.label({
			Text = def.title,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, -6, 0, 22),
			Parent = button,
		}, 20)
		badges[def.id] = Ui.label({
			Name = "Badge",
			Text = "!",
			Visible = false,
			BackgroundTransparency = 0,
			BackgroundColor3 = C.Red,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(26, 26),
			ZIndex = 3,
			Parent = button,
		}, 20)
		Ui.corner(13).Parent = badges[def.id]
		Ui.stroke(C.Outline, 2.5).Parent = badges[def.id]
		Ui.addPress(button)
		button.MouseButton1Click:Connect(function()
			openPanel(def.id)
		end)
	end

	-- 큰 버튼 (상점/인덱스/펫)
	local function bigButton(def: BigButton, parent: Instance, order: number)
		local colored = def.top ~= nil
		local button = Ui.new("TextButton", {
			Name = def.id,
			LayoutOrder = order,
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.fromOffset(BIG_SIZE, BIG_SIZE),
			BackgroundColor3 = if colored then Color3.new(1, 1, 1) else Color3.fromRGB(40, 46, 66),
			BackgroundTransparency = if colored then 0 else 0.15,
			Parent = parent,
		}, {
			Ui.corner(18),
			Ui.stroke(C.Outline, if colored then 4 else 3),
		})
		if colored then
			Ui.gradient(def.top :: Color3, def.bottom :: Color3).Parent = button
		end
		Ui.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = def.icon,
			ImageColor3 = def.iconColor or Color3.new(1, 1, 1),
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			-- 글씨 있는 버튼은 아이콘을 크게 해서 위로 살짝 튀어나오게
			Position = if def.title then UDim2.new(0.5, 0, 0, -10) else UDim2.new(0.5, 0, 0, 14),
			Size = if def.title then UDim2.fromOffset(84, 84) else UDim2.fromOffset(68, 68),
			ZIndex = 2,
			Parent = button,
		})
		if def.title then
			Ui.label({
				Text = def.title,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.new(1, -6, 0, 26),
				ZIndex = 3,
				Parent = button,
			}, 24)
		end
		badges[def.id] = Ui.label({
			Name = "Badge",
			Text = "!",
			Visible = false,
			BackgroundTransparency = 0,
			BackgroundColor3 = C.Red,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(28, 28),
			ZIndex = 4,
			Parent = button,
		}, 22)
		Ui.corner(14).Parent = badges[def.id]
		Ui.stroke(C.Outline, 2.5).Parent = badges[def.id]
		Ui.addPress(button)
		button.MouseButton1Click:Connect(function()
			openPanel(def.id)
		end)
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
		Ui.stroke(C.Outline, 4),
	})
	local popScale = Ui.new("UIScale", { Parent = window })

	local header = Ui.new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundColor3 = C.PanelTop,
		Parent = window,
	}, {
		Ui.corner(20),
	})
	-- 헤더 아래쪽 모서리는 각지게 보이도록 덮개
	Ui.new("Frame", {
		Position = UDim2.new(0, 0, 1, -20),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundColor3 = C.PanelTop,
		BorderSizePixel = 0,
		Parent = header,
	})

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

	-------------------------------------------------- 다이빙 / 로비로 버튼 (아래 가운데)
	local travelHolder = Ui.new("Frame", {
		Name = "Travel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(240, 72),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	responsive(travelHolder)
	local travelButton = Ui.new("TextButton", {
		Name = "TravelButton",
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = travelHolder,
	}, {
		Ui.corner(20),
		Ui.stroke(C.Outline, 3.5),
		Ui.gradient(Color3.fromRGB(90, 200, 255), Color3.fromRGB(30, 110, 230)),
	})
	local travelIcon = Ui.new("ImageLabel", {
		BackgroundTransparency = 1,
		Image = Icons.Wave,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(58, 58),
		Parent = travelButton,
	})
	local travelLabel = Ui.label({
		Text = "Dive!",
		Position = UDim2.fromOffset(72, 8),
		Size = UDim2.new(1, -84, 1, -16),
		Parent = travelButton,
	}, 40)
	Ui.addPress(travelButton)

	local teleportRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Teleport") :: RemoteEvent
	local inSea = false
	local function refreshTravel()
		if inSea then
			travelLabel.Text = "Lobby"
			travelIcon.Image = Icons.Home
			Ui.setButtonColor(travelButton, C.Green, C.GreenDark)
		else
			travelLabel.Text = "Dive!"
			travelIcon.Image = Icons.Wave
			Ui.setButtonColor(travelButton, Color3.fromRGB(90, 200, 255), Color3.fromRGB(30, 110, 230))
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
