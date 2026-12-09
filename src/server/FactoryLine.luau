--!strict

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Arena = require(script.Parent.Config.Arena)
local Config = require(script.Parent.Config.Factory)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)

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

local function canUseDeposit(player: Player, position: Vector3): boolean
	local character = player.Character
	if not character or not character:IsDescendantOf(Workspace) then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart") then
		return false
	end
	local offset = position - head.Position
	if offset.Magnitude > Upgrades.stat(player, "DepositRange") then
		return false
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	return not Workspace:Raycast(head.Position, offset, params)
end

function Line.new(parent: Instance)
	assert(Config.CansPerSecond > 0 and Config.ConveyorSpeed > 0 and Config.CanSpacing > 0,
		"Invalid processing or conveyor tuning")
	assert(Config.QueueCapacity > 0 and Config.QueueCapacity % 1 == 0, "Invalid processor capacity")
	assert(Config.MoneyPerCan >= 0 and Config.MoneyPerCan % 1 == 0, "Can value must be a nonnegative integer")
	assert(Config.DepositRange > 0, "Deposit range must be positive")

	local model = Instance.new("Model")
	model.Name = "ProcessingLine"
	model.Parent = parent

	local floor = Arena.Center + Vector3.new(Config.MachineOffset.X, 0, Arena.Size.Y / 2 + Config.MachineOffset.Y)
	local machine = makePart(model, "Processor", Config.MachineSize,
		floor + Vector3.new(0, Config.MachineSize.Y / 2, 0), Config.MachineColor, true)
	label(machine, "Processor")

	local deposit = Instance.new("Attachment")
	deposit.Name = "Intake"
	deposit.Position = Config.DepositOffset - Vector3.new(0, Config.MachineSize.Y / 2, 0)
	deposit.Parent = machine

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DepositResources"
	prompt.ActionText = "Deposit resources"
	prompt.ObjectText = "Processor"
	prompt.MaxActivationDistance = Upgrades.maximum("DepositRange")
	prompt.RequiresLineOfSight = true
	prompt.Parent = deposit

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

	prompt.Triggered:Connect(function(player: Player)
		local room = Upgrades.shared("QueueCapacity") - self.pending
		if room <= 0 or Economy.resources(player) <= 0 or not canUseDeposit(player, deposit.WorldPosition) then
			return
		end

		local amount = Economy.withdraw(player, room)
		if amount > 0 then
			local tail = self.queue[#self.queue]
			if tail and tail.owner == player then
				tail.units += amount
			else
				table.insert(self.queue, { owner = player, units = amount })
			end
			self.pending += amount
			model:SetAttribute("QueuedResources", self.pending)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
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

type Service = typeof(Line.new(nil :: any))
local upright = CFrame.Angles(0, 0, math.pi / 2)

local function canFrame(self: Service, distance: number): CFrame
	local drop = math.clamp((distance - self.beltLength) / (self.saleDistance - self.beltLength), 0, 1)
	local height = Config.CanSize.X / 2 + (Config.SellZoneSize.Y - Config.ConveyorSize.Y) * drop
	return CFrame.new(self.inlet + Vector3.new(distance, height, 0)) * upright
end

function Line.update(self: Service, dt: number)
	local travel = Upgrades.shared("BeltSpeed") * dt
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

	local work = Upgrades.stat(batch.owner, "ProcessRate") * dt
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
