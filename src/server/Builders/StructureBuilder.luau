--!strict
--[[
	StructureBuilder.luau
	Procedural 3D model factory for construction items and business buildings.
	Generates sleek, anchored Roblox Models using the Billionaire Empire visual palette.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuildCatalog = require(ReplicatedStorage.Shared.Config.BuildCatalog)
local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)

type BuildItemDef = BuildCatalog.BuildItemDef
type BusinessDef = BusinessCatalog.BusinessDef

local StructureBuilder = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

--[[
	Builds a placed construction item model centered horizontally at `baseCFrame`
	with its bottom resting at `baseCFrame.Position.Y`.
]]
function StructureBuilder.BuildStructureModel(
	itemDef: BuildItemDef,
	baseCFrame: CFrame,
	uid: string,
	ownerUserId: number
): Model
	local model = Instance.new("Model")
	model.Name = itemDef.Id .. "_" .. string.sub(uid, 1, 8)
	model:SetAttribute("StructureUid", uid)
	model:SetAttribute("ItemId", itemDef.Id)
	model:SetAttribute("OwnerUserId", ownerUserId)

	local sx, sy, sz = itemDef.SizeX, itemDef.SizeY, itemDef.SizeZ
	local primaryColor = rgb(itemDef.PrimaryColor)
	local accentColor = rgb(itemDef.AccentColor)

	-- Invisible bounding hitbox serves as PrimaryPart for clean raycasting & movement
	local root = makePart({
		Name = "Root",
		Size = Vector3.new(sx, sy, sz),
		CFrame = baseCFrame * CFrame.new(0, sy / 2, 0),
		Color = primaryColor,
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	model.PrimaryPart = root

	local style = itemDef.Style

	if style == "Wall" then
		makePart({
			Name = "Body",
			Size = Vector3.new(sx, sy - 1, sz),
			CFrame = baseCFrame * CFrame.new(0, (sy - 1) / 2 + 0.5, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "BaseTrim",
			Size = Vector3.new(sx, 0.5, sz + 0.15),
			CFrame = baseCFrame * CFrame.new(0, 0.25, 0),
			Color = accentColor,
			Parent = model,
		})
		makePart({
			Name = "TopTrim",
			Size = Vector3.new(sx, 0.5, sz + 0.15),
			CFrame = baseCFrame * CFrame.new(0, sy - 0.25, 0),
			Color = accentColor,
			Parent = model,
		})
	elseif style == "Window" then
		-- Glass panel + sleek navy frame
		makePart({
			Name = "Glass",
			Size = Vector3.new(sx - 1, sy - 1.5, sz * 0.4),
			CFrame = baseCFrame * CFrame.new(0, sy / 2, 0),
			Color = primaryColor,
			Material = Enum.Material.Glass,
			Transparency = 0.45,
			Parent = model,
		})
		makePart({
			Name = "BottomFrame",
			Size = Vector3.new(sx, 0.8, sz),
			CFrame = baseCFrame * CFrame.new(0, 0.4, 0),
			Color = accentColor,
			Parent = model,
		})
		makePart({
			Name = "TopFrame",
			Size = Vector3.new(sx, 0.7, sz),
			CFrame = baseCFrame * CFrame.new(0, sy - 0.35, 0),
			Color = accentColor,
			Parent = model,
		})
		makePart({
			Name = "LeftPost",
			Size = Vector3.new(0.6, sy, sz),
			CFrame = baseCFrame * CFrame.new(-sx / 2 + 0.3, sy / 2, 0),
			Color = accentColor,
			Parent = model,
		})
		makePart({
			Name = "RightPost",
			Size = Vector3.new(0.6, sy, sz),
			CFrame = baseCFrame * CFrame.new(sx / 2 - 0.3, sy / 2, 0),
			Color = accentColor,
			Parent = model,
		})
	elseif style == "Door" then
		-- Open architectural doorway with glass transom & gold accents
		makePart({
			Name = "LeftPillar",
			Size = Vector3.new(1.2, sy, sz),
			CFrame = baseCFrame * CFrame.new(-sx / 2 + 0.6, sy / 2, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "RightPillar",
			Size = Vector3.new(1.2, sy, sz),
			CFrame = baseCFrame * CFrame.new(sx / 2 - 0.6, sy / 2, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "Header",
			Size = Vector3.new(sx, 2, sz),
			CFrame = baseCFrame * CFrame.new(0, sy - 1, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "GoldAccent",
			Size = Vector3.new(sx - 0.4, 0.25, sz + 0.2),
			CFrame = baseCFrame * CFrame.new(0, sy - 2.05, 0),
			Color = accentColor,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	elseif style == "Floor" or style == "Roof" then
		makePart({
			Name = "Slab",
			Size = Vector3.new(sx, sy, sz),
			CFrame = baseCFrame * CFrame.new(0, sy / 2, 0),
			Color = primaryColor,
			Material = if style == "Floor" then Enum.Material.Marble else Enum.Material.SmoothPlastic,
			Parent = model,
		})
		if style == "Roof" then
			makePart({
				Name = "Trim",
				Size = Vector3.new(sx + 0.2, 0.2, sz + 0.2),
				CFrame = baseCFrame * CFrame.new(0, sy - 0.1, 0),
				Color = accentColor,
				Parent = model,
			})
		end
	elseif style == "Light" then
		makePart({
			Name = "Base",
			Size = Vector3.new(1.6, 0.8, 1.6),
			CFrame = baseCFrame * CFrame.new(0, 0.4, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "Pole",
			Size = Vector3.new(0.5, sy - 2, 0.5),
			CFrame = baseCFrame * CFrame.new(0, (sy - 2) / 2 + 0.8, 0),
			Color = primaryColor,
			Material = Enum.Material.Metal,
			Parent = model,
		})
		local lamp = makePart({
			Name = "Lantern",
			Size = Vector3.new(1.4, 1.4, 1.4),
			CFrame = baseCFrame * CFrame.new(0, sy - 0.7, 0),
			Color = accentColor,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		local pointLight = Instance.new("PointLight")
		pointLight.Color = accentColor
		pointLight.Brightness = 1.6
		pointLight.Range = 28
		pointLight.Parent = lamp
	elseif style == "Landscape" then
		if sy >= 6 then
			-- Planter tree
			makePart({
				Name = "Planter",
				Size = Vector3.new(sx * 0.85, 2, sz * 0.85),
				CFrame = baseCFrame * CFrame.new(0, 1, 0),
				Color = accentColor,
				Parent = model,
			})
			makePart({
				Name = "Trunk",
				Size = Vector3.new(0.8, 3.5, 0.8),
				CFrame = baseCFrame * CFrame.new(0, 3.5, 0),
				Color = Color3.fromRGB(101, 67, 33),
				Material = Enum.Material.Wood,
				Parent = model,
			})
			local foliage = makePart({
				Name = "Canopy",
				Size = Vector3.new(sx, 4.2, sz),
				CFrame = baseCFrame * CFrame.new(0, sy - 2.1, 0),
				Color = primaryColor,
				Material = Enum.Material.Grass,
				Parent = model,
			})
			foliage.Shape = Enum.PartType.Ball
		else
			-- Hedge border
			makePart({
				Name = "Curb",
				Size = Vector3.new(sx, 0.5, sz),
				CFrame = baseCFrame * CFrame.new(0, 0.25, 0),
				Color = accentColor,
				Parent = model,
			})
			makePart({
				Name = "Hedge",
				Size = Vector3.new(sx - 0.2, sy - 0.5, sz - 0.2),
				CFrame = baseCFrame * CFrame.new(0, 0.5 + (sy - 0.5) / 2, 0),
				Color = primaryColor,
				Material = Enum.Material.Grass,
				Parent = model,
			})
		end
	elseif style == "Road" then
		makePart({
			Name = "Asphalt",
			Size = Vector3.new(sx, sy, sz),
			CFrame = baseCFrame * CFrame.new(0, sy / 2, 0),
			Color = primaryColor,
			Material = Enum.Material.Asphalt,
			Parent = model,
		})
		makePart({
			Name = "Stripe",
			Size = Vector3.new(0.6, 0.05, sz * 0.55),
			CFrame = baseCFrame * CFrame.new(0, sy + 0.03, 0),
			Color = accentColor,
			CanCollide = false,
			Parent = model,
		})
	elseif style == "Sign" then
		local pylon = makePart({
			Name = "Pylon",
			Size = Vector3.new(sx, sy, sz),
			CFrame = baseCFrame * CFrame.new(0, sy / 2, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "GoldStrip",
			Size = Vector3.new(sx + 0.15, 0.4, sz + 0.15),
			CFrame = baseCFrame * CFrame.new(0, sy - 0.6, 0),
			Color = accentColor,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = Enum.NormalId.Front
		sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sgui.PixelsPerStud = 30
		sgui.Parent = pylon

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = "BILLIONAIRE\nEMPIRE"
		lbl.TextColor3 = accentColor
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.Parent = sgui
	else
		-- Furniture / generic stylized block
		makePart({
			Name = "Base",
			Size = Vector3.new(sx, sy * 0.78, sz),
			CFrame = baseCFrame * CFrame.new(0, (sy * 0.78) / 2, 0),
			Color = primaryColor,
			Parent = model,
		})
		makePart({
			Name = "TopSurface",
			Size = Vector3.new(sx + 0.2, sy * 0.22, sz + 0.2),
			CFrame = baseCFrame * CFrame.new(0, sy * 0.78 + (sy * 0.22) / 2, 0),
			Color = accentColor,
			Parent = model,
		})
	end

	return model
end

--[[
	Builds a playable 3D Business building on the player's plot, complete with
	modern architectural shell, glowing branding, and live level/income billboard.
]]
function StructureBuilder.BuildBusinessModel(
	def: BusinessDef,
	level: number,
	plotOrigin: Vector3,
	ownerName: string,
	revenuePerSec: number
): Model
	local model = Instance.new("Model")
	model.Name = "Business_" .. def.Id
	model:SetAttribute("BusinessId", def.Id)
	model:SetAttribute("BusinessLevel", level)

	local offsetX = def.SlotOffset[1]
	local offsetZ = def.SlotOffset[2]
	local basePos = plotOrigin + Vector3.new(offsetX, 0, offsetZ)
	local baseCF = CFrame.new(basePos)

	local fx, fz = def.FootprintX, def.FootprintZ
	local height = if def.Id == "neighborhood_minimart" then 14 else 11
	local navy = Color3.fromRGB(18, 28, 48)
	local white = Color3.fromRGB(248, 250, 252)
	local accent = rgb(def.AccentColor)
	local gold = Color3.fromRGB(245, 185, 66)

	-- Foundation pad
	local pad = makePart({
		Name = "Foundation",
		Size = Vector3.new(fx, 0.8, fz),
		CFrame = baseCF * CFrame.new(0, 0.4, 0),
		Color = Color3.fromRGB(226, 232, 240),
		Material = Enum.Material.Marble,
		Parent = model,
	})
	model.PrimaryPart = pad

	-- Back & side walls
	makePart({
		Name = "BackWall",
		Size = Vector3.new(fx - 1, height, 1),
		CFrame = baseCF * CFrame.new(0, 0.8 + height / 2, -fz / 2 + 0.8),
		Color = navy,
		Parent = model,
	})
	makePart({
		Name = "LeftWall",
		Size = Vector3.new(1, height, fz - 2),
		CFrame = baseCF * CFrame.new(-fx / 2 + 0.8, 0.8 + height / 2, 0),
		Color = white,
		Parent = model,
	})
	makePart({
		Name = "RightWall",
		Size = Vector3.new(1, height, fz - 2),
		CFrame = baseCF * CFrame.new(fx / 2 - 0.8, 0.8 + height / 2, 0),
		Color = white,
		Parent = model,
	})

	-- Front glass storefront & service counter
	makePart({
		Name = "FrontCounter",
		Size = Vector3.new(fx - 3, 3.6, 1.4),
		CFrame = baseCF * CFrame.new(0, 0.8 + 1.8, fz / 2 - 1.5),
		Color = navy,
		Parent = model,
	})
	makePart({
		Name = "CounterTop",
		Size = Vector3.new(fx - 2.6, 0.35, 1.8),
		CFrame = baseCF * CFrame.new(0, 0.8 + 3.7, fz / 2 - 1.5),
		Color = gold,
		Parent = model,
	})
	makePart({
		Name = "GlassWindow",
		Size = Vector3.new(fx - 3, height - 4.5, 0.4),
		CFrame = baseCF * CFrame.new(0, 0.8 + 3.8 + (height - 4.5) / 2, fz / 2 - 1.5),
		Color = Color3.fromRGB(56, 189, 248),
		Material = Enum.Material.Glass,
		Transparency = 0.55,
		CanCollide = false,
		Parent = model,
	})

	-- Roof & glowing neon fascia
	local roof = makePart({
		Name = "Roof",
		Size = Vector3.new(fx + 1.2, 1.2, fz + 1.2),
		CFrame = baseCF * CFrame.new(0, 0.8 + height + 0.6, 0),
		Color = navy,
		Parent = model,
	})
	makePart({
		Name = "NeonFascia",
		Size = Vector3.new(fx + 1.4, 0.45, fz + 1.4),
		CFrame = baseCF * CFrame.new(0, 0.8 + height + 0.1, 0),
		Color = if level >= 5 then gold else accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})

	-- Interior ambient light
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(248, 250, 252)
	light.Brightness = 1.4
	light.Range = 24
	light.Parent = roof

	-- Overhead BillboardGui showing Business Name, Level, and Revenue/sec
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BusinessSign"
	billboard.Size = UDim2.fromOffset(220, 74)
	billboard.StudsOffset = Vector3.new(0, 4.5, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 120
	billboard.Parent = roof

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
	bg.BackgroundTransparency = 0.12
	bg.BorderSizePixel = 0
	bg.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = if level >= 5 then gold else accent
	stroke.Thickness = 2
	stroke.Parent = bg

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -12, 0, 26)
	title.Position = UDim2.fromOffset(6, 4)
	title.BackgroundTransparency = 1
	title.Text = string.format("%s  •  Lv.%d", def.Name, level)
	title.TextColor3 = white
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = bg

	local incomeLbl = Instance.new("TextLabel")
	incomeLbl.Size = UDim2.new(1, -12, 0, 20)
	incomeLbl.Position = UDim2.fromOffset(6, 30)
	incomeLbl.BackgroundTransparency = 1
	incomeLbl.Text = Formatters.CurrencyPerSec(revenuePerSec) .. " Revenue"
	incomeLbl.TextColor3 = Color3.fromRGB(16, 185, 129)
	incomeLbl.Font = Enum.Font.GothamSemibold
	incomeLbl.TextSize = 13
	incomeLbl.Parent = bg

	local ownerLbl = Instance.new("TextLabel")
	ownerLbl.Size = UDim2.new(1, -12, 0, 16)
	ownerLbl.Position = UDim2.fromOffset(6, 52)
	ownerLbl.BackgroundTransparency = 1
	ownerLbl.Text = ownerName .. "'s Empire"
	ownerLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	ownerLbl.Font = Enum.Font.Gotham
	ownerLbl.TextSize = 11
	ownerLbl.Parent = bg

	return model
end

return StructureBuilder
