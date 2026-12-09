--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.FactoryShared.CombatConfig)
local CreatureService = require(script.Parent.CreatureService)
local CreatureConfig = require(script.Parent.Config.Creatures)

local MeleeService = {}

function MeleeService.start(remote: RemoteEvent, feedback: RemoteEvent, creatures: CreatureService.Service)
	local nextSwing: { [Player]: number } = {}

	Players.PlayerRemoving:Connect(function(player)
		nextSwing[player] = nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, direction: unknown)
		local now = os.clock()
		if now < (nextSwing[player] or 0) then
			return
		end
		nextSwing[player] = now + Config.Cooldown

		if typeof(direction) ~= "Vector3" then
			return
		end
		local magnitude = direction.Magnitude
		if not (magnitude > 0 and magnitude < math.huge) then
			return
		end

		local character = player.Character
		if not character or not character:IsDescendantOf(Workspace) then
			return
		end

		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local head = character:FindFirstChild("Head")
		local tool = character:FindFirstChild(Config.ToolName)
		if not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart")
			or not tool or not tool:IsA("Tool") then
			return
		end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		params.IgnoreWater = true
		local hit = Workspace:Raycast(head.Position, direction.Unit * Config.Range, params)
		if hit and hit.Instance:IsA("BasePart") then
			local health = creatures:damage(hit.Instance, Config.Damage, head.Position)
			if health ~= nil then
				feedback:FireClient(player, if health > 0 then hit.Instance else nil,
					health, CreatureConfig.MaxHealth)
			end
		end
	end)
end

return MeleeService
