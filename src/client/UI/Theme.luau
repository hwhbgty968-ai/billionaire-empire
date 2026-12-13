--!strict
--[[
	Theme.luau
	BILLIONAIRE EMPIRE visual design system and UI factory helpers.
	Palette: Deep Navy, Crisp White, Gold, Electric Blue, Subtle Purple, Emerald Green.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local Theme = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

Theme.Colors = {
	DeepNavy = rgb(GameConfig.Palette.DeepNavy),
	NavySurface = rgb(GameConfig.Palette.NavySurface),
	NavyElevated = rgb(GameConfig.Palette.NavyElevated),
	CrispWhite = rgb(GameConfig.Palette.CrispWhite),
	MutedSlate = rgb(GameConfig.Palette.MutedSlate),
	Gold = rgb(GameConfig.Palette.Gold),
	ElectricBlue = rgb(GameConfig.Palette.ElectricBlue),
	SubtlePurple = rgb(GameConfig.Palette.SubtlePurple),
	EmeraldGreen = rgb(GameConfig.Palette.EmeraldGreen),
	DangerRed = rgb(GameConfig.Palette.DangerRed),
}

Theme.Fonts = {
	Heading = Enum.Font.GothamBold,
	Subheading = Enum.Font.GothamSemibold,
	Body = Enum.Font.Gotham,
	Mono = Enum.Font.RobotoMono,
}

function Theme.AddCorner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function Theme.AddStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Colors.NavyElevated
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0.25
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Theme.AddPadding(parent: Instance, top: number, right: number?, bottom: number?, left: number?): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingRight = UDim.new(0, right or top)
	p.PaddingBottom = UDim.new(0, bottom or top)
	p.PaddingLeft = UDim.new(0, left or (right or top))
	p.Parent = parent
	return p
end

function Theme.CreateCard(parent: Instance, name: string, size: UDim2, color: Color3?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.BackgroundColor3 = color or Theme.Colors.NavySurface
	frame.BorderSizePixel = 0
	frame.Parent = parent
	Theme.AddCorner(frame, 12)
	Theme.AddStroke(frame, Theme.Colors.NavyElevated, 1.2, 0.2)
	return frame
end

function Theme.CreateButton(props: {
	Parent: Instance,
	Name: string,
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	Color: Color3?,
	TextColor: Color3?,
	TextSize: number?,
	OnClick: (() -> ())?,
}): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = props.Name
	btn.Text = props.Text
	btn.Size = props.Size
	if props.Position then
		btn.Position = props.Position
	end
	local baseColor = props.Color or Theme.Colors.ElectricBlue
	btn.BackgroundColor3 = baseColor
	btn.TextColor3 = props.TextColor or Theme.Colors.DeepNavy
	btn.Font = Theme.Fonts.Heading
	btn.TextSize = props.TextSize or 14
	btn.AutoButtonColor = false
	btn.BorderSizePixel = 0
	btn.Parent = props.Parent
	Theme.AddCorner(btn, 8)

	local hoverColor = baseColor:Lerp(Color3.new(1, 1, 1), 0.14)
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = hoverColor }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = baseColor }):Play()
	end)

	if props.OnClick then
		btn.MouseButton1Click:Connect(props.OnClick)
	end

	return btn
end

function Theme.CreateLabel(props: {
	Parent: Instance,
	Name: string?,
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	Color: Color3?,
	Font: Enum.Font?,
	TextSize: number?,
	XAlign: Enum.TextXAlignment?,
	Wrapped: boolean?,
}): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name = props.Name or "Label"
	lbl.Text = props.Text
	lbl.Size = props.Size
	if props.Position then
		lbl.Position = props.Position
	end
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = props.Color or Theme.Colors.CrispWhite
	lbl.Font = props.Font or Theme.Fonts.Body
	lbl.TextSize = props.TextSize or 14
	lbl.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
	lbl.TextWrapped = props.Wrapped or false
	lbl.Parent = props.Parent
	return lbl
end

return Theme
