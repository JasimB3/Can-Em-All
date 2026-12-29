--!strict

local CollectionService = game:GetService("CollectionService")
local Journey = require(script.Parent.ProgressionService)
local CollectionIndex = require(script.Parent.CollectionIndex)
local Product = require(game:GetService("ReplicatedStorage").FactoryShared.ProductVariants)
local SourcedVisuals = require(script.Parent.SourcedVisuals)
local Presentation = require(game:GetService("ReplicatedStorage").FactoryShared.PresentationAssets)

local Workspace = game:GetService("Workspace")
local Arena = require(script.Parent.Config.Arena)
local Plot = require(game:GetService("ReplicatedStorage").FactoryShared.PlotConfig)
local Config = require(script.Parent.Config.Factory)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)
local Stats = require(script.Parent.ProductionStats)
local Profiles = require(script.Parent.ProfileService)
local Access = require(script.Parent.PlotAccess)

local StudioConveyorPreview = require(script.Parent.StudioConveyorPreview)
local StudioPackagerPreview = require(script.Parent.StudioPackagerPreview)

local Variants = require(script.Parent.ResourceVariants)

type Batch = { owner: Player, units: number, variants: Variants.Counts }
type Can = { owner: Player, part: Part, distance: number, variant: string }

local Line = {}
Line.__index = Line

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3,
	color: Color3, solid: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function createPackager(model: Model, floor: Vector3)
	-- A lightweight placeholder packager built from anchored primitives.  It is
	-- deliberately separate from the processor collider so the visual can later
	-- be replaced by a mesh without changing deposits or production.
	local h = Config.PackagerFrameHeight
	local hopperCenter = floor + Vector3.new(0, h - Config.HopperSize.Y / 2, 0)
	local topX, topZ = Config.HopperSize.X, Config.HopperSize.Z
	local bottomX, bottomZ = topX * 0.56, topZ * 0.48
	local wallHeight = Config.HopperSize.Y
	local wallThickness = Config.PackagerPanelThickness
	local slopeX = math.atan(((topX - bottomX) / 2) / wallHeight)
	local slopeZ = math.atan(((topZ - bottomZ) / 2) / wallHeight)
	local function hopperWall(name: string, size: Vector3, position: Vector3, angle: number): Part
		local wall = makePart(model, name, size, position, Config.HopperColor, true)
		wall.Material = Enum.Material.WoodPlanks
		wall.CFrame = CFrame.new(position) * CFrame.Angles(angle, 0, 0)
		return wall
	end
	local front = hopperWall("HopperFrontPanel", Vector3.new(topX, wallHeight, wallThickness),
		floor + Vector3.new(0, h - wallHeight / 2, -(topZ + bottomZ) / 4), -slopeZ)
	local back = hopperWall("HopperBackPanel", Vector3.new(topX, wallHeight, wallThickness),
		floor + Vector3.new(0, h - wallHeight / 2, (topZ + bottomZ) / 4), slopeZ)
	local left = makePart(model, "HopperLeftPanel", Vector3.new(wallThickness, wallHeight, topZ),
		floor + Vector3.new(-(topX + bottomX) / 4, h - wallHeight / 2, 0), Config.HopperColor, true)
	left.Material = Enum.Material.WoodPlanks
	left.CFrame = CFrame.new(left.Position) * CFrame.Angles(0, 0, slopeX)
	local right = makePart(model, "HopperRightPanel", Vector3.new(wallThickness, wallHeight, topZ),
		floor + Vector3.new((topX + bottomX) / 4, h - wallHeight / 2, 0), Config.HopperColor, true)
	right.Material = Enum.Material.WoodPlanks
	right.CFrame = CFrame.new(right.Position) * CFrame.Angles(0, 0, -slopeX)
	-- Structural trim and panel seams make the hopper read as one fabricated
	-- machine instead of a floating box.
	local trimY = hopperCenter.Y - Config.HopperSize.Y / 2 + 0.18
	makePart(model, "HopperLowerTrim", Vector3.new(bottomX + 0.35, 0.22, 0.28),
		floor + Vector3.new(0, trimY, -bottomZ / 2 - 0.04), Config.FrameColor, true)
	makePart(model, "HopperSideTrim", Vector3.new(0.28, 1.9, Config.HopperSize.Z + 0.2),
		floor + Vector3.new(-Config.HopperSize.X / 2 - 0.02, hopperCenter.Y, 0), Config.FrameColor, true)
	makePart(model, "HopperSideTrim", Vector3.new(0.28, 1.9, Config.HopperSize.Z + 0.2),
		floor + Vector3.new(Config.HopperSize.X / 2 + 0.02, hopperCenter.Y, 0), Config.FrameColor, true)
	for _, x in {-Config.HopperSize.X / 2 + 0.65, Config.HopperSize.X / 2 - 0.65} do
		for _, y in {hopperCenter.Y - 0.62, hopperCenter.Y + 0.62} do
			local bolt = makePart(model, "HopperBolt", Vector3.new(0.16, 0.16, 0.08),
				floor + Vector3.new(x, y, -topZ / 2 - 0.16), Config.MotorColor, false)
			bolt.Shape = Enum.PartType.Cylinder
			bolt.CFrame = bolt.CFrame * CFrame.Angles(math.pi / 2, 0, 0)
		end
	end
	-- Open-top rim makes the input direction obvious while retaining a simple
	-- collision volume for now.
	local rimY = hopperCenter.Y + Config.HopperSize.Y / 2 + 0.12
	local rimT = Config.PackagerPanelThickness
	makePart(model, "HopperRimFront", Vector3.new(Config.HopperSize.X, rimT, rimT),
		floor + Vector3.new(0, rimY, -Config.HopperSize.Z / 2), Config.FrameColor, true)
	makePart(model, "HopperRimBack", Vector3.new(Config.HopperSize.X, rimT, rimT),
		floor + Vector3.new(0, rimY, Config.HopperSize.Z / 2), Config.FrameColor, true)
	makePart(model, "HopperRimLeft", Vector3.new(rimT, rimT, Config.HopperSize.Z),
		floor + Vector3.new(-Config.HopperSize.X / 2, rimY, 0), Config.FrameColor, true)
	makePart(model, "HopperRimRight", Vector3.new(rimT, rimT, Config.HopperSize.Z),
		floor + Vector3.new(Config.HopperSize.X / 2, rimY, 0), Config.FrameColor, true)

	local legT = Config.PackagerLegThickness
	for _, x in {-Config.HopperSize.X / 2 + 0.45, Config.HopperSize.X / 2 - 0.45} do
		for _, z in {-Config.HopperSize.Z / 2 + 0.45, Config.HopperSize.Z / 2 - 0.45} do
			makePart(model, "HopperLeg", Vector3.new(legT, h - Config.MachineSize.Y, legT),
				floor + Vector3.new(x, (h - Config.MachineSize.Y) / 2 + Config.MachineSize.Y, z),
				Config.FrameColor, true)
		end
	end

	local chuteX = floor.X + Config.MachineSize.X / 2 + Config.PackagerChuteLength / 2
	local chute = makePart(model, "PackagerChute", Vector3.new(Config.PackagerChuteLength, 0.35, 2.4),
		Vector3.new(chuteX, floor.Y + Config.ConveyorSize.Y + 0.55, floor.Z), Config.ChuteColor, true)
	chute.Material = Enum.Material.Metal
	local throat = makePart(model, "PackagerThroat", Vector3.new(1.3, 0.55, 2.0),
		floor + Vector3.new(Config.MachineSize.X / 2 + 0.35, Config.ConveyorSize.Y + 0.75, 0),
		Config.ChuteColor, true)
	throat.Material = Enum.Material.Metal
	local motor = makePart(model, "PackagerMotor", Vector3.new(1.4, 1.4, 1.4),
		Vector3.new(floor.X + Config.MachineSize.X / 2 + 0.55, floor.Y + 1.0, floor.Z - 2.9),
		Config.MotorColor, true)
	motor.Shape = Enum.PartType.Cylinder
	motor.CFrame = motor.CFrame * CFrame.Angles(0, 0, math.pi / 2)
	motor.Material = Enum.Material.Metal
	-- Visual panels should never interfere with deposit raycasts or tool queries.
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "Processor" and child.Name ~= "Conveyor" then
			child.CanQuery = false
		end
	end
end

local function depositBlocker(player: Player, position: Vector3, center: Vector3): string?
	local character = player.Character
	if not character or not character:IsDescendantOf(Workspace) then
		return "You need a character to deposit."
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart")
		or not head or not head:IsA("BasePart") then
		return "You need a living character to deposit."
	end
	if not Access.contains(center, root.Position)
		or not ((position - root.Position).Magnitude <= Upgrades.stat(player, "DepositRange")) then
		return "Move closer to the blue processor intake."
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = Plot.QueryGroup
	if Workspace:Raycast(head.Position, position - head.Position, params) then
		return "Stand in front of the blue processor intake."
	end
	return nil
end

local function createLine(parent: Instance, floor: Vector3, owner: Player, automatic: boolean)
	local model = Instance.new("Model")
	model.Name = if automatic then "AutomaticProcessingLine" else "ProcessingLine"
	model.Parent = parent

	local machine = makePart(model, "ProcessorHitbox", Config.MachineSize,
		floor + Vector3.new(0, Config.MachineSize.Y / 2, 0), Config.MachineColor, true)
	-- The legacy processor body remains as an invisible collision/placement volume.
	machine.Transparency = 1
	machine.CanQuery = false
	if not StudioPackagerPreview.attach(model, floor) then
		createPackager(model, floor)
	end

	local inlet = floor + Vector3.new(Config.MachineSize.X / 2, Config.ConveyorSize.Y, 0)
	local length = Config.ConveyorSize.X
	local belt = makePart(model, "Conveyor", Config.ConveyorSize,
		inlet + Vector3.new(length / 2, -Config.ConveyorSize.Y / 2, 0), Color3.fromRGB(35, 39, 47), true)
	StudioConveyorPreview.attach(belt)
	CollectionService:AddTag(belt, "FactoryBelt")

	local saleDistance = length + Config.SellZoneSize.X / 2
	local sellZone = makePart(model, "SellingZone", Config.SellZoneSize,
		floor + Vector3.new(Config.MachineSize.X / 2 + saleDistance, Config.SellZoneSize.Y / 2, 0),
		Color3.fromRGB(76, 188, 111), false)
	SourcedVisuals.replace("SourcedFloorTile", sellZone, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		local position = sellZone.Position + Vector3.new(0, 0.38, side * (sellZone.Size.Z / 2 - 0.28))
		makePart(model, "SaleScannerGuide", Vector3.new(sellZone.Size.X, 0.72, 0.48),
			position, Config.FrameColor, false)
		local strip = makePart(model, "SaleScannerStrip", Vector3.new(sellZone.Size.X * 0.75, 0.08, 0.22),
			position + Vector3.yAxis * 0.38, Color3.fromRGB(94, 215, 234), false)
		strip.Material = Enum.Material.Neon
	end

	local press = makePart(model, "PressRam", Vector3.new(0.48, 0.65, 2.1),
		inlet + Vector3.new(0.25, 2, 0), Config.FrameColor, false)
	local lamp = makePart(model, "StatusLamp", Vector3.new(0.45, 0.45, 0.18),
		floor + Vector3.new(1.6, 2.7, 2.85), Config.MotorColor, false)
	lamp.Material = Enum.Material.Neon
	CollectionService:AddTag(press, "FactoryPressRam")
	local self = setmetatable({
		belt = belt, press = press, lamp = lamp,
		model = model,
		sellZone = sellZone,
		processor = machine,
		owner = owner, automatic = automatic,
		deposit = nil :: BasePart?, center = floor, nextDeposit = 0,
		inlet = inlet,
		beltLength = length,
		saleDistance = saleDistance,
		queue = {} :: { Batch },
		pending = 0,
		progress = 0,
		spacingRemaining = 0,
		cans = {} :: { Can },
		moveParts = {} :: { BasePart },
		moveFrames = {} :: { CFrame },
	}, Line)
	model:SetAttribute("QueuedResources", 0)

	return self
end

export type Service = typeof(createLine(nil :: any, Vector3.zero, nil :: any, false))

function Line.newAutomatic(parent: Instance, floor: Vector3, owner: Player): Service
	return createLine(parent, floor, owner, true)
end

function Line.space(self: Service): number
	local owner = self.owner
	local cap = Upgrades.stat(owner, if self.automatic then "AutoQueueCapacity" else "QueueCapacity")
	return math.max(0, cap - self.pending)
end

function Line.enqueue(self: Service, player: Player, amount: number, counts: Variants.Counts?)
	assert(amount > 0 and amount <= self:space() and self.owner == player,
		"Invalid processing enqueue")
	local tail = self.queue[#self.queue]
	if tail and tail.owner == player then
		tail.units += amount
		Variants.merge(tail.variants, Variants.legacy(amount, counts))
	else
		table.insert(self.queue, { owner = player, units = amount, variants = Variants.legacy(amount, counts) })
	end
	self.pending += amount
	self.model:SetAttribute("QueuedResources", self.pending)
end

function Line.new(parent: Instance, center: Vector3, owner: Player, request: RemoteEvent): Service
	assert(Config.CansPerSecond > 0 and Config.ConveyorSpeed > 0 and Config.CanSpacing > 0,
		"Invalid processing or conveyor tuning")
	assert(Config.QueueCapacity > 0 and Config.QueueCapacity % 1 == 0, "Invalid processor capacity")
	assert(Config.MoneyPerCan >= 0 and Config.MoneyPerCan % 1 == 0, "Can value must be a nonnegative integer")
	assert(Config.DepositRange > 0 and Config.DepositCooldown > 0, "Invalid deposit tuning")

	local floor = center + Vector3.new(Config.MachineOffset.X, 0, Arena.Size.Y / 2 + Config.MachineOffset.Y)
	local self = createLine(parent, floor, owner, false)
	local model = self.model
	local deposit = makePart(model, "HopperDepositInteraction", Vector3.new(2.4, 1.2, 0.35),
		floor + Config.HopperDepositOffset, Color3.fromRGB(91, 209, 238), false)
	deposit.Transparency = 1
	deposit.CanQuery = false

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DepositResources"
	prompt.ActionText = "Deposit resources"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.ObjectText = "Packager hopper"
	prompt.MaxActivationDistance = Upgrades.maximum("DepositRange")
	prompt.RequiresLineOfSight = true
	prompt.Parent = deposit

	self.deposit = deposit
	self.center = center
	prompt.Triggered:Connect(function(player)
		self:depositResources(player, request)
	end)
	return self
end

function Line.depositResources(self: Service, player: Player, request: RemoteEvent)
	local deposit = self.deposit
	if player ~= self.owner or not deposit or not Profiles.active(player) then
		return
	end
	local now = os.clock()
	if now < self.nextDeposit then
		return
	end
	self.nextDeposit = now + Config.DepositCooldown

	local blocked = depositBlocker(player, deposit.Position, self.center)
	if blocked then
		request:FireClient(player, blocked)
		return
	end
	local room = self:space()
	if Economy.resources(player) <= 0 then
		request:FireClient(player, "Storage is empty. Vacuum a resource first.")
		return
	end
	if room <= 0 then
		request:FireClient(player, "The processor is full. Try again as it makes space.")
		return
	end

	local amount, counts = Economy.withdraw(player, room)
	self:enqueue(player, amount, counts)
	Journey.record(player, "deposit")
	request:FireClient(player, string.format("Deposited %d %s.", amount, if amount == 1 then "resource" else "resources"))
end

function Line.work(self: Service): number
	return self.pending + #self.cans
end

function Line.workVariants(self: Service): Variants.Counts
	local counts: Variants.Counts = {}
	for _, batch in self.queue do Variants.merge(counts, batch.variants) end
	for _, can in self.cans do Variants.credit(counts, can.variant, 1) end
	return counts
end

function Line.restore(self: Service, amount: number, counts: Variants.Counts?)
	if amount > 0 then
		assert(self.pending == 0 and #self.cans == 0, "Processing line already running")
		-- A saved belt can contain extra completed units beyond the queue limit.
		self.pending = amount
		self.queue[1] = { owner = self.owner, units = amount, variants = Variants.legacy(amount, counts) }
		self.model:SetAttribute("QueuedResources", amount)
	end
end

local upright = CFrame.Angles(0, 0, math.pi / 2)

local function canFrame(self: Service, distance: number): CFrame
	local drop = math.clamp((distance - self.beltLength) / (self.saleDistance - self.beltLength), 0, 1)
	local height = Config.CanSize.X / 2 + (Config.SellZoneSize.Y - Config.ConveyorSize.Y) * drop
	return CFrame.new(self.inlet + Vector3.new(distance, height, 0)) * upright
end

local statusColors = {
	Active = Color3.fromRGB(69, 209, 133),
	Idle = Color3.fromRGB(126, 141, 156),
	Full = Color3.fromRGB(255, 152, 66),
	Waiting = Color3.fromRGB(95, 174, 231),
}

function Line.update(self: Service, dt: number)
	local owner = self.owner
	local speed = Upgrades.stat(owner, if self.automatic then "AutoBeltSpeed" else "BeltSpeed")
	local running = self.pending > 0 or #self.cans > 0
	local status = if self:space() <= 0 then "Full" elseif running then "Active" elseif self.automatic then "Waiting" else "Idle"
	if self.lamp and self.model:GetAttribute("MachineStatus") ~= status then
		self.model:SetAttribute("MachineStatus", status)
		self.lamp.Color = statusColors[status]
	end
	if self.belt then
		local visualSpeed = if running then speed else 0
		if self.belt:GetAttribute("BeltSpeed") ~= visualSpeed then self.belt:SetAttribute("BeltSpeed", visualSpeed) end
	end
	local travel = speed * dt
	table.clear(self.moveParts)
	table.clear(self.moveFrames)
	for i = #self.cans, 1, -1 do
		local can = self.cans[i]
		can.distance += travel
		if can.distance >= self.saleDistance then
			local reward = Upgrades.stat(can.owner, "CanValue") * (1 + Upgrades.stat(can.owner, "SaleBonus") / 100)
			local multiplier = if Product.isShiny(can.variant) then Config.ShinySaleMultiplier else 1
			if not Journey.routeCan(can.owner, can.variant) then
				Economy.sell(can.owner, math.floor(reward * multiplier * Product.value(can.variant) * (1 + Journey.masteryBonus(can.owner)) + 0.5))
				Journey.record(can.owner, "sell")
			end
			local sound = Presentation.sound(self.sellZone, "Sale", 0.18)
			if sound then sound:Play() end
			Presentation.burst(self.sellZone, "SaleSprite", self.sellZone.Color)
			can.part:Destroy()
			table.remove(self.cans, i)
		else
			table.insert(self.moveParts, can.part)
			table.insert(self.moveFrames, canFrame(self, can.distance))
		end
	end

	if #self.moveParts > 0 then
		Workspace:BulkMoveTo(self.moveParts, self.moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	self.spacingRemaining = math.max(0, self.spacingRemaining - travel)
	local batch = self.queue[1]
	if not batch then
		return
	end

	local rate = Upgrades.stat(batch.owner, if self.automatic then "AutoProcessRate" else "ProcessRate")
	local isShiny = Product.isShiny(Variants.nextId(batch.variants))
	local bonus = if isShiny then Upgrades.stat(batch.owner, "ShinyProcess") / 100 else 0
	local work = rate * (1 + bonus) * dt
	self.progress = math.min(1 + work, self.progress + work)
	if self.progress < 1 or self.spacingRemaining > 0 then
		return
	end

	local can = Instance.new("Part")
	local variant = Variants.takeOne(batch.variants)
	can.Name = "Can"
	can:SetAttribute("ResourceVariant", variant)
	can:SetAttribute("Shiny", isShiny)
	can.Shape = Enum.PartType.Cylinder
	can.Size = Config.CanSize
	can.Color = Variants.color(variant)
	can.Material = Enum.Material.Metal
	can.CFrame = canFrame(self, 0)
	can.Anchored = true
	can.CanCollide = false
	can.CanQuery = false
	can.CanTouch = false
	can.CastShadow = false
	if SourcedVisuals.attachCan(can, upright:Inverse(), variant) then
		can.Transparency = 1
	end
	can.Parent = self.model
	table.insert(self.cans, { owner = batch.owner, part = can, distance = 0, variant = variant })
	if self.press then self.press:SetAttribute("CycleAt", Workspace:GetServerTimeNow()) end
	CollectionIndex.discover(batch.owner, "can_" .. variant)
	Journey.record(batch.owner, "can")
	if Product.isShiny(variant) then Journey.record(batch.owner, "shiny_can") end
	if Product.base(variant):match("^frozen_") then Journey.record(batch.owner, "frozen_can") end
	if self.automatic then Journey.record(batch.owner, "auto_can") end
	Stats.record(batch.owner, "CanRate", 1)
	local sound = Presentation.sound(self.processor, "Process", 0.15)
	if sound then sound:Play() end
	Presentation.burst(self.processor, "ProcessSprite", Config.CanColor)
	self.spacingRemaining = Config.CanSpacing
	self.progress = math.max(0, self.progress - 1)

	batch.units -= 1
	self.pending -= 1
	if batch.units == 0 then
		table.remove(self.queue, 1)
		self.progress = 0
	end
	self.model:SetAttribute("QueuedResources", self.pending)
end

return Line
