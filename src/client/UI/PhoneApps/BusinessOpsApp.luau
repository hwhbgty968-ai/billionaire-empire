--!strict
--[[
	BusinessOpsApp.luau
	Modular AVERON Smartphone app for Advanced Business Operations:
	- Active Business Challenges (opportunities & setbacks with real choices)
	- Per-business Reputation, Supply/Restock, Auto-Restock, Pricing Tier, Branches, Staff Actions
	- Rival brand pressure & local demand summary
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local AudioController = require(script.Parent.Parent.Parent.Controllers.AudioController)

local BusinessOpsApp = {}

local function clearList(container: ScrollingFrame)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

function BusinessOpsApp.Render(scroll: ScrollingFrame, onRefresh: () -> ())
	clearList(scroll)

	local ok, overview = pcall(function()
		return Remotes.GetFunction(Remotes.Functions.GetBusinessOpsOverview):InvokeServer()
	end)
	if not ok or type(overview) ~= "table" then
		Theme.CreateLabel({
			Parent = scroll,
			Text = "Unable to load Business Ops.",
			Size = UDim2.new(1, 0, 0, 32),
			Color = Theme.Colors.DangerRed,
			Font = Theme.Fonts.Body,
			TextSize = 12,
		})
		return
	end

	local orderIdx = 1

	-- Rival Market Pulse Card
	local rivalCard = Theme.CreateCard(scroll, "RivalPulse", UDim2.new(1, 0, 0, 52), Theme.Colors.NavySurface)
	rivalCard.LayoutOrder = orderIdx
	orderIdx += 1
	Theme.AddPadding(rivalCard, 6, 6, 10, 10)
	Theme.CreateLabel({
		Parent = rivalCard,
		Text = "RIVAL & DEMAND MONITOR",
		Size = UDim2.new(1, 0, 0, 16),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 11,
	})
	Theme.CreateLabel({
		Parent = rivalCard,
		Text = overview.RivalHeadline or "Balanced district competition.",
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 18),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Body,
		TextSize = 10,
		Wrapped = true,
	})

	-- Active Challenge Card (if any)
	local ch = overview.ActiveChallenge
	if ch then
		local chHeight = 76 + (#ch.Choices * 32)
		local chCard = Theme.CreateCard(scroll, "ActiveChallenge", UDim2.new(1, 0, 0, chHeight), Theme.Colors.NavyElevated)
		chCard.LayoutOrder = orderIdx
		orderIdx += 1
		Theme.AddStroke(chCard, Theme.Colors.Gold, 1.5, 0.1)
		Theme.AddPadding(chCard, 8, 8, 10, 10)

		Theme.CreateLabel({
			Parent = chCard,
			Text = string.format("[%s] %s (%s)", string.upper(ch.Kind), ch.Title, ch.BusinessName),
			Size = UDim2.new(1, 0, 0, 18),
			Color = Theme.Colors.Gold,
			Font = Theme.Fonts.Heading,
			TextSize = 12,
		})
		Theme.CreateLabel({
			Parent = chCard,
			Text = ch.Description,
			Size = UDim2.new(1, 0, 0, 34),
			Position = UDim2.fromOffset(0, 20),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Body,
			TextSize = 10,
			Wrapped = true,
		})

		for i, choice in ipairs(ch.Choices) do
			local btn = Theme.CreateButton({
				Parent = chCard,
				Name = "Choice_" .. choice.Id,
				Text = choice.Label,
				Size = UDim2.new(1, 0, 0, 26),
				Position = UDim2.fromOffset(0, 58 + (i - 1) * 30),
				Color = if i == 1 then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
				TextColor = if i == 1 then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
				TextSize = 11,
			})
			btn.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				local res = Remotes.GetFunction(Remotes.Functions.ResolveBusinessChallenge):InvokeServer(choice.Id)
				if res and res.Success then
					AudioController.Play("success")
				else
					AudioController.Play("error")
				end
				onRefresh()
			end)
		end
	end

	-- Owned Businesses Operational Controls
	local bizList = overview.Businesses or {}
	if #bizList == 0 then
		local emptyCard = Theme.CreateCard(scroll, "NoBiz", UDim2.new(1, 0, 0, 62), Theme.Colors.NavySurface)
		emptyCard.LayoutOrder = orderIdx
		Theme.AddPadding(emptyCard, 8, 8, 10, 10)
		Theme.CreateLabel({
			Parent = emptyCard,
			Text = "No businesses founded yet. Open the Businesses tab in the bottom dock to start your first company!",
			Size = UDim2.new(1, 0, 1, 0),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Body,
			TextSize = 11,
			Wrapped = true,
		})
		return
	end

	for _, biz in ipairs(bizList) do
		local staffing = biz.Staffing
		local pnl = biz.PnL
		local missingRoles = if staffing and staffing.MissingRoles then staffing.MissingRoles else {}
		local hasMissing = #missingRoles > 0
		local cardHeight = if hasMissing then 266 else 246

		local card = Theme.CreateCard(scroll, "Ops_" .. biz.Id, UDim2.new(1, 0, 0, cardHeight), Theme.Colors.NavySurface)
		card.LayoutOrder = orderIdx
		orderIdx += 1
		Theme.AddPadding(card, 8, 8, 8, 8)

		local tierTag = if staffing then staffing.SizeTierName else "Small Independent"
		Theme.CreateLabel({
			Parent = card,
			Text = string.format("%s (Lv.%d · %s)", biz.Name, biz.Level, tierTag),
			Size = UDim2.new(0.70, 0, 0, 18),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Heading,
			TextSize = 11,
		})

		local netVal = if pnl then pnl.NetProfitPerSec else 0
		local marginPct = if pnl then pnl.ProfitMarginPct else 0
		local netColor = if netVal >= 0 then Theme.Colors.EmeraldGreen else Theme.Colors.DangerRed
		Theme.CreateLabel({
			Parent = card,
			Text = string.format("%s (%.0f%%)", Formatters.CurrencyPerSec(netVal), marginPct),
			Size = UDim2.new(0.30, 0, 0, 18),
			Position = UDim2.fromScale(0.70, 0),
			Color = netColor,
			Font = Theme.Fonts.Heading,
			TextSize = 11,
			XAlign = Enum.TextXAlignment.Right,
		})

		-- Realistic P&L Breakdown Line
		local yCursor = 20
		if pnl then
			Theme.CreateLabel({
				Parent = card,
				Text = string.format(
					"P&L: Rev $%.1f | Wages -$%.1f | Rent/Util -$%.1f | Ins/Tax -$%.1f",
					pnl.GrossRevenuePerSec,
					pnl.WagesPerSec,
					pnl.RentAndUtilitiesPerSec,
					pnl.MaintenanceAndInsurancePerSec + pnl.TaxPerSec
				),
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, yCursor),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 9,
			})
			yCursor += 16
		end

		-- Ops & Staffing Line
		local covPct = if staffing then math.floor(staffing.OperationalCoverage * 100 + 0.5) else 100
		local mgrPct = if staffing then math.floor((staffing.ManagerBonusMult - 1) * 100 + 0.5) else 0
		Theme.CreateLabel({
			Parent = card,
			Text = string.format(
				"Staffing: %d%% (Mgr +%d%%) | Rep: %d%% | Sup: %d%% | Dem: %.2fx",
				covPct,
				mgrPct,
				biz.Reputation,
				biz.SupplyPct,
				biz.DistrictDemandMult
			),
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.fromOffset(0, yCursor),
			Color = Theme.Colors.ElectricBlue,
			Font = Theme.Fonts.Body,
			TextSize = 9,
		})
		yCursor += 18

		-- Missing Operational Roles Warning Banner
		if hasMissing then
			Theme.CreateLabel({
				Parent = card,
				Text = "MISSING STAFF: " .. table.concat(missingRoles, ", ") .. " (Hire in Employees!)",
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, yCursor),
				Color = Theme.Colors.DangerRed,
				Font = Theme.Fonts.Heading,
				TextSize = 9,
			})
			yCursor += 18
		end

		-- Shift Hours Selector Row (8h / 16h / 24h)
		local shiftModes = {
			{ id = "standard_8h", lbl = "8h Std" },
			{ id = "extended_16h", lbl = "16h Ext" },
			{ id = "ops_24h", lbl = "24h Ops" },
		}
		for si, sm in ipairs(shiftModes) do
			local active = ((biz.ShiftMode or "standard_8h") == sm.id)
			local sBtn = Theme.CreateButton({
				Parent = card,
				Name = "Shift_" .. sm.id,
				Text = sm.lbl,
				Size = UDim2.new(0.32, -2, 0, 22),
				Position = UDim2.new((si - 1) * 0.34, 0, 0, yCursor),
				Color = if active then Theme.Colors.ElectricBlue else Theme.Colors.NavyElevated,
				TextColor = if active then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
				TextSize = 9,
			})
			sBtn.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				Remotes.GetFunction(Remotes.Functions.SetBusinessShiftMode):InvokeServer(biz.Id, sm.id)
				onRefresh()
			end)
		end
		yCursor += 28

		-- Pricing Tier Selector Row
		local tiers = { { id = "value", lbl = "Value" }, { id = "standard", lbl = "Standard" }, { id = "premium", lbl = "Premium" } }
		for ti, t in ipairs(tiers) do
			local active = (biz.PricingTier == t.id)
			local tBtn = Theme.CreateButton({
				Parent = card,
				Name = "Tier_" .. t.id,
				Text = t.lbl,
				Size = UDim2.new(0.32, -2, 0, 22),
				Position = UDim2.new((ti - 1) * 0.34, 0, 0, yCursor),
				Color = if active then Theme.Colors.Gold else Theme.Colors.NavyElevated,
				TextColor = if active then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
				TextSize = 10,
			})
			tBtn.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				Remotes.GetFunction(Remotes.Functions.SetBusinessPricing):InvokeServer(biz.Id, t.id)
				onRefresh()
			end)
		end
		yCursor += 28

		-- Restock & Auto-Restock Row
		local restockBtn = Theme.CreateButton({
			Parent = card,
			Name = "Restock",
			Text = "Restock (" .. Formatters.Currency(biz.RestockCost) .. ")",
			Size = UDim2.new(0.56, -2, 0, 24),
			Position = UDim2.new(0, 0, 0, yCursor),
			Color = Theme.Colors.EmeraldGreen,
			TextColor = Theme.Colors.DeepNavy,
			TextSize = 10,
		})
		restockBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			Remotes.GetFunction(Remotes.Functions.RestockBusiness):InvokeServer(biz.Id)
			onRefresh()
		end)

		local autoBtn = Theme.CreateButton({
			Parent = card,
			Name = "AutoRestock",
			Text = if biz.AutoRestock then "Auto: ON" else "Auto: OFF",
			Size = UDim2.new(0.42, -2, 0, 24),
			Position = UDim2.new(0.58, 2, 0, yCursor),
			Color = if biz.AutoRestock then Theme.Colors.ElectricBlue else Theme.Colors.NavyElevated,
			TextColor = if biz.AutoRestock then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
			TextSize = 10,
		})
		autoBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			Remotes.GetFunction(Remotes.Functions.ToggleAutoRestock):InvokeServer(biz.Id)
			onRefresh()
		end)
		yCursor += 30

		-- Branch Expansion & Management Row
		local branchText = if biz.Branches >= biz.MaxBranches then "Max Branches" else ("+Branch (" .. Formatters.Currency(biz.BranchCost) .. ")")
		local branchBtn = Theme.CreateButton({
			Parent = card,
			Name = "OpenBranch",
			Text = branchText,
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.fromOffset(0, yCursor),
			Color = Theme.Colors.SubtlePurple,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 10,
		})
		branchBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			Remotes.GetFunction(Remotes.Functions.OpenBusinessBranch):InvokeServer(biz.Id)
			onRefresh()
		end)
		yCursor += 28

		local bonusBtn = Theme.CreateButton({
			Parent = card,
			Name = "TeamBonus",
			Text = "Staff Bonus ($120)",
			Size = UDim2.new(0.49, -2, 0, 24),
			Position = UDim2.new(0, 0, 0, yCursor),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.EmeraldGreen,
			TextSize = 10,
		})
		bonusBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			Remotes.GetFunction(Remotes.Functions.RunStaffAction):InvokeServer(biz.Id, "team_bonus")
			onRefresh()
		end)

		local adsBtn = Theme.CreateButton({
			Parent = card,
			Name = "Marketing",
			Text = "Ad Push ($180)",
			Size = UDim2.new(0.49, -2, 0, 24),
			Position = UDim2.new(0.51, 2, 0, yCursor),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.Gold,
			TextSize = 10,
		})
		adsBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			Remotes.GetFunction(Remotes.Functions.RunStaffAction):InvokeServer(biz.Id, "marketing_push")
			onRefresh()
		end)
	end
end

return BusinessOpsApp
