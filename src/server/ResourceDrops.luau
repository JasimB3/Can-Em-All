--!strict

local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config.Factory)
local SourcedVisuals = require(script.Parent.SourcedVisuals)
local Products = require(game:GetService("ReplicatedStorage").FactoryShared.ProductVariants)
local Variants = require(script.Parent.ResourceVariants)

type Pile = { part: Part, units: number }
type Cell = { [string]: Pile }
local Drops = {}
Drops.__index = Drops

function Drops.new(parent: Instance, groundY: number)
	assert(Config.ResourceCellSize > 0, "Resource cell size must be positive")
	assert(Config.UnitsPerCreature >= 0 and Config.UnitsPerCreature % 1 == 0, "Invalid resource yield")
	local folder = Instance.new("Folder")
	folder.Name = "Resources"
	folder.Parent = parent

	return setmetatable({
		folder = folder, groundY = groundY,
		piles = {} :: { [string]: Cell },
	}, Drops)
end

export type Service = typeof(Drops.new(nil :: any, 0))

local function createPart(position: Vector3, variant: string): Part
	local part = Instance.new("Part")
	part.Name = "Resource"
	part.Shape = Enum.PartType.Ball
	part.Size = Config.ResourceSize
	part.Position = position
	part.Color = Variants.color(variant)
	part:SetAttribute("ResourceVariant", variant)
	local shiny = Products.isShiny(variant)
	part.Material = if shiny then Enum.Material.Metal else Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	if SourcedVisuals.attach("SourcedResource", part, Config.ResourceSize, CFrame.identity,
		part.Color, if shiny then Enum.Material.Metal else Enum.Material.SmoothPlastic) then
		part.Transparency = 1
	end
	return part
end

local function cellIndex(coordinate: number): number
	return math.floor(coordinate / Config.ResourceCellSize)
end

local function cellKey(x: number, z: number): string
	return x .. ":" .. z
end

function Drops.add(self: Service, position: Vector3, amount: number, returnedPart: Part?, variant: string?)
	if amount <= 0 then
		return
	end

	local id = Variants.id(if returnedPart then returnedPart:GetAttribute("ResourceVariant") else variant)
	local key = cellKey(cellIndex(position.X), cellIndex(position.Z))
	local cell = self.piles[key] or {}
	local pile = cell[id]
	if pile then
		pile.units += amount
		pile.part:SetAttribute("Units", pile.units)
		if returnedPart then
			returnedPart:Destroy()
		end
		return
	end

	local ground = Vector3.new(position.X, self.groundY + Config.ResourceSize.Y / 2, position.Z)
	local part = returnedPart or createPart(ground, id)
	part.Position = ground
	part:SetAttribute("Units", amount)
	cell[id] = { part = part, units = amount }
	self.piles[key] = cell
	part.Parent = self.folder
end

function Drops.claim(self: Service, origin: Vector3, range: number, sightParams: RaycastParams): (Part?, Vector3?)
	local closestKey: string? = nil
	local closestVariant: string? = nil
	local closest: Pile? = nil
	local bestDistance = range
	for x = cellIndex(origin.X - range), cellIndex(origin.X + range) do
		for z = cellIndex(origin.Z - range), cellIndex(origin.Z + range) do
			local key = cellKey(x, z)
			local cell = self.piles[key]
			if cell then
				for id, pile in cell do
					local offset = pile.part.Position - origin
					local distance = offset.Magnitude
					if distance <= bestDistance and not Workspace:Raycast(origin, offset, sightParams) then
						closestKey, closestVariant, closest, bestDistance = key, id, pile, distance
					end
				end
			end
		end
	end

	if not closest or not closestKey or not closestVariant then
		return nil, nil
	end
	local position = closest.part.Position
	if closest.units == 1 then
		local cell = self.piles[closestKey]
		cell[closestVariant] = nil
		if next(cell) == nil then self.piles[closestKey] = nil end
		return closest.part, position
	end

	closest.units -= 1
	closest.part:SetAttribute("Units", closest.units)
	local part = createPart(position, Variants.id(closest.part:GetAttribute("ResourceVariant")))
	part:SetAttribute("Units", 1)
	part.Parent = self.folder
	return part, position
end

return Drops
