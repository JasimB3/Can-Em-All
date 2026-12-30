--!strict

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "FactorySlime"
local MAX_VISUALS = 96
local MAX_DISTANCE = 125
local HIT_TIME = 0.19
local DEATH_TIME = 0.24
local random = Random.new()

type Profile = { rate: number, hop: number, compress: number, breathe: number }
local profiles: { [string]: Profile } = {
	common = { rate = 2.0, hop = 0.09, compress = 0.10, breathe = 0.035 },
	fast = { rate = 3.3, hop = 0.13, compress = 0.13, breathe = 0.036 },
	heavy = { rate = 1.45, hop = 0.06, compress = 0.20, breathe = 0.032 },
	rare = { rate = 2.1, hop = 0.11, compress = 0.12, breathe = 0.064 },
	giant = { rate = 1.15, hop = 0.06, compress = 0.26, breathe = 0.054 },
	golden = { rate = 1.75, hop = 0.075, compress = 0.10, breathe = 0.046 },
}

type Layer = { original: BasePart, part: BasePart, size: Vector3, offset: CFrame,
	color: Color3, surface: SurfaceAppearance?, oldTransparency: number }
type Visual = { body: Layer, eyes: { Layer }, resting: CFrame }
type Entry = {
	root: BasePart, profile: Profile, golden: boolean, phase: number, last: number,
	position: Vector3, velocity: Vector3, facing: CFrame, health: number,
	hitAt: number, deathAt: number?, visual: Visual?,
}

local SlimeAnimation = {}

local function cloneLayer(source: BasePart, container: Folder, offset: CFrame): Layer
	local part = source:Clone()
	CollectionService:RemoveTag(part, TAG)
	local surface: SurfaceAppearance? = nil
	for _, child in part:GetChildren() do
		if child:IsA("SurfaceAppearance") and not surface then
			child:ClearAllChildren()
			surface = child
		else
			child:Destroy()
		end
	end
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = false
	part.LocalTransparencyModifier = 0
	local oldTransparency = source.LocalTransparencyModifier
	source.LocalTransparencyModifier = 1
	part.Parent = container
	return { original = source, part = part, size = source.Size, offset = offset,
		color = if surface then surface.Color else source.Color, surface = surface,
		oldTransparency = oldTransparency }
end

local function mount(root: BasePart, container: Folder): Visual?
	local source = root:FindFirstChild("SourcedCreature")
	if not source and root.Transparency >= 1 then return nil end
	local body = if source and source:IsA("BasePart") then source else root
	local visual: Visual = { body = cloneLayer(body, container, CFrame.identity),
		eyes = {}, resting = root.CFrame:ToObjectSpace(body.CFrame).Rotation }
	if body ~= root then
		for _, eye in body:GetChildren() do
			if eye:IsA("BasePart") and (eye.Name == "SlimeEye" or eye:GetAttribute("SlimeDetail")) then
				table.insert(visual.eyes, cloneLayer(eye, container, body.CFrame:ToObjectSpace(eye.CFrame)))
			end
		end
	end
	return visual
end

local function unmount(entry: Entry)
	local visual = entry.visual
	if not visual then return end
	for _, eye in visual.eyes do
		if eye.original.Parent then eye.original.LocalTransparencyModifier = eye.oldTransparency end
		eye.part:Destroy()
	end
	if visual.body.original.Parent then
		visual.body.original.LocalTransparencyModifier = visual.body.oldTransparency
	end
	visual.body.part:Destroy()
	entry.visual = nil
end

local function pose(entry: Entry, visual: Visual, now: number)
	local dt = math.clamp(now - entry.last, 0.001, 0.24)
	entry.last = now
	local root = entry.root
	local position = root.Position
	local displacement = position - entry.position
	entry.position = position
	local actual = Vector3.new(displacement.X, 0, displacement.Z) / dt
	entry.velocity = entry.velocity:Lerp(actual, 1 - math.exp(-10 * dt))
	local speed = entry.velocity.Magnitude
	local moving = math.clamp((speed - 0.20) / 4, 0, 1)
	if speed > 0.7 then
		entry.facing = entry.facing:Lerp(CFrame.lookAlong(Vector3.zero, entry.velocity), 1 - math.exp(-7 * dt))
	end

	local health = root:GetAttribute("Health")
	if typeof(health) == "number" and health < entry.health then
		entry.hitAt = now
		if health <= 0 and not entry.deathAt then entry.deathAt = now end
		entry.health = health
	end
	local profile = entry.profile
	local cycle = (now * profile.rate + entry.phase) % 1
	local takeoff = math.sin(math.pi * cycle)
	local landing = math.exp(-((cycle - 0.9) / 0.12)^2)
	local breathing = math.sin((now * 0.72 + entry.phase) * math.pi * 2) * profile.breathe
	local hit = 1 - math.clamp((now - entry.hitAt) / HIT_TIME, 0, 1)
	local death = if entry.deathAt then math.clamp((now - entry.deathAt) / DEATH_TIME, 0, 1) else 0
	local attackUntil = root:GetAttribute("AttackUntil")
	local windingUp = typeof(attackUntil) == "number" and attackUntil > workspace:GetServerTimeNow()
	local hovering = windingUp and root:GetAttribute("AttackStyle") == "stars"
	local vertical = math.max(0.04, (1 + breathing * (1 - moving * 0.6)
		+ moving * (takeoff * 0.12 - landing * profile.compress) - hit * 0.20 - (if windingUp and not hovering then 0.19 else 0)) * (1 - death)^2)
	local lateral = (1 + (1 - math.min(vertical, 1.2)) * 0.30) * (1 - death * 0.95)
	local scale = Vector3.new(lateral, vertical, lateral)
	local size = visual.body.size * scale
	local rotation = entry.facing * CFrame.Angles(-moving * 0.11 * (1 - death), 0, 0) * visual.resting
	local extent = (math.abs(rotation.XVector.Y) * size.X + math.abs(rotation.YVector.Y) * size.Y
		+ math.abs(rotation.ZVector.Y) * size.Z) / 2
	local hop = moving * takeoff^2 * root.Size.Y * profile.hop * (1 - death)
	if hovering then hop += root.Size.Y * (0.34 + math.sin(now * 8) * 0.05) end
	local ground = position.Y - root.Size.Y / 2
	local center = Vector3.new(position.X, ground + extent + hop, position.Z)
		- entry.facing.LookVector * (hit * (1 - hit) * 0.22)
	local frame = CFrame.new(center) * rotation
	visual.body.part.Size = size
	visual.body.part.CFrame = frame
	local tint = visual.body.color:Lerp(Color3.fromRGB(255, 222, 215), hit * 0.55)
	if visual.body.surface then visual.body.surface.Color = tint else visual.body.part.Color = tint end
	for _, eye in visual.eyes do
		eye.part.Size = eye.size * scale
		eye.part.CFrame = frame * CFrame.new(eye.offset.Position * scale) * eye.offset.Rotation
	end
end

function SlimeAnimation.start()
	local container = Instance.new("Folder")
	container.Name = "LocalSlimeVisuals"
	container.Parent = Workspace
	local entries: { [BasePart]: Entry } = {}
	local candidates: { Entry } = {}
	local distances: { [Entry]: number } = {}
	local nextSelect = 0
	local nextSparkle = 0
	local sparkleAnchor = Instance.new("Part")
	sparkleAnchor.Name = "GoldSlimeSparkle"
	sparkleAnchor.Size = Vector3.one * 0.05
	sparkleAnchor.Anchored, sparkleAnchor.CanCollide, sparkleAnchor.CanTouch, sparkleAnchor.CanQuery = true, false, false, false
	sparkleAnchor.Transparency = 1
	sparkleAnchor.Parent = container
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Enabled = false
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 220, 98))
	sparkle.Lifetime = NumberRange.new(0.28, 0.48)
	sparkle.Speed = NumberRange.new(0.4, 1.3)
	sparkle.Size = NumberSequence.new(0.13, 0)
	sparkle.LightEmission = 0.35
	sparkle.Parent = sparkleAnchor

	local function add(item: Instance)
		if not item:IsA("BasePart") or entries[item] then return end
		local variant = item:GetAttribute("Variant")
		local id = if typeof(variant) == "string" then variant else "common"
		local health = item:GetAttribute("Health")
		entries[item] = { root = item, profile = profiles[id] or profiles.common, golden = id == "golden" or item:GetAttribute("Shiny") == true,
			phase = random:NextNumber(), last = os.clock(), position = item.Position, velocity = Vector3.zero,
			facing = CFrame.identity, health = if typeof(health) == "number" then health else math.huge, hitAt = -math.huge }
	end

	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(item)
		if not item:IsA("BasePart") then return end
		local entry = entries[item]
		if entry then unmount(entry); entries[item] = nil end
	end)
	for _, item in CollectionService:GetTagged(TAG) do add(item) end

	RunService.PreRender:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera then return end
		local now = os.clock()
		local cameraPosition = camera.CFrame.Position
		if now >= nextSelect then
			nextSelect = now + 0.25
			table.clear(candidates)
			table.clear(distances)
			for root, entry in entries do
				if root:IsDescendantOf(Workspace) then
					local distance = (root.Position - cameraPosition).Magnitude
					if distance <= MAX_DISTANCE then
						distances[entry] = distance
						table.insert(candidates, entry)
					else
						unmount(entry)
					end
				else
					unmount(entry)
				end
			end
			table.sort(candidates, function(a, b)
				-- Keep a small buffer to avoid recycling meshes around the budget cutoff.
				local aDistance = distances[a] - (if a.visual then 5 else 0)
				local bDistance = distances[b] - (if b.visual then 5 else 0)
				return aDistance < bDistance
			end)
			for i, entry in candidates do
				if i <= MAX_VISUALS and entry.health > 0 then
					if not entry.visual then
						entry.position, entry.last = entry.root.Position, now
						entry.visual = mount(entry.root, container)
					end
				elseif i > MAX_VISUALS then
					unmount(entry)
				end
			end
		end
		local gold: Entry? = nil
		for i = 1, math.min(#candidates, MAX_VISUALS) do
			local entry = candidates[i]
			local visual = entry.visual
			if not visual or not entry.root.Parent then continue end
			local distance = distances[entry]
			local interval = if distance <= 36 then 0 else if distance <= 75 then 1 / 24 else 1 / 10
			if now - entry.last >= interval then pose(entry, visual, now) end
			if entry.golden and distance < 45 and not entry.deathAt and not gold then gold = entry end
		end
		if gold and now >= nextSparkle then
			nextSparkle = now + random:NextNumber(0.45, 0.75)
			sparkleAnchor.Position = gold.root.Position + Vector3.new(0, gold.root.Size.Y * 0.4, 0)
			sparkle:Emit(2)
		end
	end)
end

return SlimeAnimation
