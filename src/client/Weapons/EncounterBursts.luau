--!strict
local Tags = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Palette = require(Shared.EncounterEffectPalette)

local Bursts = {}

function Bursts.start()
	local nextBudget, available = 0, 0
	local styles: { [string]: { tint: Color3, particles: number, speed: number } } = Palette.Styles
	Tags:GetInstanceAddedSignal("EncounterEffectActive"):Connect(function(cue)
		local camera = workspace.CurrentCamera
		local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not camera or not gui or gui:GetAttribute("Journey_reduced") then return end
		local point = cue:GetAttribute("EffectPoint")
		local name = cue:GetAttribute("EncounterEffectStyle")
		local radius = cue:GetAttribute("EffectSize")
		if typeof(point) ~= "Vector3" or typeof(name) ~= "string" or typeof(radius) ~= "number"
			or (camera.CFrame.Position - point).Magnitude > 105 then return end
		local style = styles[name]
		if not style then return end
		local now = os.clock()
		if now >= nextBudget then nextBudget, available = now + 0.25, 5 end
		if available <= 0 then return end
		available -= 1
		local anchor = Instance.new("Part")
		anchor.Name, anchor.Size, anchor.Position = "LocalEncounterBurst", Vector3.one * math.clamp(radius, 0.5, 5), point + Vector3.yAxis * 0.32
		anchor.Transparency, anchor.Anchored = 1, true
		anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
		local sparks = Instance.new("ParticleEmitter")
		sparks.Enabled, sparks.Texture = false, "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(style.tint:Lerp(Color3.new(1, 1, 1), 0.4), style.tint)
		sparks.LightEmission = 0.5
		sparks.Speed, sparks.Lifetime = NumberRange.new(style.speed * 0.5, style.speed), NumberRange.new(0.25, 0.54)
		sparks.Acceleration = Vector3.new(0, -18, 0)
		sparks.SpreadAngle, sparks.RotSpeed = Vector2.new(58, 58), NumberRange.new(-160, 160)
		sparks.Size = NumberSequence.new(0.31, 0.01)
		sparks.Parent, anchor.Parent = anchor, workspace
		sparks:Emit(style.particles)
		Debris:AddItem(anchor, 0.65)
	end)
end

return Bursts
