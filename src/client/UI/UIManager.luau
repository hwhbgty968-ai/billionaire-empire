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
		local tweenInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for id, btn in pairs(navButtons) do
			local isActive = (id == activePanelId)
			local targetBg = if isActive then Theme.Colors.Gold else Theme.Colors.NavyElevated
			local targetTxt = if isActive then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite
			TweenService:Create(btn, tweenInfo, {
				BackgroundColor3 = targetBg,
				TextColor3 = targetTxt,
			}):Play()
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

	-- Bottom Navigation Dock (auto-scrolls smoothly on smaller mobile screens)
	local dock = Theme.CreateCard(screenGui, "NavDock", UDim2.new(0.94, 0, 0, 56), Theme.Colors.DeepNavy)
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Position = UDim2.new(0.5, 0, 1, -14)
	dock.BackgroundTransparency = 0.06
	Theme.AddStroke(dock, Theme.Colors.NavyElevated, 1.5, 0.15)

	local dockConstraint = Instance.new("UISizeConstraint")
	dockConstraint.MaxSize = Vector2.new(960, 56)
	dockConstraint.MinSize = Vector2.new(300, 52)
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
			Size = UDim2.fromOffset(80, 38),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 11,
			OnClick = function()
				openPanel(item.Id)
			end,
		})
		btn.LayoutOrder = idx
		navButtons[item.Id] = btn
	end

	-- AVERON Smartphone Shell (toggled via Tab or top-right Phone button)
	local smartphone = SmartphoneUI.Mount(screenGui, openPanel)

	local phoneBtn = Theme.CreateButton({
		Parent = screenGui,
		Name = "PhoneToggleBtn",
		Text = "Phone (Tab)",
		Size = UDim2.fromOffset(96, 32),
		Position = UDim2.new(1, -212, 0, 14),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 11,
		OnClick = function()
			smartphone.Toggle()
		end,
	})

	-- Photo Mode toggle button (top-right, hides HUD/Dock/Modal/Phone for clean screenshots)
	local photoMode = false
	local photoBtn: TextButton
	local function togglePhotoMode()
		photoMode = not photoMode
		if photoMode then
			closePanel()
			if smartphone.IsOpen() then
				smartphone.Toggle()
			end
		end
		for _, child in ipairs(screenGui:GetChildren()) do
			if
				child:IsA("GuiObject")
				and child ~= photoBtn
				and child.Name ~= "MainModal"
				and child.Name ~= "AveronSmartphone"
			then
				child.Visible = not photoMode
			end
		end
		photoBtn.Text = if photoMode then "Exit Photo (P)" else "Photo (P)"
		photoBtn.BackgroundTransparency = if photoMode then 0.4 else 0
		phoneBtn.Visible = not photoMode
	end

	photoBtn = Theme.CreateButton({
		Parent = screenGui,
		Name = "PhotoModeBtn",
		Text = "Photo (P)",
		Size = UDim2.fromOffset(92, 32),
		Position = UDim2.new(1, -108, 0, 14),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 11,
		OnClick = togglePhotoMode,
	})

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
