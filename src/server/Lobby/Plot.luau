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

function Plot.build(parent: Instance, index: number, center: Vector3): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("Index", index)
	model:SetAttribute("OwnerId", 0)

	local half = Plot.SIZE / 2
	local gate = Plot.GATE_WIDTH / 2
	local fenceColor = FENCE_COLORS[(index - 1) % #FENCE_COLORS + 1]

	-- 바닥
	Build.box(
		model,
		"Floor",
		center + Vector3.new(-half, 0, -half),
		center + Vector3.new(half, 0.4, half),
		if index % 2 == 0 then C.GrassLight else C.Grass
	)
	model.PrimaryPart = model:FindFirstChild("Floor") :: BasePart

	-- 울타리 (앞쪽은 입구를 비운다)
	local fence = Instance.new("Folder")
	fence.Name = "Fence"
	fence.Parent = model
	local y = center.Y + 0.4
	local function at(x: number, z: number): Vector3
		return Vector3.new(center.X + x, y, center.Z + z)
	end
	Build.fence(fence, at(-half, -half), at(half, -half), fenceColor)
	Build.fence(fence, at(-half, -half), at(-half, half), fenceColor)
	Build.fence(fence, at(half, -half), at(half, half), fenceColor)
	Build.fence(fence, at(-half, half), at(-gate, half), fenceColor)
	Build.fence(fence, at(gate, half), at(half, half), fenceColor)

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
	Build.text(board, Enum.NormalId.Back, "빈 자리").Name = "OwnerName"
	makeBillboard(board)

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

	model.Parent = parent
	return model
end

return Plot
