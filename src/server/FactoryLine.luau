--!strict

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Arena = require(script.Parent.Config.Arena)
local Config = require(script.Parent.Config.Factory)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)
local Stats = require(script.Parent.ProductionStats)

type Batch = { owner: Player, units: number }
type Can = { owner: Player, part: Part, distance: number }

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

local function label(part: Part, text: string)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Label"
	billboard.Size = UDim2.fromOffset(130, 30)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 1, 0)
	billboard.MaxDistance = 45
	billboard.Parent = part

	local caption = Instance.new("TextLabel")
	caption.Size = UDim2.fromScale(1, 1)
	caption.BackgroundTransparency = 1
	caption.Font = Enum.Font.GothamBold
	caption.TextScaled = true
	caption.TextStrokeTransparency = 0.3
	caption.TextColor3 = Color3.new(1, 1, 1)
	caption.Text = text
	caption.Parent = billboard
end

local function depositBlocker(player: Player, position: Vector3): string?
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
	if (position - root.Position).Magnitude > Upgrades.stat(player, "DepositRange") then
		return "Move closer to the blue processor intake."
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	if Workspace:Raycast(head.Position, position - head.Position, params) then
		return "Stand in front of the blue processor intake."
	end
	return nil
end

local function createLine(parent: Instance, floor: Vector3, owner: Player?)
	local model = Instance.new("Model")
	model.Name = if owner then "AutomaticProcessingLine" else "ProcessingLine"
	model.Parent = parent

	local machine = makePart(model, "Processor", Config.MachineSize,
		floor + Vector3.new(0, Config.MachineSize.Y / 2, 0), Config.MachineColor, true)
	label(machine, if owner then "Auto processor" else "Processor")

	local inlet = floor + Vector3.new(Config.MachineSize.X / 2, Config.ConveyorSize.Y, 0)
	local length = Config.ConveyorSize.X
	local belt = makePart(model, "Conveyor", Config.ConveyorSize,
		inlet + Vector3.new(length / 2, -Config.ConveyorSize.Y / 2, 0), Color3.fromRGB(35, 39, 47), true)
	label(belt, "Conveyor")

	local saleDistance = length + Config.SellZoneSize.X / 2
	local sellZone = makePart(model, "SellingZone", Config.SellZoneSize,
		floor + Vector3.new(Config.MachineSize.X / 2 + saleDistance, Config.SellZoneSize.Y / 2, 0),
		Color3.fromRGB(76, 188, 111), false)
	label(sellZone, "Sell zone")

	local self = setmetatable({
		model = model,
		owner = owner,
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

export type Service = typeof(createLine(nil :: any, Vector3.zero, nil))

function Line.newAutomatic(parent: Instance, floor: Vector3, owner: Player): Service
	return createLine(parent, floor, owner)
end

function Line.space(self: Service): number
	local owner = self.owner
	local cap = if owner then Upgrades.stat(owner, "AutoQueueCapacity") else Upgrades.shared("QueueCapacity")
	return math.max(0, cap - self.pending)
end

function Line.enqueue(self: Service, player: Player, amount: number)
	assert(amount > 0 and amount <= self:space() and (not self.owner or self.owner == player),
		"Invalid processing enqueue")
	local tail = self.queue[#self.queue]
	if tail and tail.owner == player then
		tail.units += amount
	else
		table.insert(self.queue, { owner = player, units = amount })
	end
	self.pending += amount
	self.model:SetAttribute("QueuedResources", self.pending)
end

function Line.new(parent: Instance, request: RemoteEvent?): Service
	assert(Config.CansPerSecond > 0 and Config.ConveyorSpeed > 0 and Config.CanSpacing > 0,
		"Invalid processing or conveyor tuning")
	assert(Config.QueueCapacity > 0 and Config.QueueCapacity % 1 == 0, "Invalid processor capacity")
	assert(Config.MoneyPerCan >= 0 and Config.MoneyPerCan % 1 == 0, "Can value must be a nonnegative integer")
	assert(Config.DepositRange > 0 and Config.DepositCooldown > 0, "Invalid deposit tuning")

	local floor = Arena.Center + Vector3.new(Config.MachineOffset.X, 0, Arena.Size.Y / 2 + Config.MachineOffset.Y)
	local self = createLine(parent, floor, nil)
	local model = self.model
	local deposit = makePart(model, "ProcessorIntake", Vector3.new(2, 1.1, 0.24),
		floor + Config.DepositOffset, Color3.fromRGB(91, 209, 238), false)
	deposit.Material = Enum.Material.Neon

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DepositResources"
	prompt.ActionText = "Deposit resources"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.ObjectText = "Processor"
	prompt.MaxActivationDistance = Upgrades.maximum("DepositRange")
	prompt.RequiresLineOfSight = true
	prompt.Parent = deposit

	local nextDeposit: { [Player]: number } = {}
	local function feedback(player: Player, message: string)
		if request then
			request:FireClient(player, message)
		end
	end
	local function depositResources(player: Player)
		local now = os.clock()
		if now < (nextDeposit[player] or 0) then
			return
		end
		nextDeposit[player] = now + Config.DepositCooldown

		local blocked = depositBlocker(player, deposit.Position)
		if blocked then
			feedback(player, blocked)
			return
		end
		local room = self:space()
		if Economy.resources(player) <= 0 then
			feedback(player, "Storage is empty. Vacuum a resource first.")
			return
		end
		if room <= 0 then
			feedback(player, "The processor is full. Try again as it makes space.")
			return
		end

		local amount = Economy.withdraw(player, room)
		if amount <= 0 then
			return
		end
		self:enqueue(player, amount)
		feedback(player, string.format("Deposited %d %s.", amount, if amount == 1 then "resource" else "resources"))
	end

	prompt.Triggered:Connect(depositResources)
	if request then
		request.OnServerEvent:Connect(depositResources)
	end

	Players.PlayerRemoving:Connect(function(player)
		nextDeposit[player] = nil
		for i = #self.queue, 1, -1 do
			local batch = self.queue[i]
			if batch.owner == player then
				self.pending -= batch.units
				table.remove(self.queue, i)
				if i == 1 then
					self.progress = 0
				end
			end
		end
		model:SetAttribute("QueuedResources", self.pending)
	end)

	return self
end

local upright = CFrame.Angles(0, 0, math.pi / 2)

local function canFrame(self: Service, distance: number): CFrame
	local drop = math.clamp((distance - self.beltLength) / (self.saleDistance - self.beltLength), 0, 1)
	local height = Config.CanSize.X / 2 + (Config.SellZoneSize.Y - Config.ConveyorSize.Y) * drop
	return CFrame.new(self.inlet + Vector3.new(distance, height, 0)) * upright
end

function Line.update(self: Service, dt: number)
	local owner = self.owner
	local speed = if owner then Upgrades.stat(owner, "AutoBeltSpeed") else Upgrades.shared("BeltSpeed")
	local travel = speed * dt
	table.clear(self.moveParts)
	table.clear(self.moveFrames)
	for i = #self.cans, 1, -1 do
		local can = self.cans[i]
		can.distance += travel
		if can.distance >= self.saleDistance then
			local reward = Upgrades.stat(can.owner, "CanValue") * (1 + Upgrades.stat(can.owner, "SaleBonus") / 100)
			Economy.sell(can.owner, math.floor(reward + 0.5))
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

	local rate = Upgrades.stat(batch.owner, if owner then "AutoProcessRate" else "ProcessRate")
	local work = rate * dt
	self.progress = math.min(1 + work, self.progress + work)
	if self.progress < 1 or self.spacingRemaining > 0 then
		return
	end

	local can = Instance.new("Part")
	can.Name = "Can"
	can.Shape = Enum.PartType.Cylinder
	can.Size = Config.CanSize
	can.Color = Config.CanColor
	can.Material = Enum.Material.Metal
	can.CFrame = canFrame(self, 0)
	can.Anchored = true
	can.CanCollide = false
	can.CanQuery = false
	can.CanTouch = false
	can.CastShadow = false
	can.Parent = self.model
	table.insert(self.cans, { owner = batch.owner, part = can, distance = 0 })
	Stats.record(batch.owner, "CanRate", 1)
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
