--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local config = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("CombatConfig") :: ModuleScript)
local swing = ReplicatedStorage:WaitForChild("FactorySwing") :: RemoteEvent
local tool = script.Parent :: Tool
local handle = tool:WaitForChild("Handle") :: BasePart
local presentation = require(script.Parent.PresentationConfig)
local healthBar = require(script.Parent.HealthBar)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
local lastSwing = -math.huge

local grip: JointInstance? = nil
local restingC0 = CFrame.identity
local gripTween: Tween? = nil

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

local function animateSwing(character: Model, cooldown: number)
	resetGrip()
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local joint = hand and hand:FindFirstChild("RightGrip")
	if not joint or not joint:IsA("JointInstance") or joint.Part1 ~= handle then
		return
	end

	grip = joint
	local rest = joint.C0
	restingC0 = rest
	local strike = TweenService:Create(joint,
		TweenInfo.new(cooldown * presentation.StrikeCooldownFraction, Enum.EasingStyle.Quad),
		{ C0 = rest * presentation.StrikeRotation })
	gripTween = strike
	strike.Completed:Once(function(state)
		if state ~= Enum.PlaybackState.Completed or gripTween ~= strike or not joint.Parent then
			return
		end
		local recovery = TweenService:Create(joint,
			TweenInfo.new(cooldown * presentation.RecoveryCooldownFraction, Enum.EasingStyle.Quad),
			{ C0 = rest })
		gripTween = recovery
		recovery:Play()
	end)
	strike:Play()
end

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
aimParams.IgnoreWater = true

local function attack()
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local now = os.clock()
	local cooldown = player:GetAttribute("Stat_MeleeCooldown") or config.Cooldown
	if not camera or not character or tool.Parent ~= character or not tool.Enabled
		or playerGui:GetAttribute("FactorySkillTreeOpen") or now - lastSwing < cooldown then
		return
	end
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end

	lastSwing = now
	local center = camera.ViewportSize / 2
	local aim = camera:ViewportPointToRay(center.X, center.Y)
	local range = player:GetAttribute("Stat_MeleeRange") or config.Range
	local rayLength = range + (aim.Origin - head.Position).Magnitude
	aimParams.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(aim.Origin, aim.Direction * rayLength, aimParams)
	local aimPoint = if hit then hit.Position else aim.Origin + aim.Direction * rayLength

	-- Gameplay requests go out even if the local rig has no usable grip joint.
	swing:FireServer(aimPoint - head.Position)
	animateSwing(character, cooldown)
end

tool.Activated:Connect(attack)
local mouseInput = UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		attack()
	end
end)

healthBar.connect(swing, playerGui, tool)
local reticle: ScreenGui? = nil

local function removeReticle()
	if reticle then
		reticle:Destroy()
		reticle = nil
	end
end

local function showReticle()
	removeReticle()

	local gui = Instance.new("ScreenGui")
	gui.Name = "MeleeReticle"
	gui.ScreenInsets = Enum.ScreenInsets.None

	local dot = Instance.new("Frame")
	dot.Name = "AimPoint"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(5, 5)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BorderColor3 = Color3.new(0, 0, 0)
	dot.Parent = gui

	reticle = gui
	gui.Parent = playerGui
end

tool.Equipped:Connect(showReticle)
if player.Character and tool.Parent == player.Character then
	showReticle()
end
tool.Unequipped:Connect(function()
	resetGrip()
	removeReticle()
end)
tool.Destroying:Connect(function()
	mouseInput:Disconnect()
	resetGrip()
	removeReticle()
end)
