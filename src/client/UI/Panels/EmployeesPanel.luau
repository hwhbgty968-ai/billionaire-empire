--!strict
--[[
	EmployeesPanel.luau
	Manage your empire's workforce: view active staff roster, train skills (Lv 1-5),
	fire staff, and hire across all 8 roles (Cashier, Assistant, Chef, Cleaner,
	Manager, Engineer, Security, Delivery Worker).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmployeeCatalog = require(ReplicatedStorage.Shared.Config.EmployeeCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local EmployeesPanel = {}

function EmployeesPanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "EmployeesPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Employees & Workforce",
		Size = UDim2.new(0.6, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local summaryLbl = Theme.CreateLabel({
		Parent = frame,
		Text = "Staff: 0/12  •  Productivity: +0%  •  Payroll: $0/s",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 26),
		Color = Theme.Colors.ElectricBlue,
		Font = Theme.Fonts.Subheading,
		TextSize = 12,
	})

	-- Tab switcher: Hire Staff vs My Roster
	local activeTab = "Hire"
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 32)
	tabBar.Position = UDim2.fromOffset(0, 50)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = frame

	local tLayout = Instance.new("UIListLayout")
	tLayout.FillDirection = Enum.FillDirection.Horizontal
	tLayout.Padding = UDim.new(0, 8)
	tLayout.Parent = tabBar

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -94)
	scroll.Position = UDim2.fromOffset(0, 90)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = frame

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	local busy = false
	local hireTabBtn: TextButton
	local rosterTabBtn: TextButton

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local employees = if snapshot then snapshot.Employees else {}
		local cash = if snapshot then snapshot.Cash else 0
		local prodPct = if snapshot then snapshot.EmployeeProductivityPct else 0
		local payroll = if snapshot then snapshot.PayrollPerSec else 0

		summaryLbl.Text = string.format(
			"Staff: %d/%d  •  Utilization: %.0f%%  •  Payroll: %s (paid every 30s)",
			#employees,
			EmployeeCatalog.MaxEmployeesBase,
			prodPct,
			Formatters.CurrencyPerSec(-payroll)
		)

		hireTabBtn.BackgroundColor3 = if activeTab == "Hire" then Theme.Colors.ElectricBlue else Theme.Colors.NavyElevated
		hireTabBtn.TextColor3 = if activeTab == "Hire" then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite
		rosterTabBtn.BackgroundColor3 = if activeTab == "Roster" then Theme.Colors.ElectricBlue else Theme.Colors.NavyElevated
		rosterTabBtn.TextColor3 = if activeTab == "Roster" then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite
		rosterTabBtn.Text = string.format("My Roster (%d)", #employees)

		if activeTab == "Hire" then
			for _, roleId in ipairs(EmployeeCatalog.Order) do
				local def = EmployeeCatalog.Get(roleId)
				if not def then
					continue
				end

				local card = Theme.CreateCard(scroll, roleId, UDim2.new(1, -8, 0, 88), Theme.Colors.NavyElevated)
				Theme.AddPadding(card, 10, 12, 10, 12)

				Theme.CreateLabel({
					Parent = card,
					Text = def.Title,
					Size = UDim2.new(0.65, 0, 0, 20),
					Color = Theme.Colors.Gold,
					Font = Theme.Fonts.Heading,
					TextSize = 15,
				})

				Theme.CreateLabel({
					Parent = card,
					Text = def.Description,
					Size = UDim2.new(0.65, 0, 0, 28),
					Position = UDim2.fromOffset(0, 20),
					Color = Theme.Colors.MutedSlate,
					TextSize = 11,
					Wrapped = true,
				})

				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Wages: %s (30s cycle)  •  Assign to a matching RoleSlot after hiring",
						Formatters.CurrencyPerSec(-def.SalaryPerSec)
					),
					Size = UDim2.new(0.72, 0, 0, 16),
					Position = UDim2.fromOffset(0, 50),
					Color = Theme.Colors.EmeraldGreen,
					Font = Theme.Fonts.Subheading,
					TextSize = 11,
				})

				local canHire = cash >= def.HireCost and #employees < EmployeeCatalog.MaxEmployeesBase
				Theme.CreateButton({
					Parent = card,
					Name = "HireBtn",
					Text = "Hire  " .. Formatters.Currency(def.HireCost),
					Size = UDim2.fromOffset(140, 38),
					Position = UDim2.new(1, -140, 0, 14),
					Color = if canHire then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
					TextColor = if canHire then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 13,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.HireEmployee)
							local ok, res = pcall(function()
								return fn:InvokeServer(roleId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Cannot Hire",
									Message = res.Message,
									Kind = "error",
								})
							end
							busy = false
						end)
					end,
				})
			end
		else
			if #employees == 0 then
				Theme.CreateLabel({
					Parent = scroll,
					Text = "No employees hired yet. Switch to 'Hire Staff' to recruit operational staff for your businesses!",
					Size = UDim2.new(1, -8, 0, 40),
					Color = Theme.Colors.MutedSlate,
					Font = Theme.Fonts.Subheading,
					TextSize = 13,
					Wrapped = true,
				})
				return
			end

			-- Build ordered list of owned business IDs for one-click assignment cycling
			local ownedBizIds: { string } = {}
			if snapshot and snapshot.Businesses then
				for bId in pairs(snapshot.Businesses) do
					table.insert(ownedBizIds, bId)
				end
				table.sort(ownedBizIds)
			end

			for _, emp in ipairs(employees) do
				local def = EmployeeCatalog.Get(emp.RoleId)
				if not def then
					continue
				end

				local assignedLabel = if emp.BusinessId then ("Assigned: " .. emp.BusinessId) else "UNASSIGNED (0 output!)"
				local unpaid = emp.UnpaidCycles or 0
				local unpaidTag = if unpaid > 0 then string.format("  •  UNPAID %d/3!", unpaid) else ""

				local card = Theme.CreateCard(scroll, emp.Uid, UDim2.new(1, -8, 0, 96), Theme.Colors.NavyElevated)
				Theme.AddPadding(card, 10, 12, 10, 12)

				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%s  —  %s (Skill Lv.%d/%d)", emp.Name, def.Title, emp.SkillLevel, def.MaxSkillLevel),
					Size = UDim2.new(0.62, 0, 0, 20),
					Color = Theme.Colors.CrispWhite,
					Font = Theme.Fonts.Heading,
					TextSize = 14,
				})

				local effSal = EmployeeCatalog.GetEffectiveSalary(def, emp.SkillLevel)
				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%s  •  Wages: %s%s", assignedLabel, Formatters.CurrencyPerSec(-effSal), unpaidTag),
					Size = UDim2.new(0.68, 0, 0, 18),
					Position = UDim2.fromOffset(0, 24),
					Color = if emp.BusinessId then Theme.Colors.EmeraldGreen else Theme.Colors.Gold,
					TextSize = 11,
				})

				-- Assign / Cycle Business Button (cycles through owned businesses -> Unassigned)
				local nextBiz: string? = nil
				if #ownedBizIds > 0 then
					if not emp.BusinessId then
						nextBiz = ownedBizIds[1]
					else
						local curIdx = 0
						for bi, bId in ipairs(ownedBizIds) do
							if bId == emp.BusinessId then
								curIdx = bi
								break
							end
						end
						if curIdx > 0 and curIdx < #ownedBizIds then
							nextBiz = ownedBizIds[curIdx + 1]
						else
							nextBiz = nil
						end
					end
				end

				Theme.CreateButton({
					Parent = card,
					Name = "AssignBtn",
					Text = if #ownedBizIds == 0 then "No Business" elseif nextBiz then ("Assign -> " .. nextBiz) else "Unassign",
					Size = UDim2.fromOffset(190, 24),
					Position = UDim2.fromOffset(0, 48),
					Color = if #ownedBizIds > 0 then Theme.Colors.Gold else Theme.Colors.NavySurface,
					TextColor = if #ownedBizIds > 0 then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 10,
					OnClick = function()
						if busy or #ownedBizIds == 0 then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.AssignEmployee)
							local ok, res = pcall(function()
								return fn:InvokeServer(emp.Uid, nextBiz)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Assignment Blocked",
									Message = res.Message,
									Kind = "error",
								})
							end
							busy = false
						end)
					end,
				})

				if emp.SkillLevel < def.MaxSkillLevel then
					local trainCost = EmployeeCatalog.GetTrainCost(def, emp.SkillLevel)
					local canTrain = cash >= trainCost
					Theme.CreateButton({
						Parent = card,
						Name = "TrainBtn",
						Text = "Train " .. Formatters.Currency(trainCost),
						Size = UDim2.fromOffset(124, 34),
						Position = UDim2.new(1, -196, 0, 12),
						Color = if canTrain then Theme.Colors.ElectricBlue else Theme.Colors.NavySurface,
						TextColor = if canTrain then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
						TextSize = 12,
						OnClick = function()
							if busy then
								return
							end
							busy = true
							task.spawn(function()
								local fn = Remotes.GetFunction(Remotes.Functions.TrainEmployee)
								local ok, res = pcall(function()
									return fn:InvokeServer(emp.Uid)
								end)
								if ok and res and not res.Success then
									ClientState.ToastReceived:Fire({
										Title = "Training Failed",
										Message = res.Message,
										Kind = "error",
									})
								end
								busy = false
							end)
						end,
					})
				end

				Theme.CreateButton({
					Parent = card,
					Name = "FireBtn",
					Text = "Fire",
					Size = UDim2.fromOffset(64, 34),
					Position = UDim2.new(1, -64, 0, 12),
					Color = Theme.Colors.DangerRed,
					TextColor = Theme.Colors.CrispWhite,
					TextSize = 12,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.FireEmployee)
							pcall(function()
								return fn:InvokeServer(emp.Uid)
							end)
							busy = false
						end)
					end,
				})
			end
		end
	end

	hireTabBtn = Theme.CreateButton({
		Parent = tabBar,
		Name = "HireTab",
		Text = "Hire Staff (8 Roles)",
		Size = UDim2.fromOffset(160, 30),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 12,
		OnClick = function()
			activeTab = "Hire"
			rebuild(ClientState.Get())
		end,
	})

	rosterTabBtn = Theme.CreateButton({
		Parent = tabBar,
		Name = "RosterTab",
		Text = "My Roster (0)",
		Size = UDim2.fromOffset(140, 30),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			activeTab = "Roster"
			rebuild(ClientState.Get())
		end,
	})

	ClientState.Changed:Connect(rebuild)
	rebuild(ClientState.Get())

	return frame
end

return EmployeesPanel
