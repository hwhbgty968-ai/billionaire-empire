--!strict
--[[
	UIManager.luau
	Manages the ScreenGui, HUD, bottom responsive navigation dock, and modal panels.
	Every navigation button opens a fully implemented panel (no fake/dead buttons).
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local AudioController = require(script.Parent.Parent.Controllers.AudioController)
local HudView = require(script.Parent.HudView)
local SmartphoneUI = require(script.Parent.SmartphoneUI)
local HomePanel = require(script.Parent.Panels.HomePanel)
local BuildPanel = require(script.Parent.Panels.BuildPanel)
local BusinessPanel = require(script.Parent.Panels.BusinessPanel)
local EmployeesPanel = require(script.Parent.Panels.EmployeesPanel)
local UpgradePanel = require(script.Parent.Panels.UpgradePanel)
local CityPanel = require(script.Parent.Panels.CityPanel)
local VehiclesPanel = require(script.Parent.Panels.VehiclesPanel)
local CollectionsPanel = require(script.Parent.Panels.CollectionsPanel)
local QuestsPanel = require(script.Parent.Panels.QuestsPanel)
local ShopPanel = require(script.Parent.Panels.ShopPanel)
local ProfilePanel = require(script.Parent.Panels.ProfilePanel)

local UIManager = {}

local NAV_ITEMS = {
	{ Id = "Home", Label = "Home" },
	{ Id = "Build", Label = "Build" },
	{ Id = "Businesses", Label = "Businesses" },
	{ Id = "Employees", Label = "Employees" },
	{ Id = "Upgrades", Label = "Upgrades" },
	{ Id = "City", Label = "City" },
	{ Id = "Vehicles", Label = "Vehicles" },
	{ Id = "Collections", Label = "Collections" },
	{ Id = "Quests", Label = "Quests" },
	{ Id = "Shop", Label = "Shop" },
	{ Id = "Profile", Label = "Profile" },
}

function UIManager.Init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BillionaireEmpireUI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Mount persistent HUD & Build Toolbar
	HudView.Mount(screenGui)

	-- Center Modal Window
	local modal = Theme.CreateCard(screenGui, "MainModal", UDim2.new(0, 680, 0, 440), Theme.Colors.DeepNavy)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.new(0.5, 0, 0.5, -10)
	modal.BackgroundTransparency = 0.04
	modal.Visible = false
	Theme.AddStroke(modal, Theme.Colors.ElectricBlue, 1.5, 0.3)
	Theme.AddPadding(modal, 18, 18, 18, 18)

	local modalConstraint = Instance.new("UISizeConstraint")
	modalConstraint.MaxSize = Vector2.new(720, 460)
	modalConstraint.MinSize = Vector2.new(320, 320)
	modalConstraint.Parent = modal

	local contentHost = Instance.new("Frame")
	contentHost.Name = "ContentHost"
	contentHost.Size = UDim2.new(1, 0, 1, -8)
	contentHost.Position = UDim2.fromOffset(0, 8)
	contentHost.BackgroundTransparency = 1
	contentHost.Parent = modal

	local activePanelId: string? = nil
	local panels: { [string]: Frame } = {}
	local navButtons: { [string]: TextButton } = {}

	local function updateNavHighlight()
		for id, btn in pairs(navButtons) do
			if id == activePanelId then
				btn.BackgroundColor3 = Theme.Colors.Gold
				btn.TextColor3 = Theme.Colors.DeepNavy
			else
				btn.BackgroundColor3 = Theme.Colors.NavyElevated
				btn.TextColor3 = Theme.Colors.CrispWhite
			end
		end
	end

	local function closePanel()
		activePanelId = nil
		modal.Visible = false
		for _, p in pairs(panels) do
			p.Visible = false
		end
		updateNavHighlight()
	end

	local function openPanel(panelId: string)
		AudioController.Play("click")
		if activePanelId == panelId then
			closePanel()
			return
		end
		activePanelId = panelId
		modal.Visible = true
		modal.Position = UDim2.new(0.5, 0, 0.5, 16)
		TweenService:Create(
			modal,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0.5, -10) }
		):Play()
		for id, p in pairs(panels) do
			p.Visible = (id == panelId)
		end
		updateNavHighlight()
	end

	-- Close (X) button in modal top-right
	Theme.CreateButton({
		Parent = modal,
		Name = "CloseModalBtn",
		Text = "X",
		Size = UDim2.fromOffset(30, 30),
		Position = UDim2.new(1, -28, 0, -4),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 14,
		OnClick = closePanel,
	})

	-- Mount functional panels
	panels.Home = HomePanel.Create(contentHost, openPanel)
	panels.Build = BuildPanel.Create(contentHost, closePanel)
	panels.Businesses = BusinessPanel.Create(contentHost)
	panels.Employees = EmployeesPanel.Create(contentHost)
	panels.Upgrades = UpgradePanel.Create(contentHost)
	panels.City = CityPanel.Create(contentHost, closePanel)
	panels.Vehicles = VehiclesPanel.Create(contentHost, closePanel)
	panels.Collections = CollectionsPanel.Create(contentHost)
	panels.Quests = QuestsPanel.Create(contentHost)
	panels.Shop = ShopPanel.Create(contentHost)
	panels.Profile = ProfilePanel.Create(contentHost, closePanel)

	for _, p in pairs(panels) do
		p.Visible = false
	end

	-- Slim Bottom Navigation Bar (matches target image; scrolls cleanly on mobile safe areas)
	local dock = Theme.CreateCard(screenGui, "NavDock", UDim2.new(0.95, 0, 0, 42), Theme.Colors.DeepNavy)
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Position = UDim2.new(0.5, 0, 1, -8)
	dock.BackgroundTransparency = 0.16
	Theme.AddCorner(dock, 12)
	Theme.AddStroke(dock, Theme.Colors.NavyElevated, 1.2, 0.32)

	local dockConstraint = Instance.new("UISizeConstraint")
	dockConstraint.MaxSize = Vector2.new(960, 42)
	dockConstraint.MinSize = Vector2.new(300, 40)
	dockConstraint.Parent = dock

	local dockScroll = Instance.new("ScrollingFrame")
	dockScroll.Size = UDim2.fromScale(1, 1)
	dockScroll.BackgroundTransparency = 1
	dockScroll.BorderSizePixel = 0
	dockScroll.ScrollBarThickness = 0
	dockScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	dockScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	dockScroll.Parent = dock
	Theme.AddPadding(dockScroll, 0, 8, 0, 8)

	local dockLayout = Instance.new("UIListLayout")
	dockLayout.FillDirection = Enum.FillDirection.Horizontal
	dockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dockLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	dockLayout.SortOrder = Enum.SortOrder.LayoutOrder
	dockLayout.Padding = UDim.new(0, 6)
	dockLayout.Parent = dockScroll

	for idx, item in ipairs(NAV_ITEMS) do
		local btn = Theme.CreateButton({
			Parent = dockScroll,
			Name = "Nav_" .. item.Id,
			Text = item.Label,
			Size = UDim2.fromOffset(78, 30),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 11,
			OnClick = function()
				openPanel(item.Id)
			end,
		})
		btn.BackgroundTransparency = 0.22
		btn.LayoutOrder = idx
		navButtons[item.Id] = btn
	end

	-- AVERON Smartphone Shell (toggled via Tab or top-right Phone button)
	local smartphone = SmartphoneUI.Mount(screenGui, openPanel)

	local phoneBtn = Theme.CreateButton({
		Parent = screenGui,
		Name = "PhoneToggleBtn",
		Text = "Phone (Tab)",
		Size = UDim2.fromOffset(96, 34),
		Position = UDim2.new(1, -204, 0, 14),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 11,
		OnClick = function()
			smartphone.Toggle()
		end,
	})
	Theme.AddCorner(phoneBtn, 10)

	-- Photo Mode toggle button + minimal Pro Photo Control Strip (FOV & Depth-of-Field toggles)
	local Lighting = game:GetService("Lighting")
	local Workspace = game:GetService("Workspace")
	local photoMode = false
	local photoBtn: TextButton

	local photoBar = Theme.CreateCard(screenGui, "PhotoModeBar", UDim2.fromOffset(540, 38), Theme.Colors.DeepNavy)
	photoBar.AnchorPoint = Vector2.new(0.5, 1)
	photoBar.Position = UDim2.new(0.5, 0, 1, -14)
	photoBar.BackgroundTransparency = 0.28
	photoBar.Visible = false
	Theme.AddCorner(photoBar, 12)
	Theme.AddStroke(photoBar, Theme.Colors.ElectricBlue, 1, 0.55)

	local pbLayout = Instance.new("UIListLayout")
	pbLayout.FillDirection = Enum.FillDirection.Horizontal
	pbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pbLayout.Padding = UDim.new(0, 5)
	pbLayout.Parent = photoBar

	for _, fov in ipairs({ 42, 58, 70 }) do
		Theme.CreateButton({
			Parent = photoBar,
			Name = "FovBtn_" .. tostring(fov),
			Text = tostring(fov) .. "°",
			Size = UDim2.fromOffset(42, 26),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 10,
			OnClick = function()
				local cam = Workspace.CurrentCamera
				if cam then
					cam.FieldOfView = fov
				end
			end,
		})
	end

	local dofBtn: TextButton
	dofBtn = Theme.CreateButton({
		Parent = photoBar,
		Name = "PhotoDofBtn",
		Text = "DOF: ON",
		Size = UDim2.fromOffset(62, 26),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.ElectricBlue,
		TextSize = 10,
		OnClick = function()
			local dof = Lighting:FindFirstChild("AveronDepthOfField")
			if dof and dof:IsA("DepthOfFieldEffect") then
				dof.Enabled = not dof.Enabled
				dofBtn.Text = if dof.Enabled then "DOF: ON" else "DOF: OFF"
			end
		end,
	})

	for _, tod in ipairs({
		{ label = "Golden", ct = 17.78 },
		{ label = "Day", ct = 12.0 },
		{ label = "Dusk", ct = 18.45 },
		{ label = "Night", ct = 21.25 },
	}) do
		Theme.CreateButton({
			Parent = photoBar,
			Name = "TodBtn_" .. tod.label,
			Text = tod.label,
			Size = UDim2.fromOffset(52, 26),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.Gold,
			TextSize = 10,
			OnClick = function()
				Lighting.ClockTime = tod.ct
			end,
		})
	end

	local function togglePhotoMode()
		photoMode = not photoMode
		if photoMode then
			closePanel()
			if smartphone.IsOpen() then
				smartphone.Toggle()
			end
		else
			local cam = Workspace.CurrentCamera
			if cam then
				cam.FieldOfView = 70
			end
		end
		for _, child in ipairs(screenGui:GetChildren()) do
			if
				child:IsA("GuiObject")
				and child ~= photoBtn
				and child ~= photoBar
				and child.Name ~= "MainModal"
				and child.Name ~= "AveronSmartphone"
			then
				child.Visible = not photoMode
			end
		end
		photoBar.Visible = photoMode
		photoBtn.Text = if photoMode then "Exit Photo (P)" else "Photo (P)"
		photoBtn.BackgroundTransparency = if photoMode then 0.35 else 0.18
		phoneBtn.Visible = not photoMode
	end

	photoBtn = Theme.CreateButton({
		Parent = screenGui,
		Name = "PhotoModeBtn",
		Text = "Photo (P)",
		Size = UDim2.fromOffset(92, 34),
		Position = UDim2.new(1, -102, 0, 14),
		Color = Theme.Colors.DeepNavy,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 11,
		OnClick = togglePhotoMode,
	})
	photoBtn.BackgroundTransparency = 0.18
	Theme.AddCorner(photoBtn, 10)
	Theme.AddStroke(photoBtn, Theme.Colors.MutedSlate, 1, 0.55)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.P then
			togglePhotoMode()
		elseif input.KeyCode == Enum.KeyCode.Tab then
			smartphone.Toggle()
		end
	end)
end

return UIManager
