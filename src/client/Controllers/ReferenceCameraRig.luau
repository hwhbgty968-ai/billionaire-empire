--!strict
--[[
	ReferenceCameraRig.luau
	Dev-only Reference Camera Rig for visual QA (Prompts 1-10).
	Strictly server-gated via Remotes.Functions.GetDevCameraAccess (Studio or Creator only).
	Normal players never see or activate this tool.
	Toggle bar with F8; jump between HERO / PLAZA / OVERLOOK / NIGHT / MOBILE shots.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ReferenceCameraShots = require(ReplicatedStorage.Shared.Config.ReferenceCameraShots)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local ReferenceCameraRig = {}

function ReferenceCameraRig.Init()
	task.spawn(function()
		local ok, allowed = pcall(function()
			return Remotes.GetFunction(Remotes.Functions.GetDevCameraAccess):InvokeServer()
		end)
		if not ok or allowed ~= true then
			return -- Not Studio / Owner: never mount dev camera UI
		end

		local player = Players.LocalPlayer
		local playerGui = player:WaitForChild("PlayerGui", 15)
		if not playerGui then
			return
		end

		local gui = Instance.new("ScreenGui")
		gui.Name = "AveronDevCameraRig"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 50
		gui.Parent = playerGui

		-- Compact dev-only toggle pill (bottom-left, unobtrusive)
		local toggleBtn = Instance.new("TextButton")
		toggleBtn.Name = "DevCamToggle"
		toggleBtn.Size = UDim2.fromOffset(104, 24)
		toggleBtn.Position = UDim2.new(0, 12, 1, -78)
		toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 24, 40)
		toggleBtn.BackgroundTransparency = 0.25
		toggleBtn.Text = "DEV CAM (F8)"
		toggleBtn.TextColor3 = Color3.fromRGB(245, 185, 66)
		toggleBtn.Font = Enum.Font.GothamBold
		toggleBtn.TextSize = 10
		toggleBtn.BorderSizePixel = 0
		toggleBtn.Parent = gui
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 6)
		tc.Parent = toggleBtn

		-- Shot selector toolbar (hidden until opened)
		local bar = Instance.new("Frame")
		bar.Name = "DevCamBar"
		bar.Size = UDim2.fromOffset(520, 36)
		bar.Position = UDim2.new(0, 12, 1, -118)
		bar.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
		bar.BackgroundTransparency = 0.14
		bar.BorderSizePixel = 0
		bar.Visible = false
		bar.Parent = gui
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 8)
		bc.Parent = bar

		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Padding = UDim.new(0, 6)
		layout.Parent = bar

		-- 9:16 Mobile Aspect Framing Guide (only visible on MOBILE shot)
		local mobileGuide = Instance.new("Frame")
		mobileGuide.Name = "MobileAspectGuide"
		mobileGuide.AnchorPoint = Vector2.new(0.5, 0.5)
		mobileGuide.Position = UDim2.fromScale(0.5, 0.5)
		mobileGuide.Size = UDim2.new(0, 390, 0.92, 0)
		mobileGuide.BackgroundTransparency = 1
		mobileGuide.Visible = false
		mobileGuide.Parent = gui
		local mStroke = Instance.new("UIStroke")
		mStroke.Color = Color3.fromRGB(245, 185, 66)
		mStroke.Thickness = 2
		mStroke.Parent = mobileGuide

		local savedCamType: Enum.CameraType? = nil
		local savedFov: number? = nil
		local activeShotId: string? = nil

		local function exitRig()
			local cam = Workspace.CurrentCamera
			if cam and savedCamType then
				cam.CameraType = savedCamType
				if savedFov then
					cam.FieldOfView = savedFov
				end
			end
			savedCamType = nil
			savedFov = nil
			activeShotId = nil
			mobileGuide.Visible = false
		end

		local function applyShot(shotId: string)
			local shot = ReferenceCameraShots.Get(shotId)
			local cam = Workspace.CurrentCamera
			if not shot or not cam then
				return
			end
			if not savedCamType then
				savedCamType = cam.CameraType
				savedFov = cam.FieldOfView
			end
			activeShotId = shotId
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = shot.FieldOfView
			local pos = Vector3.new(shot.Position[1], shot.Position[2], shot.Position[3])
			local look = Vector3.new(shot.LookAt[1], shot.LookAt[2], shot.LookAt[3])
			cam.CFrame = CFrame.lookAt(pos, look)
			mobileGuide.Visible = (shot.MobileAspectGuide == true)

			if shot.ClockTimeOverride ~= nil then
				pcall(function()
					Remotes.GetFunction(Remotes.Functions.SetDevCameraTime):InvokeServer(shot.ClockTimeOverride)
				end)
			end
		end

		for _, shotId in ipairs(ReferenceCameraShots.Order) do
			local shot = ReferenceCameraShots.Get(shotId)
			if shot then
				local btn = Instance.new("TextButton")
				btn.Name = "Shot_" .. shotId
				btn.Size = UDim2.fromOffset(78, 26)
				btn.BackgroundColor3 = Color3.fromRGB(26, 40, 68)
				btn.Text = shot.Label
				btn.TextColor3 = Color3.fromRGB(248, 250, 252)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 10
				btn.BorderSizePixel = 0
				btn.Parent = bar
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 6)
				c.Parent = btn
				btn.MouseButton1Click:Connect(function()
					applyShot(shotId)
				end)
			end
		end

		local exitBtn = Instance.new("TextButton")
		exitBtn.Name = "ExitRigBtn"
		exitBtn.Size = UDim2.fromOffset(66, 26)
		exitBtn.BackgroundColor3 = Color3.fromRGB(185, 58, 58)
		exitBtn.Text = "Exit Rig"
		exitBtn.TextColor3 = Color3.fromRGB(248, 250, 252)
		exitBtn.Font = Enum.Font.GothamBold
		exitBtn.TextSize = 10
		exitBtn.BorderSizePixel = 0
		exitBtn.Parent = bar
		local ec = Instance.new("UICorner")
		ec.CornerRadius = UDim.new(0, 6)
		ec.Parent = exitBtn
		exitBtn.MouseButton1Click:Connect(exitRig)

		toggleBtn.MouseButton1Click:Connect(function()
			bar.Visible = not bar.Visible
			if not bar.Visible and activeShotId then
				exitRig()
			end
		end)

		UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then
				return
			end
			if input.KeyCode == Enum.KeyCode.F8 then
				bar.Visible = not bar.Visible
				if not bar.Visible and activeShotId then
					exitRig()
				end
			end
		end)
	end)
end

return ReferenceCameraRig
