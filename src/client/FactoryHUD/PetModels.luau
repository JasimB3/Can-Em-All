--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.FactoryShared.PetCatalog)
local Models = {}

local function part(model: Model, size: Vector3, position: Vector3, color: Color3, shape: Enum.PartType, metal: boolean?): Part
	local item = Instance.new("Part")
	item.Size, item.Position, item.Color, item.Shape = size, position, color, shape
	item.Material = if metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Parent = model
	return item
end

function Models.pet(tier: number, rarity: number, level: number, silhouette: boolean?): Model
	local model = Instance.new("Model")
	local ink = Color3.fromRGB(28, 39, 53)
	local flair = if silhouette then ink else Catalog.Rarities[rarity].color
	local baseColor = Catalog.bodyColor(tier) or Catalog.Rarities[Catalog.specialty(tier)].color
	local color = if silhouette then ink else baseColor:Lerp(flair, 0.34)
	local width = 1.45 + (tier % 3) * 0.18
	local height = 1.25 + (rarity % 3) * 0.13
	local source = ReplicatedStorage:FindFirstChild("FactoryPetBody")
	local body: BasePart
	if source and source:IsA("MeshPart") then
		local imported = source:Clone()
		imported.Size = Vector3.new(1.48, height, width)
		imported.CFrame = CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.pi / 2, 0)
		imported.Color = color
		imported.Material = if rarity >= 5 then Enum.Material.Metal else Enum.Material.SmoothPlastic
		imported.Anchored, imported.CanCollide, imported.CanTouch, imported.CanQuery = true, false, false, false
		imported.CastShadow, imported.Transparency, imported.Parent = false, 0, model
		body = imported
	else
		body = part(model, Vector3.new(width, height, 1.48), Vector3.yAxis * height / 2, color, Enum.PartType.Ball, rarity >= 5)
	end
	model.PrimaryPart = body
	body.PivotOffset = body.CFrame.Rotation:Inverse()
	if not silhouette then
		for _, side in { -1, 1 } do
			part(model, Vector3.new(0.18, 0.23, 0.12), Vector3.new(side * 0.26, height * 0.62, -0.69), ink, Enum.PartType.Ball)
		end
	end
	if rarity == 2 or rarity == 3 then
		part(model, Vector3.new(0.28, 0.56, 0.27), Vector3.new(0, height + 0.10, 0), flair, Enum.PartType.Block).Orientation = Vector3.new(18, 0, 25)
	elseif rarity >= 4 then
		for _, side in { -1, 1 } do
			local wing = part(model, Vector3.new(0.85, 0.48, 0.20), Vector3.new(side * 0.79, 0.7, 0.22), flair, Enum.PartType.Ball, rarity >= 5)
			wing.Orientation = Vector3.new(18, 0, side * 24)
		end
		if rarity >= 5 then
			local crown = part(model, Vector3.new(0.18, 0.80, 0.80), Vector3.new(0, height + 0.06, 0), flair, Enum.PartType.Cylinder, true)
			crown.Orientation = Vector3.new(0, 0, 90)
			for x = -1, 1 do
				part(model, Vector3.new(0.19, 0.32, 0.19), Vector3.new(x * 0.27, height + 0.25, -0.12), flair, Enum.PartType.Ball, true)
			end
		end
		if rarity == 6 then
			for _, side in { -1, 1 } do
				part(model, Vector3.one * 0.26, Vector3.new(side * 1.26, 1.21, 0.14), flair, Enum.PartType.Block, true).Orientation = Vector3.new(45, 0, 45)
			end
		end
	end
	for index = 1, level do
		local angle = index * math.pi * 2 / 3
		part(model, Vector3.one * (0.18 + index * 0.05),
			Vector3.new(math.sin(angle) * 0.63, height + 0.37, math.cos(angle) * 0.63), flair, Enum.PartType.Block, true).Orientation = Vector3.new(45, 20, 45)
	end
	return model
end

function Models.crate(): Model
	local model = Instance.new("Model")
	local blue, cream = Color3.fromRGB(39, 76, 102), Color3.fromRGB(244, 215, 157)
	part(model, Vector3.new(1.8, 1.11, 1.18), Vector3.new(0, 0.54, 0), blue, Enum.PartType.Block)
	part(model, Vector3.new(1.88, 0.25, 1.25), Vector3.new(0, 1.17, 0), blue, Enum.PartType.Block).Name = "Lid"
	for _, x in { -0.60, 0.60 } do
		part(model, Vector3.new(0.15, 1.27, 1.24), Vector3.new(x, 0.64, 0), cream, Enum.PartType.Block, true)
	end
	part(model, Vector3.new(0.29, 0.27, 0.10), Vector3.new(0, 0.88, -0.61), cream, Enum.PartType.Block, true)
	return model
end

function Models.preview(parent: Instance, model: Model): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Size, viewport.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	viewport.Ambient, viewport.LightColor = Color3.fromRGB(176, 187, 217), Color3.fromRGB(255, 231, 184)
	viewport.LightDirection, viewport.Parent = Vector3.new(0.5, -1, -0.8), parent
	model.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	camera.CFrame = CFrame.lookAt(Vector3.new(2.0, 1.8, -3.75), Vector3.new(0, 0.83, 0))
	camera.Parent, viewport.CurrentCamera = viewport, camera
	return viewport
end

return Models
