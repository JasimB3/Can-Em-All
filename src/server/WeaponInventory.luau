--!strict

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Weapons = require(Shared.WeaponCatalog)
local Upgrades = require(script.Parent.UpgradeService)
local ServerStorage = game:GetService("ServerStorage")
local SourcedVisuals = require(script.Parent.SourcedVisuals)

local Inventory = {}
local templates: { [string]: Tool } = {}
-- Rotate every sourced gun from its last shipped hand orientation.
local reverseGun = CFrame.Angles(0, math.pi, 0)
-- Centers of the firing outlets measured in the exported meshes, divided by
-- their dimensions. Coordinates are in Roblox mesh space, before tool rotation.
local muzzleFromCenter: { [string]: Vector3 } = {
	shotgun = Vector3.new(0, 0.326, -0.5),
	machine_gun = Vector3.new(0.001, 0.346, 0.5),
	rocket_launcher = Vector3.new(0, 0.14, -0.5),
	laser_cannon = Vector3.new(0, -0.132, 0.5),
}

local function addMuzzle(barrel: BasePart, position: Vector3)
	local existing = barrel:FindFirstChild("Muzzle")
	if existing and existing:IsA("Attachment") then return end
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	local reference = barrel:FindFirstChild("MuzzleReference")
	muzzle.Position = if reference and reference:IsA("Attachment") then reference.Position else position
	muzzle.Parent = barrel
end

local function addPistolMuzzle(visual: Model)
	local slide = visual:FindFirstChild("Slide", true)
	local front = visual:FindFirstChild("FrontSight", true)
	local rear = visual:FindFirstChild("RearSight", true)
	if not slide or not slide:IsA("BasePart") or not front or not front:IsA("BasePart")
		or not rear or not rear:IsA("BasePart") then return end
	-- The pistol has a closed stylized slide. Use its front face center, with
	-- the sight positions identifying the front independently of importer axes.
	local direction = slide.CFrame:VectorToObjectSpace(front.Position - rear.Position)
	local axis = if math.abs(direction.X) > math.abs(direction.Z) then Vector3.xAxis else Vector3.zAxis
	if math.abs(direction.Y) > math.abs(direction:Dot(axis)) then axis = Vector3.yAxis end
	addMuzzle(slide, axis * math.sign(direction:Dot(axis)) * slide.Size / 2)
end
local sourcedWeapons: { [string]: { name: string, size: Vector3, offset: CFrame, color: Color3 } } = {
	shotgun = {
		name = "SourcedShotgun",
		size = Vector3.new(0.30, 0.57, 1.85),
		offset = CFrame.new(0, 0.29, -0.46) * reverseGun,
		color = Color3.fromRGB(128, 86, 61),
	},
	machine_gun = {
		name = "SourcedMachineGun",
		size = Vector3.new(0.28, 0.58, 2),
		offset = CFrame.new(0, 0.29, -0.43) * reverseGun,
		color = Color3.fromRGB(74, 119, 80),
	},
	rocket_launcher = {
		name = "SourcedRocketLauncher",
		size = Vector3.new(0.47, 0.69, 1.96),
		offset = CFrame.new(0, 0.34, -0.47),
		color = Color3.fromRGB(207, 117, 53),
	},
	laser_cannon = {
		name = "SourcedLaserCannon",
		size = Vector3.new(0.43, 0.66, 2.05),
		offset = CFrame.new(0, 0.33, -0.49) * reverseGun,
		color = Color3.fromRGB(43, 144, 187),
	},
}

local function makePart(name: string, size: Vector3, color: Color3, position: Vector3): Part
	local item = Instance.new("Part")
	item.Name, item.Size, item.Color, item.Position = name, size, color, position
	item.CanCollide, item.CanTouch, item.CanQuery, item.Massless = false, false, false, true
	return item
end

local function makeTemplate(id: string, weapon: Weapons.Weapon): Tool
	local tool = Instance.new("Tool")
	tool.Name = weapon.name
	tool.ToolTip = if weapon.automatic then "Hold to fire" elseif weapon.mode == "Melee" then "Click to swing" else "Click to fire"
	tool.CanBeDropped = false
	tool:SetAttribute("WeaponId", id)

	local size = assert(weapon.barrel)
	local handle = makePart("Handle", Vector3.new(0.34, 0.74, 0.34), Color3.fromRGB(48, 55, 69), Vector3.zero)
	handle.Parent = tool
	local sourced = sourcedWeapons[id]
	local imported = sourced and SourcedVisuals.attachTool(sourced.name, handle, sourced.size, sourced.offset, sourced.color)
	if imported then
		addMuzzle(imported, imported.Size * muzzleFromCenter[id])
		handle.Transparency = 1
		return tool
	end
	if id == "metal_bat" and SourcedVisuals.attach("SourcedMetalBat", handle,
		Vector3.new(0.23, 2.4, 0.23), CFrame.new(0, 0.82, 0),
		Color3.fromRGB(170, 193, 209), Enum.Material.Metal) then
		handle.Transparency = 1
		return tool
	end
	if id == "pistol" then
		local folder = ServerStorage:FindFirstChild("ManualAssets")
		local source = folder and folder:FindFirstChild("Stylized_Pistol")
		if source and source:IsA("Model") then
			local visual = source:Clone()
			local _, bounds = visual:GetBoundingBox()
			local length = math.max(bounds.X, bounds.Y, bounds.Z)
			if length > 0 then visual:ScaleTo(visual:GetScale() * 1.35 / length) end
			visual:PivotTo(handle.CFrame)
			for _, part in visual:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, false, true
					local name = string.lower(part.Name)
					part.Color = if string.find(name, "slidegroove") or string.find(name, "sight") or string.find(name, "trigger") and not string.find(name, "guard") then Color3.fromRGB(30, 30, 30) elseif string.find(name, "slide") or string.find(name, "texture") then Color3.fromRGB(180, 145, 107) else Color3.fromRGB(139, 111, 79)
					part.Material = Enum.Material.SmoothPlastic
					local weld = Instance.new("WeldConstraint")
					weld.Part0, weld.Part1, weld.Parent = handle, part, part
				end
			end
			addPistolMuzzle(visual)
			visual.Parent = tool
			handle.Transparency = 1
			return tool
		end
	end
	if id == "wood_bat" then
		local folder = ServerStorage:FindFirstChild("ManualAssets")
		local source = folder and folder:FindFirstChild("Wooden_Bat")
		if source and source:IsA("Model") then
			local visual = source:Clone()
			-- Normalize imported scale, which can vary with Studio's FBX unit setting.
			local _, bounds = visual:GetBoundingBox()
			local length = math.max(bounds.X, bounds.Y, bounds.Z)
			if length > 0 then
				visual:ScaleTo(visual:GetScale() * 2.4 / length)
			end
			visual:PivotTo(handle.CFrame * CFrame.new(0, -0.55, 0))
			for _, part in visual:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, false, true
					local weld = Instance.new("WeldConstraint")
					weld.Part0, weld.Part1, weld.Parent = handle, part, part
				end
			end
			visual.Parent = tool
			handle.Transparency = 1
			return tool
		end
		warn("[WoodenBat] Import Wooden_Bat into ServerStorage.ManualAssets to use the custom model.")
	end
	local melee = weapon.mode == "Melee"
	local offset = if melee then Vector3.new(0, size.Y / 2 + 0.18, 0)
		else Vector3.new(0, 0.5, -size.Z / 2 + 0.18)
	local body = makePart("Body", size, weapon.color, offset)
	body.Material = if id == "wood_bat" then Enum.Material.Wood else Enum.Material.SmoothPlastic
	body.Parent = handle
	if not melee then addMuzzle(body, Vector3.new(0, 0, -body.Size.Z / 2)) end
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = handle, body
	joint.Parent = body
	return tool
end

local function hasWeapon(container: Instance?, id: string): boolean
	if container then
		for _, item in container:GetChildren() do
			if item:IsA("Tool") and item:GetAttribute("WeaponId") == id then
				return true
			end
		end
	end
	return false
end

function Inventory.grant(player: Player, id: string)
	local template = templates[id]
	local backpack = player:FindFirstChildOfClass("Backpack")
	if template and backpack and Upgrades.canUseWeapon(player, id)
		and not hasWeapon(backpack, id) and not hasWeapon(player.Character, id) then
		template:Clone().Parent = backpack
	end
end

function Inventory.grantOwned(player: Player)
	for _, id in Weapons.Order do
		Inventory.grant(player, id)
	end
end

function Inventory.start()
	for id, weapon in Weapons.ById do
		if not weapon.starter then
			templates[id] = makeTemplate(id, weapon)
		end
	end

	local function watch(player: Player)
		local function grantOwned()
			Inventory.grantOwned(player)
		end
		player.CharacterAdded:Connect(function()
			task.defer(grantOwned)
		end)
		player.ChildAdded:Connect(function(child)
			if child:IsA("Backpack") then
				task.defer(grantOwned)
			end
		end)
		grantOwned()
	end

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Inventory
