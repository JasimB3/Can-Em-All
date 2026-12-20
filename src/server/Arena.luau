--!strict

local SourcedVisuals = require(script.Parent.SourcedVisuals)
local Presentation = require(game:GetService("ReplicatedStorage").FactoryShared.PresentationAssets)

local Config = require(script.Parent.Config.Arena)

local Arena = {}

local function makePart(parent: Instance, name: string, size: Vector3,
	position: Vector3, color: Color3, collides: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Anchored = true
	part.CanCollide = collides
	part.CanTouch = false
	part.CanQuery = collides
	part.Parent = parent
	return part
end

function Arena.create(parent: Folder, center: Vector3, owner: Player): (Folder, Folder, SpawnLocation)
	local root = Instance.new("Folder")
	root.Name = "Factory_" .. owner.UserId
	root:SetAttribute("OwnerUserId", owner.UserId)
	local halfX, halfZ = Config.Size.X / 2, Config.Size.Y / 2
	local stripe = Config.BorderWidth
	local stripeY = 0.05
	local floor = makePart(root, "Floor",
		Vector3.new(Config.Size.X + 2 * Config.SideMargin, Config.FloorThickness,
			Config.Size.Y + Config.SideMargin + Config.EntranceDepth),
		center + Vector3.new(0, -Config.FloorThickness / 2,
			(Config.EntranceDepth - Config.SideMargin) / 2), Config.FloorColor, true)
	Presentation.floor(floor)

	for _, sign in { -1, 1 } do
		makePart(root, "Boundary", Vector3.new(Config.Size.X, stripeY, stripe),
			center + Vector3.new(0, stripeY / 2, sign * halfZ), Config.BorderColor, false)
		makePart(root, "Boundary", Vector3.new(stripe, stripeY, Config.Size.Y),
			center + Vector3.new(sign * halfX, stripeY / 2, 0), Config.BorderColor, false)
	end

	local cover = makePart(root, "Cover", Config.CoverSize,
		center + Vector3.new(Config.CoverOffset.X, Config.CoverSize.Y / 2,
			halfZ + Config.CoverSize.Z / 2 + Config.CoverOffset.Y), Config.CoverColor, true)
	SourcedVisuals.replace("SourcedCover", cover, Enum.Material.Concrete)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlayerSpawn"
	spawn.Size = Config.PlayerSpawnSize
	spawn.Position = center + Vector3.new(0, spawn.Size.Y / 2, halfZ + Config.PlayerSpawnOffset)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Anchored = true
	spawn.Color = Config.BorderColor
	spawn.Parent = root
	SourcedVisuals.replace("SourcedFloorTile", spawn, Enum.Material.Metal)

	local sign = Instance.new("BillboardGui")
	sign.Name = "OwnerLabel"
	sign.Size = UDim2.fromOffset(180, 28)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	sign.MaxDistance = 65
	sign.Parent = spawn
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.3
	title.TextScaled = true
	title.Text = owner.Name .. "'s factory"
	title.Parent = sign

	local creatures = Instance.new("Folder")
	creatures.Name = "Creatures"
	creatures.Parent = root
	root.Parent = parent
	return root, creatures, spawn
end

return Arena
