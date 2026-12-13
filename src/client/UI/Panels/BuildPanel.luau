--!strict
--[[
	BuildPanel.luau
	Searchable construction catalogue with category filters, favourites toggle,
	and instant launch into 3D Place / Move / Delete modes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildCatalog = require(ReplicatedStorage.Shared.Config.BuildCatalog)
local BuildTemplates = require(ReplicatedStorage.Shared.Config.BuildTemplates)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)
local BuildController = require(script.Parent.Parent.Parent.Controllers.BuildController)

local BuildPanel = {}

function BuildPanel.Create(parent: Instance, onClosePanel: () -> ()): Frame
	local frame = Instance.new("Frame")
	frame.Name = "BuildPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Construction Catalogue",
		Size = UDim2.new(0.55, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	-- Quick mode buttons on top-right
	local modeBar = Instance.new("Frame")
	modeBar.Size = UDim2.fromOffset(220, 30)
	modeBar.Position = UDim2.new(1, -220, 0, 0)
	modeBar.BackgroundTransparency = 1
	modeBar.Parent = frame

	local mLayout = Instance.new("UIListLayout")
	mLayout.FillDirection = Enum.FillDirection.Horizontal
	mLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	mLayout.Padding = UDim.new(0, 6)
	mLayout.Parent = modeBar

	Theme.CreateButton({
		Parent = modeBar,
		Name = "QuickMove",
		Text = "Move Tool",
		Size = UDim2.fromOffset(100, 28),
		Color = Theme.Colors.SubtlePurple,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			onClosePanel()
			BuildController.SetMoveMode()
		end,
	})

	Theme.CreateButton({
		Parent = modeBar,
		Name = "QuickDelete",
		Text = "Delete Tool",
		Size = UDim2.fromOffset(104, 28),
		Color = Theme.Colors.DangerRed,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			onClosePanel()
			BuildController.SetDeleteMode()
		end,
	})

	-- Search bar
	local searchBox = Instance.new("TextBox")
	searchBox.Name = "SearchBox"
	searchBox.Size = UDim2.new(1, 0, 0, 34)
	searchBox.Position = UDim2.fromOffset(0, 34)
	searchBox.BackgroundColor3 = Theme.Colors.DeepNavy
	searchBox.TextColor3 = Theme.Colors.CrispWhite
	searchBox.PlaceholderColor3 = Theme.Colors.MutedSlate
	searchBox.PlaceholderText = "Search walls, glass, lighting, trees, roads, signs..."
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.Font = Theme.Fonts.Body
	searchBox.TextSize = 13
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.BorderSizePixel = 0
	searchBox.Parent = frame
	Theme.AddCorner(searchBox, 8)
	Theme.AddStroke(searchBox, Theme.Colors.NavyElevated, 1.2, 0.2)
	Theme.AddPadding(searchBox, 0, 10, 0, 10)

	-- Category Tabs (includes Templates)
	local catBar = Instance.new("ScrollingFrame")
	catBar.Size = UDim2.new(1, 0, 0, 32)
	catBar.Position = UDim2.fromOffset(0, 76)
	catBar.BackgroundTransparency = 1
	catBar.BorderSizePixel = 0
	catBar.ScrollBarThickness = 0
	catBar.AutomaticCanvasSize = Enum.AutomaticSize.X
	catBar.CanvasSize = UDim2.new(0, 0, 0, 0)
	catBar.Parent = frame

	local catLayout = Instance.new("UIListLayout")
	catLayout.FillDirection = Enum.FillDirection.Horizontal
	catLayout.Padding = UDim.new(0, 6)
	catLayout.Parent = catBar

	local selectedCategory = "All"
	local catButtons: { [string]: TextButton } = {}
	local templateBusy = false

	-- Item Grid
	local gridScroll = Instance.new("ScrollingFrame")
	gridScroll.Size = UDim2.new(1, 0, 1, -118)
	gridScroll.Position = UDim2.fromOffset(0, 114)
	gridScroll.BackgroundTransparency = 1
	gridScroll.BorderSizePixel = 0
	gridScroll.ScrollBarThickness = 6
	gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gridScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	gridScroll.Parent = frame

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0.48, 0, 0, 96)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.Parent = gridScroll

	local function refreshGrid()
		for _, child in ipairs(gridScroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		for catName, btn in pairs(catButtons) do
			if catName == selectedCategory then
				btn.BackgroundColor3 = Theme.Colors.ElectricBlue
				btn.TextColor3 = Theme.Colors.DeepNavy
			else
				btn.BackgroundColor3 = Theme.Colors.NavyElevated
				btn.TextColor3 = Theme.Colors.CrispWhite
			end
		end

		local state = ClientState.Get()
		local favs = if state then state.FavouriteBuildItems else {}
		local cash = if state then state.Cash else 0

		if selectedCategory == "Templates" then
			for _, tplId in ipairs(BuildTemplates.Order) do
				local tpl = BuildTemplates.Get(tplId)
				if not tpl then
					continue
				end
				local totalCost = BuildTemplates.GetTotalCost(tpl)
				local card = Theme.CreateCard(gridScroll, tplId, UDim2.fromOffset(120, 96), Theme.Colors.NavyElevated)
				Theme.AddPadding(card, 10, 10, 10, 10)

				Theme.CreateLabel({
					Parent = card,
					Text = tpl.Name,
					Size = UDim2.new(1, 0, 0, 18),
					Color = Theme.Colors.Gold,
					Font = Theme.Fonts.Heading,
					TextSize = 13,
				})
				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%d parts • Instant Build", #tpl.Parts),
					Size = UDim2.new(1, 0, 0, 16),
					Position = UDim2.fromOffset(0, 20),
					Color = Theme.Colors.MutedSlate,
					TextSize = 11,
				})

				local canAfford = cash >= totalCost
				Theme.CreateButton({
					Parent = card,
					Name = "BuildTplBtn",
					Text = "Build  " .. Formatters.Currency(totalCost),
					Size = UDim2.new(1, 0, 0, 28),
					Position = UDim2.fromOffset(0, 46),
					Color = if canAfford then Theme.Colors.Gold else Theme.Colors.NavySurface,
					TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 12,
					OnClick = function()
						if templateBusy then
							return
						end
						templateBusy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.ApplyTemplate)
							local ok, res = pcall(function()
								return fn:InvokeServer(tplId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Template Failed",
									Message = res.Message,
									Kind = "error",
								})
							elseif ok and res and res.Success then
								onClosePanel()
							end
							templateBusy = false
						end)
					end,
				})
			end
			return
		end

		local query = string.lower(searchBox.Text)

		for _, itemId in ipairs(BuildCatalog.Order) do
			local def = BuildCatalog.Get(itemId)
			if not def then
				continue
			end

			local isFav = favs[itemId] == true
			if selectedCategory == "Favourites" and not isFav then
				continue
			elseif selectedCategory ~= "All" and selectedCategory ~= "Favourites" and def.Category ~= selectedCategory then
				continue
			end

			if #query > 0 then
				local match = string.find(string.lower(def.Name), query, 1, true) ~= nil
					or string.find(string.lower(def.Category), query, 1, true) ~= nil
				if not match then
					for _, tag in ipairs(def.Tags) do
						if string.find(string.lower(tag), query, 1, true) ~= nil then
							match = true
							break
						end
					end
				end
				if not match then
					continue
				end
			end

			local card = Theme.CreateCard(gridScroll, itemId, UDim2.fromOffset(120, 96), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 10, 10, 10, 10)

			-- Color swatch bar
			local swatch = Instance.new("Frame")
			swatch.Size = UDim2.fromOffset(6, 76)
			swatch.BackgroundColor3 = Color3.fromRGB(def.AccentColor[1], def.AccentColor[2], def.AccentColor[3])
			swatch.BorderSizePixel = 0
			swatch.Parent = card
			Theme.AddCorner(swatch, 3)

			Theme.CreateLabel({
				Parent = card,
				Text = def.Name,
				Size = UDim2.new(1, -48, 0, 18),
				Position = UDim2.fromOffset(14, 0),
				Color = Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Heading,
				TextSize = 13,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("%s  •  %dx%dx%d", def.Category, def.SizeX, def.SizeY, def.SizeZ),
				Size = UDim2.new(1, -48, 0, 14),
				Position = UDim2.fromOffset(14, 20),
				Color = Theme.Colors.MutedSlate,
				TextSize = 11,
			})

			-- Favourite Star Toggle
			Theme.CreateButton({
				Parent = card,
				Name = "FavBtn",
				Text = if isFav then "★" else "☆",
				Size = UDim2.fromOffset(26, 26),
				Position = UDim2.new(1, -26, 0, -2),
				Color = Theme.Colors.DeepNavy,
				TextColor = if isFav then Theme.Colors.Gold else Theme.Colors.MutedSlate,
				TextSize = 14,
				OnClick = function()
					Remotes.GetEvent(Remotes.Events.ToggleFavourite):FireServer(itemId)
				end,
			})

			local canAfford = cash >= def.Cost
			Theme.CreateButton({
				Parent = card,
				Name = "PlaceBtn",
				Text = "Place  " .. Formatters.Currency(def.Cost),
				Size = UDim2.new(1, -14, 0, 28),
				Position = UDim2.fromOffset(14, 46),
				Color = if canAfford then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
				TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
				TextSize = 12,
				OnClick = function()
					onClosePanel()
					BuildController.SetPlaceMode(itemId)
				end,
			})
		end
	end

	local allCats = { "All", "Templates", "Favourites", "Structure", "Furniture", "Lighting", "Landscaping", "Roads", "Signs" }
	for _, catName in ipairs(allCats) do
		local btn = Theme.CreateButton({
			Parent = catBar,
			Name = "Cat_" .. catName,
			Text = catName,
			Size = UDim2.fromOffset(math.max(66, #catName * 8 + 16), 28),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 12,
			OnClick = function()
				selectedCategory = catName
				refreshGrid()
			end,
		})
		catButtons[catName] = btn
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(refreshGrid)
	ClientState.Changed:Connect(refreshGrid)
	refreshGrid()

	return frame
end

return BuildPanel
