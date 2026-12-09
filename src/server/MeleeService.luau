--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.FactoryShared.CombatConfig)
local CreatureService = require(script.Parent.CreatureService)
local CreatureConfig = require(script.Parent.Config.Creatures)
local Upgrades = require(script.Parent.UpgradeService)

local MeleeService = {}

local function findTarget(creatures: CreatureService.Service, origin: Vector3,
	direction: Vector3, range: number, params: RaycastParams): BasePart?
	local reach = direction * range
	local direct = Workspace:Raycast(origin, reach, params)
	if direct and creatures:contains(direct.Instance) then
		return direct.Instance
	end

	if Config.AimAssistRadius <= 0 then
		return nil
	end
	local assisted = Workspace:Spherecast(origin, Config.AimAssistRadius, reach, params)
	if not assisted or not creatures:contains(assisted.Instance)
		or (assisted.Position - origin).Magnitude > range then
		return nil
	end

	-- The wider sweep only acquires candidates. The final ray still checks cover.
	local sight = Workspace:Raycast(origin, assisted.Instance.Position - origin, params)
	if sight and sight.Instance == assisted.Instance then
		return assisted.Instance
	end
	return nil
end

function MeleeService.start(remote: RemoteEvent, creatures: CreatureService.Service)
	local lastSwing: { [Player]: number } = {}

	Players.PlayerRemoving:Connect(function(player)
		lastSwing[player] = nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, direction: unknown)
		local now = os.clock()
		if now - (lastSwing[player] or -math.huge) < Upgrades.stat(player, "MeleeCooldown") then
			return
		end
		lastSwing[player] = now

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
		local target = findTarget(creatures, head.Position, direction.Unit, Upgrades.stat(player, "MeleeRange"), params)
		if target then
			local health = creatures:damage(target, Upgrades.stat(player, "MeleeDamage"), head.Position, player)
			if health ~= nil then
				remote:FireClient(player, if health > 0 then target else nil, health, CreatureConfig.MaxHealth)
			end
		end
	end)
end

return MeleeService
