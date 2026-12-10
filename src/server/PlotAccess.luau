--!strict

local PhysicsService = game:GetService("PhysicsService")
local Config = require(game:GetService("ReplicatedStorage").FactoryShared.PlotConfig)
local Access = {}

function Access.start()
	for _, name in { Config.CharacterGroup, Config.QueryGroup } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(Config.CharacterGroup, Config.CharacterGroup, false)
	PhysicsService:CollisionGroupSetCollidable(Config.QueryGroup, Config.CharacterGroup, false)
end

function Access.configurePart(item: Instance)
	if item:IsA("BasePart") then
		item.CollisionGroup = Config.CharacterGroup
	end
end

function Access.contains(center: Vector3, point: Vector3): boolean
	local offset = point - center
	return offset.Y > -math.huge and offset.Y < math.huge
		and math.abs(offset.X) < Config.Spacing.X / 2 and math.abs(offset.Z) < Config.Spacing.Y / 2
end

return Access
