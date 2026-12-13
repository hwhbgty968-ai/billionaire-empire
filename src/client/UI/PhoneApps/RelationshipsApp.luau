--!strict
--[[
	RelationshipsApp.luau
	Modular AVERON Smartphone app for Relationships, NPC Dialogue, Memories,
	Dating, Marriage, and Family Household Management.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local AudioController = require(script.Parent.Parent.Parent.Controllers.AudioController)

local RelationshipsApp = {}

local function clearList(container: ScrollingFrame)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

function RelationshipsApp.Render(scroll: ScrollingFrame, selectedNpcId: string?, onSelectNpc: (string?) -> (), lastReplyText: string?)
	clearList(scroll)

	local ok, overview = pcall(function()
		return Remotes.GetFunction(Remotes.Functions.GetRelationshipsOverview):InvokeServer()
	end)
	if not ok or type(overview) ~= "table" then
		Theme.CreateLabel({
			Parent = scroll,
			Text = "Unable to load Relationships.",
			Size = UDim2.new(1, 0, 0, 32),
			Color = Theme.Colors.DangerRed,
			Font = Theme.Fonts.Body,
			TextSize = 12,
		})
		return
	end

	local hh = overview.Household or {}
	local famCount = if hh.FamilyMembers then #hh.FamilyMembers else 0

	-- Selected NPC Detail & Dialogue View
	if selectedNpcId then
		local npc = nil
		for _, n in ipairs(overview.Npcs or {}) do
			if n.Id == selectedNpcId then
				npc = n
				break
			end
		end

		if npc then
			local backBtn = Theme.CreateButton({
				Parent = scroll,
				Name = "BackContacts",
				Text = "< All Contacts & Family",
				Size = UDim2.new(1, 0, 0, 26),
				Color = Theme.Colors.NavyElevated,
				TextColor = Theme.Colors.CrispWhite,
				TextSize = 11,
			})
			backBtn.LayoutOrder = 1
			backBtn.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				onSelectNpc(nil)
			end)

			local profileCard = Theme.CreateCard(scroll, "NpcProfile", UDim2.new(1, 0, 0, 108), Theme.Colors.NavySurface)
			profileCard.LayoutOrder = 2
			Theme.AddPadding(profileCard, 8, 8, 10, 10)
			Theme.CreateLabel({
				Parent = profileCard,
				Text = string.format("%s — %s", npc.Name, npc.Role),
				Size = UDim2.new(1, 0, 0, 18),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 13,
			})
			Theme.CreateLabel({
				Parent = profileCard,
				Text = string.format("Stage: %s | Affinity: %d | Trust: %d", string.upper(npc.Stage), npc.Affinity, npc.Trust),
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 20),
				Color = Theme.Colors.ElectricBlue,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})
			Theme.CreateLabel({
				Parent = profileCard,
				Text = string.format("Schedule (%s): %s", npc.SchedulePhase or "Day", npc.CurrentLocation or "AVERON"),
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 38),
				Color = Theme.Colors.EmeraldGreen,
				Font = Theme.Fonts.Body,
				TextSize = 10,
			})
			Theme.CreateLabel({
				Parent = profileCard,
				Text = lastReplyText or ('"' .. npc.Greeting .. '"'),
				Size = UDim2.new(1, 0, 0, 34),
				Position = UDim2.fromOffset(0, 56),
				Color = Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Body,
				TextSize = 10,
				Wrapped = true,
			})

			-- Dialogue Choices
			local dlgOrder = 3
			local dlgHdr = Theme.CreateLabel({
				Parent = scroll,
				Text = "CONVERSATION CHOICES",
				Size = UDim2.new(1, 0, 0, 16),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 11,
			})
			dlgHdr.LayoutOrder = dlgOrder
			dlgOrder += 1

			for _, opt in ipairs(npc.DialogueOptions or {}) do
				local oBtn = Theme.CreateButton({
					Parent = scroll,
					Name = "Dlg_" .. opt.Id,
					Text = opt.Label,
					Size = UDim2.new(1, 0, 0, 28),
					Color = Theme.Colors.NavyElevated,
					TextColor = Theme.Colors.CrispWhite,
					TextSize = 10,
				})
				oBtn.LayoutOrder = dlgOrder
				dlgOrder += 1
				oBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					local res = Remotes.GetFunction(Remotes.Functions.TalkToNpc):InvokeServer(npc.Id, opt.Id)
					local reply = if res and res.Data and res.Data.Reply then ('"' .. res.Data.Reply .. '"') elseif res then res.Message else nil
					if res and res.Success then
						AudioController.Play("success")
					else
						AudioController.Play("error")
					end
					RelationshipsApp.Render(scroll, npc.Id, onSelectNpc, reply)
				end)
			end

			-- Social Outings
			local outHdr = Theme.CreateLabel({
				Parent = scroll,
				Text = "SOCIAL ACTIVITIES",
				Size = UDim2.new(1, 0, 0, 16),
				Color = Theme.Colors.EmeraldGreen,
				Font = Theme.Fonts.Heading,
				TextSize = 11,
			})
			outHdr.LayoutOrder = dlgOrder
			dlgOrder += 1

			for _, actId in ipairs(overview.OrderedActivityIds or {}) do
				local act = overview.Activities and overview.Activities[actId]
				if act then
					local costTxt = if act.CostCash > 0 then ("$" .. tostring(act.CostCash)) else "Free"
					local aBtn = Theme.CreateButton({
						Parent = scroll,
						Name = "Act_" .. act.Id,
						Text = string.format("%s (%s · +%d Aff)", act.Name, costTxt, act.AffinityGain),
						Size = UDim2.new(1, 0, 0, 26),
						Color = Theme.Colors.NavySurface,
						TextColor = Theme.Colors.EmeraldGreen,
						TextSize = 10,
					})
					aBtn.LayoutOrder = dlgOrder
					dlgOrder += 1
					aBtn.MouseButton1Click:Connect(function()
						AudioController.Play("click")
						Remotes.GetFunction(Remotes.Functions.DoSocialActivity):InvokeServer(npc.Id, act.Id)
						RelationshipsApp.Render(scroll, npc.Id, onSelectNpc, nil)
					end)
				end
			end

			-- Relationship Milestone Actions (Date / Propose / Marry / Reconcile / Separate)
			local actRow = Theme.CreateCard(scroll, "RelMilestones", UDim2.new(1, 0, 0, 68), Theme.Colors.NavySurface)
			actRow.LayoutOrder = dlgOrder
			dlgOrder += 1
			Theme.AddPadding(actRow, 6, 6, 6, 6)

			local primaryActionId = "start_dating"
			local primaryLabel = "Ask to Date (55+ Aff)"
			if npc.Affinity < 15 then
				primaryActionId = "reconcile"
				primaryLabel = "Reconcile / Apologize"
			elseif npc.Stage == "dating" then
				primaryActionId = "propose"
				primaryLabel = "Propose Marriage (80+ Aff)"
			elseif npc.Stage == "engaged" then
				primaryActionId = "marry"
				primaryLabel = "Hold Wedding ($" .. tostring(overview.WeddingCostCash or 1200) .. ")"
			elseif npc.Stage == "spouse" then
				primaryActionId = ""
				primaryLabel = "Married (+$" .. tostring(npc.SpouseIncomePerCycle) .. "/cycle)"
			end

			local pBtn = Theme.CreateButton({
				Parent = actRow,
				Name = "PrimaryMilestone",
				Text = primaryLabel,
				Size = UDim2.new(1, 0, 0, 26),
				Color = if primaryActionId == "" then Theme.Colors.Gold else Theme.Colors.SubtlePurple,
				TextColor = if primaryActionId == "" then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite,
				TextSize = 10,
			})
			if primaryActionId ~= "" then
				pBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					Remotes.GetFunction(Remotes.Functions.RelationshipAction):InvokeServer(npc.Id, primaryActionId)
					RelationshipsApp.Render(scroll, npc.Id, onSelectNpc, nil)
				end)
			end

			if npc.Stage == "dating" or npc.Stage == "engaged" or npc.Stage == "spouse" then
				local sepBtn = Theme.CreateButton({
					Parent = actRow,
					Name = "SeparateBtn",
					Text = "Part Ways Respectfully",
					Size = UDim2.new(1, 0, 0, 24),
					Position = UDim2.fromOffset(0, 30),
					Color = Theme.Colors.NavyElevated,
					TextColor = Theme.Colors.DangerRed,
					TextSize = 10,
				})
				sepBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					Remotes.GetFunction(Remotes.Functions.RelationshipAction):InvokeServer(npc.Id, "separate")
					RelationshipsApp.Render(scroll, npc.Id, onSelectNpc, nil)
				end)
			end

			-- Persistent Memories
			if npc.Memories and #npc.Memories > 0 then
				local mCard = Theme.CreateCard(scroll, "NpcMemories", UDim2.new(1, 0, 0, 24 + math.min(4, #npc.Memories) * 16), Theme.Colors.NavyElevated)
				mCard.LayoutOrder = dlgOrder
				Theme.AddPadding(mCard, 6, 6, 8, 8)
				Theme.CreateLabel({
					Parent = mCard,
					Text = "SHARED MEMORIES",
					Size = UDim2.new(1, 0, 0, 14),
					Color = Theme.Colors.Gold,
					Font = Theme.Fonts.Heading,
					TextSize = 10,
				})
				for mi, mem in ipairs(npc.Memories) do
					if mi > 4 then
						break
					end
					Theme.CreateLabel({
						Parent = mCard,
						Text = "• " .. mem.Tag,
						Size = UDim2.new(1, 0, 0, 14),
						Position = UDim2.fromOffset(0, 16 + (mi - 1) * 15),
						Color = Theme.Colors.CrispWhite,
						Font = Theme.Fonts.Body,
						TextSize = 10,
					})
				end
			end
			return
		end
	end

	-- Household & Family Overview Card
	local spouseText = "Single"
	if hh.SpouseNpcId then
		for _, n in ipairs(overview.Npcs or {}) do
			if n.Id == hh.SpouseNpcId then
				spouseText = "Married to " .. n.Name
				break
			end
		end
	elseif hh.EngagedNpcId then
		spouseText = "Engaged!"
	end

	local famCard = Theme.CreateCard(scroll, "FamilyCard", UDim2.new(1, 0, 0, 108), Theme.Colors.NavySurface)
	famCard.LayoutOrder = 1
	Theme.AddPadding(famCard, 8, 8, 10, 10)
	Theme.CreateLabel({
		Parent = famCard,
		Text = "Household: " .. spouseText,
		Size = UDim2.new(1, 0, 0, 18),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 12,
	})
	Theme.CreateLabel({
		Parent = famCard,
		Text = string.format("Home: %s | Family: %d | Happiness: %d%%", overview.CurrentHomeName or "Starter Apt", famCount, hh.Happiness or 75),
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 20),
		Color = Theme.Colors.EmeraldGreen,
		Font = Theme.Fonts.Body,
		TextSize = 10,
	})

	local outBtn = Theme.CreateButton({
		Parent = famCard,
		Name = "FamilyOuting",
		Text = "Family Outing ($60)",
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 42),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 10,
	})
	outBtn.MouseButton1Click:Connect(function()
		AudioController.Play("click")
		Remotes.GetFunction(Remotes.Functions.FamilyAction):InvokeServer("family_outing", nil)
		onSelectNpc(nil)
	end)

	local childBtn = Theme.CreateButton({
		Parent = famCard,
		Name = "AdoptChild",
		Text = "Adopt Child ($" .. tostring(overview.AdoptionCostCash or 600) .. ")",
		Size = UDim2.new(0.49, -2, 0, 24),
		Position = UDim2.new(0, 0, 0, 70),
		Color = Theme.Colors.SubtlePurple,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 10,
	})
	childBtn.MouseButton1Click:Connect(function()
		AudioController.Play("click")
		Remotes.GetFunction(Remotes.Functions.FamilyAction):InvokeServer("adopt_child", nil)
		onSelectNpc(nil)
	end)

	local petBtn = Theme.CreateButton({
		Parent = famCard,
		Name = "AdoptPet",
		Text = "Adopt Pet ($" .. tostring(overview.PetAdoptionCostCash or 250) .. ")",
		Size = UDim2.new(0.49, -2, 0, 24),
		Position = UDim2.new(0.51, 2, 0, 70),
		Color = Theme.Colors.EmeraldGreen,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 10,
	})
	petBtn.MouseButton1Click:Connect(function()
		AudioController.Play("click")
		Remotes.GetFunction(Remotes.Functions.FamilyAction):InvokeServer("adopt_pet", nil)
		onSelectNpc(nil)
	end)

	-- Contact Roster
	local orderIdx = 2
	for _, npc in ipairs(overview.Npcs or {}) do
		local row = Theme.CreateCard(scroll, "Npc_" .. npc.Id, UDim2.new(1, 0, 0, 52), Theme.Colors.NavySurface)
		row.LayoutOrder = orderIdx
		orderIdx += 1
		Theme.AddPadding(row, 6, 6, 8, 8)

		Theme.CreateLabel({
			Parent = row,
			Text = string.format("%s · %s", npc.Name, npc.Role),
			Size = UDim2.new(0.68, 0, 0, 18),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Heading,
			TextSize = 11,
		})
		Theme.CreateLabel({
			Parent = row,
			Text = string.format("%s (%d)", string.upper(npc.Stage), npc.Affinity),
			Size = UDim2.new(0.32, 0, 0, 18),
			Position = UDim2.fromScale(0.68, 0),
			Color = Theme.Colors.Gold,
			Font = Theme.Fonts.Subheading,
			TextSize = 10,
			XAlign = Enum.TextXAlignment.Right,
		})
		Theme.CreateLabel({
			Parent = row,
			Text = "Now at: " .. (npc.CurrentLocation or "AVERON"),
			Size = UDim2.new(0.68, 0, 0, 16),
			Position = UDim2.fromOffset(0, 22),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Body,
			TextSize = 10,
		})

		local chatBtn = Theme.CreateButton({
			Parent = row,
			Name = "ChatBtn",
			Text = "Chat",
			Size = UDim2.fromOffset(54, 22),
			Position = UDim2.new(1, -54, 0, 18),
			Color = Theme.Colors.ElectricBlue,
			TextColor = Theme.Colors.DeepNavy,
			TextSize = 11,
		})
		chatBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			onSelectNpc(npc.Id)
		end)
	end
end

return RelationshipsApp
