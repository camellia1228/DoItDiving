--!strict
-- 플레이어 구역(울타리 친 땅) 하나. 입구는 +Z(광장 쪽)를 향한다.

local Build = require(script.Parent.Build)

local C = Build.Colors

local Plot = {}

Plot.SIZE = 44
Plot.GATE_WIDTH = 14

local FENCE_COLORS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(40, 190, 255),
	Color3.fromRGB(255, 190, 0),
	Color3.fromRGB(255, 70, 170),
	Color3.fromRGB(150, 80, 255),
	Color3.fromRGB(255, 90, 50),
}

local function makeBillboard(adornee: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.fromScale(14, 5) -- 스터드 단위
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.MaxDistance = 300
	gui.LightInfluence = 0
	gui.Adornee = adornee
	gui.Parent = adornee

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.AnchorPoint = Vector2.new(0.5, 0)
	avatar.Position = UDim2.fromScale(0.5, 0)
	avatar.Size = UDim2.fromScale(0.36, 0.62)
	avatar.BackgroundColor3 = Color3.fromRGB(235, 240, 255)
	avatar.Image = ""
	avatar.Visible = false
	avatar.Parent = gui
	local avatarRatio = Instance.new("UIAspectRatioConstraint")
	avatarRatio.Parent = avatar
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = avatar
	local ring = Instance.new("UIStroke")
	ring.Thickness = 3
	ring.Color = Color3.fromRGB(30, 30, 40)
	ring.Parent = avatar

	local income = Instance.new("TextLabel")
	income.Name = "Income"
	income.AnchorPoint = Vector2.new(0.5, 1)
	income.Position = UDim2.fromScale(0.5, 1)
	income.Size = UDim2.fromScale(1, 0.36)
	income.BackgroundTransparency = 1
	income.Text = ""
	income.TextScaled = true
	income.TextColor3 = Color3.fromRGB(120, 255, 120)
	income.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
	income.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(30, 30, 40)
	stroke.Parent = income

	return gui
end

-- 확장되는 부분(바닥, 옆/뒤 울타리, 남은 확장 구역 표시, 업그레이드 판)을 extra 길이에 맞춰 다시 짓는다.
-- 앞쪽(입구, 이름판, 스폰 지점)은 그대로 둔다.
--   extra    : 기본 크기보다 뒤로 늘어난 길이
--   nextCost : 다음 단계 비용 (nil 이면 최대 단계)
function Plot.setExtra(model: Model, extra: number, nextLevel: number?, nextCost: number?)
	local center = model:GetAttribute("Center") :: Vector3
	local maxExtra = model:GetAttribute("MaxExtra") :: number
	local index = model:GetAttribute("Index") :: number
	local half = Plot.SIZE / 2
	local fenceColor = FENCE_COLORS[(index - 1) % #FENCE_COLORS + 1]

	local old = model:FindFirstChild("Expandable")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Expandable"

	local y = center.Y + 0.4
	local function at(x: number, z: number): Vector3
		return Vector3.new(center.X + x, y, center.Z + z)
	end
	local backZ = -half - extra -- center 기준 뒤쪽 끝

	-- 바닥
	Build.box(
		folder,
		"Floor",
		center + Vector3.new(-half, 0, backZ),
		center + Vector3.new(half, 0.4, half),
		if index % 2 == 0 then C.GrassLight else C.Grass
	)

	-- 뒤/옆 울타리
	local fence = Instance.new("Folder")
	fence.Name = "Fence"
	fence.Parent = folder
	Build.fence(fence, at(-half, backZ), at(half, backZ), fenceColor)
	Build.fence(fence, at(-half, backZ), at(-half, half), fenceColor)
	Build.fence(fence, at(half, backZ), at(half, half), fenceColor)

	-- 아직 안 산 확장 구역 표시
	local remaining = maxExtra - extra
	if remaining > 0.5 then
		local area = Build.box(
			folder,
			"ExpansionArea",
			center + Vector3.new(-half, 0, -half - maxExtra),
			center + Vector3.new(half, 0.08, backZ - 1),
			C.Sand
		)
		area.Transparency = 0.45
		area.CanCollide = false
		if remaining >= 8 then
			local label = Build.part({
				Name = "ExpansionLabel",
				Size = Vector3.new(30, 0.1, math.min(8, remaining - 2)),
				CFrame = CFrame.new(center + Vector3.new(0, 0.12, backZ - remaining / 2)),
				Transparency = 1,
				CanCollide = false,
				Parent = area,
			})
			Build.text(label, Enum.NormalId.Top, "Expansion Area")
		end
	end

	-- 업그레이드 판: 뒤 울타리 바로 안쪽, 입구를 바라봄
	local sign = model:FindFirstChild("UpgradeSign") :: BasePart
	sign.CFrame = CFrame.new(at(0, backZ + 2.5) + Vector3.new(0, 4.2, 0))
	local text = sign:FindFirstChild("Label", true) :: TextLabel
	local prompt = sign:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	if nextLevel and nextCost then
		text.Text = `Expand Plot\nLv.{nextLevel} · {nextCost} Cash`
		prompt.ObjectText = `Expand Plot Lv.{nextLevel}`
		prompt.ActionText = `{nextCost} Cash`
	else
		text.Text = "Expand Plot\nMax Level!"
		prompt.ObjectText = "Expand Plot"
		prompt.ActionText = "Max Level"
	end

	folder.Parent = model
end

function Plot.build(parent: Instance, index: number, center: Vector3, maxExtra: number): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("Index", index)
	model:SetAttribute("OwnerId", 0)
	model:SetAttribute("Center", center)
	model:SetAttribute("MaxExtra", maxExtra)
	model:SetAttribute("Level", 1)

	local half = Plot.SIZE / 2
	local gate = Plot.GATE_WIDTH / 2
	local fenceColor = FENCE_COLORS[(index - 1) % #FENCE_COLORS + 1]

	-- 앞쪽 울타리 (입구를 비운다). 옆/뒤는 Plot.setExtra 가 만든다.
	local fence = Instance.new("Folder")
	fence.Name = "FrontFence"
	fence.Parent = model
	local y = center.Y + 0.4
	local function at(x: number, z: number): Vector3
		return Vector3.new(center.X + x, y, center.Z + z)
	end
	Build.fence(fence, at(-half, half), at(-gate, half), fenceColor)
	Build.fence(fence, at(gate, half), at(half, half), fenceColor)

	-- 업그레이드 판 (위치/글씨는 setExtra 에서)
	local sign = Build.part({
		Name = "UpgradeSign",
		Size = Vector3.new(12, 4.4, 0.6),
		Color = C.WoodLight,
		Parent = model,
	})
	local label = Build.text(sign, Enum.NormalId.Back, "")
	label.Name = "Label"
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "UpgradePrompt"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false -- 주인 화면에서만 켠다 (클라이언트 PlotPrompts)
	prompt.Parent = sign

	-- 입구 문틀 + 주인 이름판
	for _, x in { -gate, gate } do
		Build.part({
			Name = "GatePost",
			Size = Vector3.new(1.4, 9, 1.4),
			CFrame = CFrame.new(at(x, half) + Vector3.new(0, 4.5, 0)),
			Color = C.Wood,
			Parent = model,
		})
	end
	local board = Build.part({
		Name = "Board",
		Size = Vector3.new(Plot.GATE_WIDTH + 2, 2.6, 0.6),
		CFrame = CFrame.new(at(0, half) + Vector3.new(0, 8.2, 0)),
		Color = C.WoodLight,
		Parent = model,
	})
	Build.text(board, Enum.NormalId.Back, "Empty").Name = "OwnerName"
	makeBillboard(board)
	model.PrimaryPart = board

	-- 주인이 리스폰되는 위치 (구역 안, 광장을 바라봄)
	Build.part({
		Name = "SpawnPoint",
		Size = Vector3.new(4, 1, 4),
		CFrame = CFrame.lookAt(at(0, half - 8) + Vector3.new(0, 0.5, 0), at(0, half + 10) + Vector3.new(0, 0.5, 0)),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})

	Plot.setExtra(model, 0)
	model.Parent = parent
	return model
end

return Plot
