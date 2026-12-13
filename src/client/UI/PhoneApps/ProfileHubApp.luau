--!strict
--[[
	ProfileHubApp.luau
	Modular AVERON Smartphone app serving:
	- News (live AVERON NewsService headlines)
	- Calendar (live rent countdown, World Event, ASX dividend cadence, daily schedule)
	- Ledger (persistent FinancialHistory transaction log)
	- Settings (Sound, Notifications, Home Visitor Permissions, Door Lock, Appearance Preset)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local AudioController = require(script.Parent.Parent.Parent.Controllers.AudioController)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

local ProfileHubApp = {}

local function clearList(container: ScrollingFrame)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

function ProfileHubApp.Render(scroll: ScrollingFrame, mode: string, onRefresh: () -> ())
	clearList(scroll)
	local orderIdx = 1

	if mode == "News" then
		local ok, feed = pcall(function()
			return Remotes.GetFunction(Remotes.Functions.GetNewsFeed):InvokeServer()
		end)
		if not ok or type(feed) ~= "table" or #feed == 0 then
			Theme.CreateLabel({
				Parent = scroll,
				Text = "No AVERON headlines yet.",
				Size = UDim2.new(1, 0, 0, 28),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 11,
			})
			return
		end
		for i, item in ipairs(feed) do
			local nc = Theme.CreateCard(scroll, "News_" .. tostring(i), UDim2.new(1, 0, 0, 56), Theme.Colors.NavySurface)
			nc.LayoutOrder = orderIdx
			orderIdx += 1
			Theme.AddPadding(nc, 6, 6, 8, 8)
			Theme.CreateLabel({
				Parent = nc,
				Text = "[" .. tostring(item.Category) .. "] " .. tostring(item.Headline),
				Size = UDim2.new(1, 0, 0, 16),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 11,
			})
			Theme.CreateLabel({
				Parent = nc,
				Text = tostring(item.Summary),
				Size = UDim2.new(1, 0, 0, 26),
				Position = UDim2.fromOffset(0, 18),
				Color = Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Body,
				TextSize = 10,
				Wrapped = true,
			})
		end
		return
	end

	if mode == "Ledger" then
		local ok, txs = pcall(function()
			return Remotes.GetFunction(Remotes.Functions.GetFinancialHistory):InvokeServer()
		end)
		if not ok or type(txs) ~= "table" or #txs == 0 then
			Theme.CreateLabel({
				Parent = scroll,
				Text = "No financial transactions recorded yet. Deposit, withdraw, or buy an item to see your ledger!",
				Size = UDim2.new(1, 0, 0, 48),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 11,
				Wrapped = true,
			})
			return
		end
		for i, tx in ipairs(txs) do
			local tc = Theme.CreateCard(scroll, "Tx_" .. tostring(i), UDim2.new(1, 0, 0, 42), Theme.Colors.NavySurface)
			tc.LayoutOrder = orderIdx
			orderIdx += 1
			Theme.AddPadding(tc, 6, 6, 8, 8)
			local isPos = (tx.Amount or 0) >= 0
			local clr = if isPos then Theme.Colors.EmeraldGreen else Theme.Colors.DangerRed
			local sign = if isPos then "+" else "-"
			Theme.CreateLabel({
				Parent = tc,
				Text = tostring(tx.Source),
				Size = UDim2.new(0.66, 0, 0, 16),
				Color = Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})
			Theme.CreateLabel({
				Parent = tc,
				Text = sign .. Formatters.Currency(math.abs(tx.Amount or 0)),
				Size = UDim2.new(0.34, 0, 0, 16),
				Position = UDim2.fromScale(0.66, 0),
				Color = clr,
				Font = Theme.Fonts.Heading,
				TextSize = 11,
				XAlign = Enum.TextXAlignment.Right,
			})
			Theme.CreateLabel({
				Parent = tc,
				Text = string.format("%s · %s Account", string.upper(tostring(tx.Kind)), tostring(tx.Account)),
				Size = UDim2.new(1, 0, 0, 14),
				Position = UDim2.fromOffset(0, 17),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 9,
			})
		end
		return
	end

	if mode == "Calendar" then
		local snap = ClientState.Get()
		local items = {
			{ Title = "Residence Rent Cycle", Detail = if snap and snap.RentDueInSeconds > 0 then ("Due in " .. Formatters.Duration(snap.RentDueInSeconds)) else "No rent due (Owned / Free)" },
			{ Title = "Active World Event", Detail = if snap and snap.ActiveEventName then snap.ActiveEventName else "Calm Market (Next event soon)" },
			{ Title = "AVERON Stock Exchange", Detail = "Live ticks every 15s · Dividends every 3m" },
			{ Title = "Daily Reward", Detail = if snap and snap.DailyRewardReady then "READY TO CLAIM in Quests!" else "Already claimed today" },
			{ Title = "Current Location", Detail = if snap then snap.CurrentLocation else "AVERON City" },
		}
		for i, entry in ipairs(items) do
			local cc = Theme.CreateCard(scroll, "Cal_" .. tostring(i), UDim2.new(1, 0, 0, 48), Theme.Colors.NavySurface)
			cc.LayoutOrder = orderIdx
			orderIdx += 1
			Theme.AddPadding(cc, 6, 6, 8, 8)
			Theme.CreateLabel({ Parent = cc, Text = entry.Title, Size = UDim2.new(1, 0, 0, 16), Color = Theme.Colors.ElectricBlue, Font = Theme.Fonts.Heading, TextSize = 11 })
			Theme.CreateLabel({ Parent = cc, Text = entry.Detail, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 18), Color = Theme.Colors.CrispWhite, Font = Theme.Fonts.Body, TextSize = 10 })
		end
		return
	end

	if mode == "Worlds" then
		local ok, am = pcall(function()
			return Remotes.GetFunction(Remotes.Functions.GetWorldsOverview):InvokeServer()
		end)
		if not ok or type(am) ~= "table" then
			return
		end
		local slotHdr = Theme.CreateCard(scroll, "WorldSlotsHdr", UDim2.new(1, 0, 0, 50), Theme.Colors.NavySurface)
		slotHdr.LayoutOrder = orderIdx
		orderIdx += 1
		Theme.AddPadding(slotHdr, 6, 6, 10, 10)
		Theme.CreateLabel({ Parent = slotHdr, Text = string.format("Personal World Slots: %d / %d", #(am.PersonalWorlds or {}), am.MaxWorldSlots or 1), Size = UDim2.new(1, 0, 0, 18), Color = Theme.Colors.Gold, Font = Theme.Fonts.Heading, TextSize = 12 })
		Theme.CreateLabel({ Parent = slotHdr, Text = "Personal worlds are Private by default. Extra slots planned.", Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 20), Color = Theme.Colors.MutedSlate, Font = Theme.Fonts.Body, TextSize = 10 })

		for _, w in ipairs(am.PersonalWorlds or {}) do
			local wc = Theme.CreateCard(scroll, "World_" .. w.WorldId, UDim2.new(1, 0, 0, 88), Theme.Colors.NavySurface)
			wc.LayoutOrder = orderIdx
			orderIdx += 1
			Theme.AddPadding(wc, 8, 8, 8, 8)
			Theme.CreateLabel({ Parent = wc, Text = string.format("%s [%s]", w.Name, string.upper(w.Privacy)), Size = UDim2.new(1, 0, 0, 18), Color = Theme.Colors.CrispWhite, Font = Theme.Fonts.Heading, TextSize = 12 })
			Theme.CreateLabel({ Parent = wc, Text = "World ID: " .. w.WorldId, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 20), Color = Theme.Colors.MutedSlate, Font = Theme.Fonts.Body, TextSize = 10 })

			local modes = { "Private", "Friends", "Public" }
			for mi, priv in ipairs(modes) do
				local active = (w.Privacy == priv)
				local pBtn = Theme.CreateButton({
					Parent = wc,
					Name = "Priv_" .. priv,
					Text = priv,
					Size = UDim2.new(0.32, -2, 0, 26),
					Position = UDim2.new((mi - 1) * 0.34, 0, 0, 44),
					Color = if active then Theme.Colors.EmeraldGreen else Theme.Colors.NavyElevated,
					TextColor = if active then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
					TextSize = 10,
				})
				pBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					Remotes.GetFunction(Remotes.Functions.UpdateWorldSettings):InvokeServer(w.WorldId, { Privacy = priv })
					onRefresh()
				end)
			end
		end
		return
	end

	-- Settings & Player Identity Profile
	local ok, prof = pcall(function()
		return Remotes.GetFunction(Remotes.Functions.GetProfileOverview):InvokeServer()
	end)
	if not ok or type(prof) ~= "table" then
		return
	end

	local pData = prof.Profile or {}
	local skills = pData.Skills or {}
	local settings = pData.Settings or {}

	local idCard = Theme.CreateCard(scroll, "IdentityCard", UDim2.new(1, 0, 0, 96), Theme.Colors.NavySurface)
	idCard.LayoutOrder = orderIdx
	orderIdx += 1
	Theme.AddPadding(idCard, 8, 8, 10, 10)
	Theme.CreateLabel({ Parent = idCard, Text = string.format("%s (@%s)", prof.DisplayName, prof.Username), Size = UDim2.new(1, 0, 0, 18), Color = Theme.Colors.Gold, Font = Theme.Fonts.Heading, TextSize = 12 })
	Theme.CreateLabel({ Parent = idCard, Text = string.format("%s | %s", prof.RankName, prof.CareerName), Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 20), Color = Theme.Colors.ElectricBlue, Font = Theme.Fonts.Body, TextSize = 10 })
	Theme.CreateLabel({ Parent = idCard, Text = string.format("Home: %s | Spouse: %s", prof.CurrentHomeName, prof.SpouseName), Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 38), Color = Theme.Colors.EmeraldGreen, Font = Theme.Fonts.Body, TextSize = 10 })
	Theme.CreateLabel({ Parent = idCard, Text = string.format("Skills — Fin:%d  Lead:%d  Char:%d  Log:%d  Tech:%d", skills.Finance or 1, skills.Leadership or 1, skills.Charisma or 1, skills.Logistics or 1, skills.Tech or 1), Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 58), Color = Theme.Colors.CrispWhite, Font = Theme.Fonts.Body, TextSize = 10 })

	local function addToggle(label: string, key: string, currentVal: boolean)
		local btn = Theme.CreateButton({
			Parent = scroll,
			Name = "Set_" .. key,
			Text = label .. ": " .. (if currentVal then "ON" else "OFF"),
			Size = UDim2.new(1, 0, 0, 30),
			Color = if currentVal then Theme.Colors.EmeraldGreen else Theme.Colors.NavyElevated,
			TextColor = if currentVal then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
			TextSize = 11,
		})
		btn.LayoutOrder = orderIdx
		orderIdx += 1
		btn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			local patch: { [string]: any } = {}
			patch[key] = not currentVal
			Remotes.GetFunction(Remotes.Functions.UpdatePlayerSettings):InvokeServer(patch)
			onRefresh()
		end)
	end

	addToggle("Sound Effects", "SoundEnabled", settings.SoundEnabled ~= false)
	addToggle("Notifications", "NotificationsEnabled", settings.NotificationsEnabled ~= false)
	addToggle("Allow Home Visitors", "AllowHomeVisitors", settings.AllowHomeVisitors ~= false)
	addToggle("Apartment Door Lock", "DoorLocked", settings.DoorLocked == true)
end

return ProfileHubApp
