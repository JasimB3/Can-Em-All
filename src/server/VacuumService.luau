--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.FactoryShared.VacuumConfig)
local Plot = require(ReplicatedStorage.FactoryShared.PlotConfig)
local Access = require(script.Parent.PlotAccess)
local Journey = require(script.Parent.ProgressionService)
local Index = require(script.Parent.CollectionIndex)
local Economy = require(script.Parent.PlayerEconomy)
local Drops = require(script.Parent.ResourceDrops)
local Variants = require(script.Parent.ResourceVariants)
local Upgrades = require(script.Parent.UpgradeService)

type Flight = { part: Part, ground: Vector3, position: Vector3 }
type Session = {
	expires: number,
	nextRefresh: number,
	lastClaim: number,
	flights: { Flight },
}

local Vacuum = {}
Vacuum.__index = Vacuum

local function equipped(player: Player, center: Vector3): (Tool?, BasePart?, Model?)
	local character = player.Character
	if not character or not character:IsDescendantOf(Workspace) then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local tool = character:FindFirstChild(Config.ToolName)
	if not humanoid or humanoid.Health <= 0 or not tool or not tool:IsA("Tool") or not tool.Enabled then
		return nil, nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local handle = tool:FindFirstChild("Handle")
	if not root or not root:IsA("BasePart") or not handle or not handle:IsA("BasePart")
		or not ((handle.Position - root.Position).Magnitude <= Config.MaxHandleDistance)
		or not Access.contains(center, root.Position) then
		return nil, nil, nil
	end
	return tool, handle, character
end

function Vacuum.new(owner: Player, center: Vector3, drops: Drops.Service)
	assert(Config.Range > 0 and Config.SuctionSpeed > 0 and Config.CollectionsPerSecond > 0, "Invalid vacuum tuning")
	assert(Config.StorageCapacity > 0 and Config.StorageCapacity % 1 == 0, "Invalid storage capacity")
	assert(Config.MinRefreshInterval > 0 and Config.HoldRefreshInterval >= Config.MinRefreshInterval
		and Config.HoldTimeout > Config.HoldRefreshInterval + Config.MinRefreshInterval, "Invalid vacuum hold timing")
	assert(Config.MaxHandleDistance > 0, "Invalid vacuum handle distance")
	local self = setmetatable({
		drops = drops, owner = owner, center = center,
		sessions = {} :: { [Player]: Session },
		moveParts = {} :: { BasePart },
		moveFrames = {} :: { CFrame },
		sightParams = RaycastParams.new(),
	}, Vacuum)
	self.sightParams.RespectCanCollide = true
	self.sightParams.IgnoreWater = true
	self.sightParams.CollisionGroup = Plot.QueryGroup
	return self
end

export type Service = typeof(Vacuum.new(nil :: any, Vector3.zero, nil :: any))

function Vacuum.handle(self: Service, player: Player, held: unknown)
	if player ~= self.owner then return end
	local state = self.sessions[player]
	if held == false then
		if state then
			state.expires = 0
		end
		return
	end
	local now = os.clock()
	if held ~= true or (state and now < state.nextRefresh) or not equipped(player, self.center) then
		return
	end
	if not state then
		state = { expires = 0, nextRefresh = 0, lastClaim = -math.huge, flights = {} }
		self.sessions[player] = state
	end
	state.nextRefresh = now + Config.MinRefreshInterval
	state.expires = now + Config.HoldTimeout
end

function Vacuum.snapshotFlights(self: Service, counts: Variants.Counts): number
	local session = self.sessions[self.owner]
	if not session then return 0 end
	for _, flight in session.flights do
		Variants.credit(counts, Variants.id(flight.part:GetAttribute("ResourceVariant")), 1)
	end
	return #session.flights
end

function Vacuum.update(self: Service, dt: number)
	local now = os.clock()
	table.clear(self.moveParts)
	table.clear(self.moveFrames)

	for player, state in self.sessions do
		if state.expires <= now and #state.flights == 0 then
			continue
		end

		local _, handle, character = equipped(player, self.center)
		if not handle or not character then
			for _, flight in state.flights do
				self.drops:add(flight.ground, 1, flight.part)
			end
			table.clear(state.flights)
			state.expires = 0
			continue
		end

		local range = Upgrades.stat(player, "VacuumRange")
		local capacity = Upgrades.stat(player, "StorageCapacity")
		local travel = Upgrades.stat(player, "SuctionSpeed") * dt
		local nozzle = handle.CFrame:PointToWorldSpace(Config.NozzleOffset)
		self.sightParams.FilterDescendantsInstances = { character }
		if state.expires > now and now - state.lastClaim >= 1 / Upgrades.stat(player, "CollectionRate")
			and Economy.resources(player) + #state.flights < capacity then
			state.lastClaim = now
			local part, ground = self.drops:claim(nozzle, range, self.sightParams)
			if part and ground then
				table.insert(state.flights, { part = part, ground = ground, position = ground })
			end
		end

		-- Already claimed resources finish their short trip when the button is released.
		for i = #state.flights, 1, -1 do
			local flight = state.flights[i]
			local offset = nozzle - flight.position
			local distance = offset.Magnitude
			if distance > range then
				self.drops:add(flight.ground, 1, flight.part)
				table.remove(state.flights, i)
			elseif distance <= travel then
				if not Workspace:Raycast(nozzle, flight.position - nozzle, self.sightParams)
					and Economy.collect(player, capacity, flight.part:GetAttribute("ResourceVariant")) then
					Journey.record(player, "collect")
					Index.discover(player, "crystal_" .. tostring(flight.part:GetAttribute("ResourceVariant")))
					flight.part:Destroy()
				else
					self.drops:add(flight.ground, 1, flight.part)
				end
				table.remove(state.flights, i)
			else
				flight.position += offset * (travel / distance)
				table.insert(self.moveParts, flight.part)
				table.insert(self.moveFrames, CFrame.new(flight.position))
			end
		end
	end

	if #self.moveParts > 0 then
		Workspace:BulkMoveTo(self.moveParts, self.moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Vacuum
