--!strict
-- 파트 생성 헬퍼

local Build = {}

Build.Colors = {
	Grass = Color3.fromRGB(60, 215, 40),
	GrassDark = Color3.fromRGB(35, 185, 30),
	GrassLight = Color3.fromRGB(135, 245, 55),
	Dirt = Color3.fromRGB(165, 95, 40),
	Sand = Color3.fromRGB(255, 220, 110),
	Wood = Color3.fromRGB(190, 115, 50),
	WoodLight = Color3.fromRGB(250, 200, 130),
	Stone = Color3.fromRGB(175, 185, 205),
	Water = Color3.fromRGB(30, 180, 255),
	Leaves = Color3.fromRGB(30, 190, 60),
	Glow = Color3.fromRGB(60, 240, 255),
}

function Build.part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

-- 두 꼭짓점(최소, 최대)으로 상자 만들기
function Build.box(parent: Instance, name: string, min: Vector3, max: Vector3, color: Color3, material: Enum.Material?): Part
	return Build.part({
		Name = name,
		Size = max - min,
		CFrame = CFrame.new((min + max) / 2),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

-- 흙 블록 + 위쪽 잔디 한 겹
function Build.grassBlock(parent: Instance, name: string, min: Vector3, max: Vector3, grassColor: Color3?)
	Build.box(parent, name, min, Vector3.new(max.X, max.Y - 1, max.Z), Build.Colors.Dirt)
	Build.box(parent, name .. "Top", Vector3.new(min.X, max.Y - 1, min.Z), max, grassColor or Build.Colors.Grass)
end

-- 두 점 사이를 잇는 막대
function Build.beam(parent: Instance, name: string, a: Vector3, b: Vector3, thickness: number, color: Color3): Part
	local length = (b - a).Magnitude
	return Build.part({
		Name = name,
		Size = Vector3.new(thickness, thickness, length),
		CFrame = CFrame.lookAt((a + b) / 2, b),
		Color = color,
		Parent = parent,
	})
end

-- 울타리: 기둥 + 가로대 2줄
function Build.fence(parent: Instance, from: Vector3, to: Vector3, color: Color3)
	local length = (to - from).Magnitude
	local count = math.max(1, math.round(length / 6))
	for i = 0, count do
		local pos = from:Lerp(to, i / count)
		Build.part({
			Name = "Post",
			Size = Vector3.new(1, 4.5, 1),
			CFrame = CFrame.new(pos + Vector3.new(0, 2.25, 0)),
			Color = color,
			Parent = parent,
		})
	end
	for _, height in { 1.6, 3.4 } do
		local offset = Vector3.new(0, height, 0)
		Build.beam(parent, "Rail", from + offset, to + offset, 0.6, color)
	end
end

-- 네모난 나무
function Build.tree(parent: Instance, base: Vector3, scale: number?)
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = "Tree"
	Build.part({
		Name = "Trunk",
		Size = Vector3.new(2, 8, 2) * s,
		CFrame = CFrame.new(base + Vector3.new(0, 4 * s, 0)),
		Color = Build.Colors.Wood,
		Parent = model,
	})
	Build.part({
		Name = "Leaves",
		Size = Vector3.new(9, 6, 9) * s,
		CFrame = CFrame.new(base + Vector3.new(0, 10 * s, 0)),
		Color = Build.Colors.Leaves,
		Parent = model,
	})
	Build.part({
		Name = "LeavesTop",
		Size = Vector3.new(6, 4, 6) * s,
		CFrame = CFrame.new(base + Vector3.new(0, 14 * s, 0)),
		Color = Build.Colors.Grass,
		Parent = model,
	})
	model.Parent = parent
	return model
end

-- 판자에 글씨 붙이기
function Build.text(target: BasePart, face: Enum.NormalId, text: string, color: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(30, 30, 40)
	stroke.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = label
	return label
end

return Build
