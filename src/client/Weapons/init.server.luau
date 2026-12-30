--!strict

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Presentation = require(game:GetService("ReplicatedStorage"):WaitForChild("FactoryShared"):WaitForChild("PresentationAssets") :: ModuleScript)
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("FactoryShared")
local Weapons = require(shared:WaitForChild("WeaponCatalog") :: ModuleScript)
local Combat = require(shared:WaitForChild("CombatConfig") :: ModuleScript)
local Plot = require(shared:WaitForChild("PlotConfig") :: ModuleScript)
local remote = ReplicatedStorage:WaitForChild("FactoryCombat") :: RemoteEvent
local config = require(script.PresentationConfig)
local Effects = require(script.Effects)
local HealthBar = require(script.HealthBar)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
HealthBar.connect(remote, playerGui)
require(script.SlimeAnimation).start()
require(script.EncounterBursts).start()

local reticle = Instance.new("ScreenGui")
reticle.Name = "WeaponReticle"
reticle.ScreenInsets = Enum.ScreenInsets.None
reticle.ResetOnSpawn = false
reticle.Enabled = false
reticle.Parent = playerGui

local dot = Instance.new("Frame")
dot.Name = "AimPoint"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(7, 7)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderColor3 = Color3.new(0, 0, 0)
dot.Parent = reticle
local reticleImage = Presentation.id("Reticle")
if reticleImage then
	local image = Instance.new("ImageLabel")
	image.Name = "ReticleArt"
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromOffset(18, 18)
	image.BackgroundTransparency = 1
	image.Image = reticleImage
	image.Parent = reticle
end

local active: Tool? = nil
local id: string? = nil
local holding = false
local nextRefresh = 0
local grip: JointInstance? = nil
local gripTween: Tween? = nil
local restingC0 = CFrame.identity
local activated: RBXScriptConnection? = nil
local deactivated: RBXScriptConnection? = nil
local childAdded: RBXScriptConnection? = nil
local childRemoved: RBXScriptConnection? = nil
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
aimParams.IgnoreWater = true

local function resetGrip()
	if gripTween then
		local tween = gripTween
		gripTween = nil
		tween:Cancel()
	end
	if grip and grip.Parent then
		grip.C0 = restingC0
	end
	grip = nil
end

local function animate(weapon: Weapons.Weapon, timing: number)
	local character = player.Character
	local handle = active and active:FindFirstChild("Handle")
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	local joint = hand and hand:FindFirstChild("RightGrip")
	if not handle or not joint or not joint:IsA("JointInstance") or joint.Part1 ~= handle then
		return
	end
	resetGrip()
	local rest = joint.C0
	local rotation = if weapon.mode == "Melee" then config.StrikeRotation else config.RecoilRotation
	local strike = TweenService:Create(joint,
		TweenInfo.new(timing * config.StrikeCooldownFraction, Enum.EasingStyle.Quad), { C0 = rest * rotation })
	grip, restingC0, gripTween = joint, rest, strike
	strike.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and gripTween == strike and joint.Parent then
			local recovery = TweenService:Create(joint,
				TweenInfo.new(timing * config.RecoveryCooldownFraction, Enum.EasingStyle.Quad), { C0 = rest })
			gripTween = recovery
			recovery:Play()
		end
	end)
	strike:Play()
end

local function sendAim(action: string)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local weapon = id and Weapons.ById[id]
	if not camera or not character or not weapon or not active or active.Parent ~= character
		or not active.Enabled or playerGui:GetAttribute("FactoryCursorFree") then
		return
	end
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end

	local range = weapon.range
	local bonusRange = player:GetAttribute("Stat_MeleeRange")
	if weapon.mode == "Melee" and typeof(bonusRange) == "number" then
		range += bonusRange - Combat.Range
	end
	local center = camera.ViewportSize / 2
	local aim = camera:ViewportPointToRay(center.X, center.Y)
	local rayLength = range + (aim.Origin - head.Position).Magnitude
	aimParams.FilterDescendantsInstances = { character }
	if aimParams.CollisionGroup ~= Plot.QueryGroup and PhysicsService:IsCollisionGroupRegistered(Plot.QueryGroup) then
		aimParams.CollisionGroup = Plot.QueryGroup
	end
	local hit = Workspace:Raycast(aim.Origin, aim.Direction * rayLength, aimParams)
	local point = if hit then hit.Position else aim.Origin + aim.Direction * rayLength
	remote:FireServer(action, point - head.Position)
end

local function stop()
	if holding and id and Weapons.ById[id].automatic then
		remote:FireServer("stop")
	end
	holding = false
end

local function start()
	if not active or not id or holding or playerGui:GetAttribute("FactoryCursorFree") then
		return
	end
	holding = true
	nextRefresh = os.clock() + Weapons.AimRefresh
	sendAim("press")
end

local function setTool(tool: Tool?, weaponId: string?)
	if active == tool then
		return
	end
	stop()
	resetGrip()
	if activated then activated:Disconnect() end
	if deactivated then deactivated:Disconnect() end
	active, id, activated, deactivated = tool, weaponId, nil, nil
	reticle.Enabled = tool ~= nil and not playerGui:GetAttribute("FactoryCursorFree")
	if tool then
		activated = tool.Activated:Connect(start)
		deactivated = tool.Deactivated:Connect(stop)
	end
end

local function selectTool(character: Model)
	for _, child in character:GetChildren() do
		if child:IsA("Tool") then
			local weaponId = child:GetAttribute("WeaponId")
			if typeof(weaponId) == "string" and Weapons.ById[weaponId] then
				setTool(child, weaponId)
				return
			end
		end
	end
	setTool(nil, nil)
end

local function watch(character: Model)
	if childAdded then childAdded:Disconnect() end
	if childRemoved then childRemoved:Disconnect() end
	childAdded = character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then selectTool(character) end
	end)
	childRemoved = character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then selectTool(character) end
	end)
	selectTool(character)
end

player.CharacterAdded:Connect(watch)
player.CharacterRemoving:Connect(function()
	setTool(nil, nil)
end)
if player.Character then watch(player.Character) end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then start() end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then stop() end
end)
UserInputService.WindowFocusReleased:Connect(stop)
playerGui:GetAttributeChangedSignal("FactoryCursorFree"):Connect(function()
	local hidden = playerGui:GetAttribute("FactoryCursorFree")
	if hidden then stop() end
	reticle.Enabled = active ~= nil and not hidden
end)
RunService.Heartbeat:Connect(function()
	if holding and id and Weapons.ById[id].automatic and os.clock() >= nextRefresh then
		nextRefresh = os.clock() + Weapons.AimRefresh
		sendAim("hold")
	end
end)

local function visualMuzzle(userId: number, shotId: string): Attachment?
	if userId == player.UserId then
		local camera = Workspace.CurrentCamera
		local viewmodel = camera and camera:FindFirstChild("WeaponViewmodel")
		if viewmodel and viewmodel:GetAttribute("WeaponId") == shotId then
			local localMuzzle = viewmodel:FindFirstChild("Muzzle", true)
			if localMuzzle and localMuzzle:IsA("Attachment") then return localMuzzle end
		end
	end
	local shooter = Players:GetPlayerByUserId(userId)
	local tool = shooter and shooter.Character and shooter.Character:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("WeaponId") ~= shotId then return nil end
	local muzzle = tool:FindFirstChild("Muzzle", true)
	return if muzzle and muzzle:IsA("Attachment") then muzzle else nil
end

-- Opt-in during Studio Play only. No default markers in the saved place.
if RunService:IsStudio() then
	local marker: SphereHandleAdornment? = nil
	RunService.PreRender:Connect(function()
		local attachment = if Workspace:GetAttribute("DebugWeaponMuzzles") and
			(id == "machine_gun" or id == "laser_cannon") then visualMuzzle(player.UserId, id) else nil
		local barrel = attachment and attachment.Parent
		if not attachment or not barrel or not barrel:IsA("BasePart") then
			if marker then marker:Destroy(); marker = nil end
			return
		end
		if not marker then
			local dot = Instance.new("SphereHandleAdornment")
			dot.Name = "MuzzleDebug"
			dot.Radius = 0.065
			dot.AlwaysOnTop = true
			dot.ZIndex = 3
			dot.Parent = playerGui
			marker = dot
		end
		marker.Adornee = barrel
		marker.CFrame = attachment.CFrame
		marker.Color3 = if id == "laser_cannon" then Color3.fromRGB(38, 255, 245) else Color3.fromRGB(255, 214, 73)
	end)
end

remote.OnClientEvent:Connect(function(event: string, userId: number, shotId: string, kind: string,
	origin: Vector3, finish: Vector3, impact: boolean, details: { Vector3 } | number?, worldMuzzle: Vector3?)
	if event ~= "fx" then
		return
	end
	local weapon = Weapons.ById[shotId]
	if not weapon then
		return
	end

	local ended = kind == "blast" or kind == "impact" or kind == "expire"
	local muzzle: Vector3? = nil
	if ended and typeof(details) == "number" then
		Effects.endFlight(details, if impact then finish else nil)
	elseif kind ~= "swing" then
		local attachment = visualMuzzle(userId, shotId)
		muzzle = if attachment then attachment.WorldPosition else worldMuzzle
		if muzzle then
			if kind == "beam" then
				Effects.beam(userId, muzzle, finish, weapon.interval, function()
					local current = visualMuzzle(userId, shotId)
					return if current then current.WorldPosition else nil
				end)
			elseif kind == "trace" and typeof(details) == "table" then
				for _, pelletEnd in details do
					Effects.trace(muzzle, pelletEnd, shotId == "machine_gun")
				end
				Effects.flash(muzzle)
			elseif kind == "launch" and typeof(details) == "number" and weapon.projectileSpeed then
				Effects.launch(details, muzzle, origin, finish, weapon.projectileSpeed, weapon.blastRadius ~= nil)
				Effects.flash(muzzle)
			end
		end
	end
	if impact then
		Effects.impact(finish, weapon.color, if kind == "blast" then weapon.blastRadius else nil, kind == "beam")
		if kind == "blast" then Effects.sound(Presentation.id("Blast"), finish) end
	end
	if not ended then
		local sound = Presentation.id("Weapon_" .. shotId) or weapon.sound
		Effects.sound(sound, muzzle or origin)
		if userId == player.UserId and shotId == id then
			local timing = weapon.interval
			local modified = player:GetAttribute("Stat_MeleeCooldown")
			if weapon.mode == "Melee" and typeof(modified) == "number" then
				timing = math.max(0.08, timing + modified - Combat.Cooldown)
			end
			animate(weapon, timing)
		end
	end
end)
