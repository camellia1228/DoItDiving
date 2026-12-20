--!strict
-- UI 생성 헬퍼: 인스턴스 생성, 둥근 모서리/테두리/그라데이션, 버튼 눌림 효과

local TweenService = game:GetService("TweenService")

local Ui = {}

Ui.Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)

Ui.Colors = {
	Outline = Color3.fromRGB(28, 28, 40),
	PanelTop = Color3.fromRGB(70, 160, 255),
	PanelBottom = Color3.fromRGB(40, 110, 220),
	PanelBody = Color3.fromRGB(235, 243, 255),
	Card = Color3.fromRGB(255, 255, 255),
	Green = Color3.fromRGB(70, 210, 90),
	GreenDark = Color3.fromRGB(40, 160, 60),
	Red = Color3.fromRGB(255, 70, 70),
	Gray = Color3.fromRGB(170, 175, 190),
	Text = Color3.fromRGB(255, 255, 255),
	TextDark = Color3.fromRGB(45, 50, 70),
}

function Ui.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = nil
	if props then
		for key, value in props do
			if key == "Parent" then
				parent = value
			else
				(inst :: any)[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Ui.corner(radius: number?): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Ui.stroke(color: Color3?, thickness: number?, mode: Enum.ApplyStrokeMode?): UIStroke
	return Ui.new("UIStroke", {
		Color = color or Ui.Colors.Outline,
		Thickness = thickness or 3,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
end

function Ui.gradient(top: Color3, bottom: Color3): UIGradient
	return Ui.new("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 })
end

function Ui.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return Ui.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

-- 테두리가 있는 텍스트 (양산형 특유의 굵은 외곽선 글씨)
function Ui.label(props: { [string]: any }, maxTextSize: number?): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		FontFace = Ui.Font,
		TextColor3 = Ui.Colors.Text,
		TextScaled = true,
	}
	for key, value in props do
		base[key] = value
	end
	local outline = if base.TextColor3 == Ui.Colors.Text then 2 else 0
	local children: { Instance } = {
		Ui.new("UITextSizeConstraint", { MaxTextSize = maxTextSize or 28 }),
	}
	if outline > 0 then
		table.insert(children, Ui.stroke(Ui.Colors.Outline, outline, Enum.ApplyStrokeMode.Contextual))
	end
	return Ui.new("TextLabel", base, children)
end

local POP_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- 마우스를 올리면 커지고 누르면 작아지는 효과
function Ui.addPress(button: GuiButton)
	local scale = Ui.new("UIScale", { Parent = button })
	local hovering = false
	local function to(value: number)
		TweenService:Create(scale, POP_INFO, { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function()
		hovering = true
		to(1.08)
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.9)
	end)
	button.MouseButton1Up:Connect(function()
		to(if hovering then 1.08 else 1)
	end)
end

-- 색이 칠해진 둥근 버튼 (받기/구매 등)
function Ui.button(props: { [string]: any }, top: Color3, bottom: Color3, text: string): TextButton
	local base: { [string]: any } = {
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
	}
	for key, value in props do
		base[key] = value
	end
	local button = Ui.new("TextButton", base, {
		Ui.corner(10),
		Ui.stroke(Ui.Colors.Outline, 2.5),
		Ui.gradient(top, bottom),
		Ui.label({
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			Text = text,
		}, 22),
		Ui.padding(4),
	})
	Ui.addPress(button)
	return button
end

function Ui.setButtonColor(button: TextButton, top: Color3, bottom: Color3)
	local gradient = button:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(top, bottom)
	end
end

function Ui.formatNumber(n: number): string
	local suffixes = { "", "K", "M", "B", "T" }
	local index = 1
	while math.abs(n) >= 1000 and index < #suffixes do
		n /= 1000
		index += 1
	end
	if index == 1 then
		return tostring(math.floor(n))
	end
	local text = string.format("%.1f%s", n, suffixes[index]):gsub("%.0(%a)$", "%1")
	return text
end

return Ui
