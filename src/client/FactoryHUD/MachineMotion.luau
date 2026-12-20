--!strict

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

type Update = (number, number) -> ()
type Entry = { update: Update, dispose: (() -> ())? }
type Bind = (BasePart) -> Entry
local entries: { [Instance]: Entry } = {}

local function bind(tag: string, build: Bind)
	local function add(item: Instance)
		if item:IsA("BasePart") then entries[item] = build(item) end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(item)
		local entry = entries[item]
		if entry and entry.dispose then entry.dispose() end
		entries[item] = nil
	end)
	for _, item in CollectionService:GetTagged(tag) do add(item) end
end

local function decoration(parent: BasePart, color: Color3, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name, part.Color, part.Size = "MachineDetail", color, size
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.CFrame = parent.CFrame
	part.Parent = parent
	return part
end

bind("FactoryBelt", function(belt)
	local bars = {}
	local spacing = belt.Size.X / 6
	for index = 1, 6 do
		bars[index] = decoration(belt, Color3.fromRGB(73, 83, 85), Vector3.new(0.08, 0.025, belt.Size.Z * 0.83))
	end
	local phase, distance = 0, 0
	local pivots: { [MeshPart]: CFrame } = {}
	local function registerRoller(item: Instance)
		if item:IsA("MeshPart") and (item.Name:match("^Moving_Roller") or item.Name:match("^Moving_Drum")) then
			-- The discharge import can carry an off-axis PivotOffset. Its
			-- centered mesh frame is the stable axle basis.
			pivots[item] = if item.Name:match("^Moving_Drum_Discharge") then item.CFrame else item:GetPivot()
		end
	end
	for _, item in belt:GetDescendants() do registerRoller(item) end
	local added = belt.DescendantAdded:Connect(registerRoller)
	local removing = belt.DescendantRemoving:Connect(function(item)
		if item:IsA("MeshPart") then pivots[item] = nil end
	end)
	return {
		update = function(dt)
			local speed = belt:GetAttribute("BeltSpeed") :: number? or 0
			distance += speed * dt
			phase = distance % belt.Size.X
			for index, bar in bars do
				local x = (phase + (index - 0.5) * spacing) % belt.Size.X - belt.Size.X / 2
				bar.CFrame = belt.CFrame * CFrame.new(x, belt.Size.Y / 2 + 0.012, 0)
			end
			for roller, pivot in pivots do
				local rotated = pivot * CFrame.Angles(0, 0, -distance / (roller.Size.Y / 2))
				if roller.Name:match("^Moving_Drum_Discharge") then
					roller.CFrame = rotated
				else
					roller:PivotTo(rotated)
				end
			end
		end,
		dispose = function()
			added:Disconnect()
			removing:Disconnect()
			for _, bar in bars do bar:Destroy() end
		end,
	}
end)

bind("FactoryPressRam", function(press)
	local home = press.CFrame
	return { update = function(_, now)
		local elapsed = now - (press:GetAttribute("CycleAt") :: number? or 0)
		local phase = math.clamp(elapsed / 0.22, 0, 1)
		press.CFrame = home - Vector3.yAxis * (math.sin(math.pi * phase) * 0.55)
	end }
end)

bind("FactoryTurretHead", function(head)
	local home = head.Position
	local barrel = head:FindFirstChild("Barrel")
	local relative = if barrel and barrel:IsA("BasePart") then head.CFrame:ToObjectSpace(barrel.CFrame) else CFrame.identity
	return { update = function(dt)
		local target = head:GetAttribute("TargetPosition")
		if typeof(target) ~= "Vector3" then return end
		local flat = Vector3.new(target.X, home.Y, target.Z)
		if (flat - home).Magnitude < 0.01 then return end
		head.CFrame = head.CFrame:Lerp(CFrame.lookAt(home, flat), 1 - math.exp(-12 * dt))
		if barrel and barrel:IsA("BasePart") then barrel.CFrame = head.CFrame * relative end
	end }
end)

bind("FactoryStorageHopper", function(hopper)
	local fill = decoration(hopper, Color3.fromRGB(85, 200, 150), Vector3.new(1.75, 0.1, 0.08))
	return {
		update = function()
			local capacity = hopper:GetAttribute("Capacity") :: number? or 1
			local stored = hopper:GetAttribute("StoredResources") :: number? or 0
			local height = math.clamp(stored / capacity, 0, 1) * 1.2
			fill.Transparency = if stored > 0 then 0 else 1
			fill.Size = Vector3.new(1.75, math.max(0.05, height), 0.08)
			fill.CFrame = hopper.CFrame * CFrame.new(0, -0.6 + height / 2, -hopper.Size.Z / 2)
		end,
		dispose = function() fill:Destroy() end,
	}
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 30 then return end
	local camera = Workspace.CurrentCamera
	if camera then
		local now = Workspace:GetServerTimeNow()
		for item, entry in entries do
			if item:IsA("BasePart") and item:IsDescendantOf(Workspace) and (item.Position - camera.CFrame.Position).Magnitude < 100 then
				entry.update(elapsed, now)
			end
		end
	end
	elapsed = 0
end)

return true
