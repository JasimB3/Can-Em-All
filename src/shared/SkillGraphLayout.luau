--!strict
local Abilities = require(script.Parent.AbilityCatalog)
local Catalog = require(script.Parent.UpgradeCatalog)

local Groups = {
	{ name = "Combat & readiness", branches = { "Combat", "Survival", "Abilities" } },
	{ name = "Field collection", branches = { "Vacuum", "Creatures", "Pets" } },
	{ name = "Factory operations", branches = { "Factory", "Automation", "Economy" } },
	{ name = "Advanced progression", branches = { "Bosses", "Expeditions", "Research", "Mutations" } },
}

local function branchOf(node: Catalog.Node): string
	return if node.unlock and node.unlock.ability then "Abilities" else node.branch
end

local function layout()
	local positions: { [string]: Vector2 } = {}
	local regions: { [string]: { start: Vector2, size: Vector2 } } = {}
	local rowsByBranch: { [string]: { { Catalog.Node } } } = {}
	local subtrees: { [string]: { start: Vector2, size: Vector2, title: string } } = {}
	local depth: { [string]: number } = {}
	local function level(node: Catalog.Node): number
		if depth[node.id] then return depth[node.id] end
		local result = 1
		for _, id in node.requires do
			local parent = Catalog.ById[id]
			if branchOf(parent) == branchOf(node) then result = math.max(result, level(parent) + 1) end
		end
		depth[node.id] = result
		return result
	end
	for _, node in Catalog.List do
		local branch = branchOf(node)
		local rows = rowsByBranch[branch] or {}
		rowsByBranch[branch] = rows
		local row = level(node)
		rows[row] = rows[row] or {}
		table.insert(rows[row], node)
	end
	local x = 30
	for _, group in Groups do
		local y, groupWidth = 30, 0
		for _, branch in group.branches do
			local rows = rowsByBranch[branch]
			if not rows then continue end
						if branch == "Abilities" then
				local lanes: { [string]: { { Catalog.Node } } } = {}
				for _, row in rows do
					for _, node in row do
						local id = assert(node.unlock and node.unlock.ability)
						if not lanes[id] then lanes[id] = {} end
						local pathIndex = tonumber(node.id:match("_path_(%d+)$"))
						local level = if pathIndex == 5 then 5 elseif pathIndex and pathIndex >= 3 then 4
							elseif pathIndex then 3 elseif node.id:match("_tuning$") then 2 else 1
						local family = lanes[id]
						family[level] = family[level] or {}
						table.insert(family[level], node)
					end
				end
				local order: { string } = {}
				for id in lanes do if Abilities[id] then table.insert(order, id) end end
				table.sort(order, function(a, b)
					local left, right = Abilities[a], Abilities[b]
					return if left.branch == right.branch then left.name < right.name else left.branch < right.branch
				end)
				local start = Vector2.new(x, y)
				for index, id in order do
					local origin = start + Vector2.new(18 + (index - 1) % 3 * 317, 52 + math.floor((index - 1) / 3) * 662)
					subtrees[id] = { start = origin, size = Vector2.new(299, 650), title = Abilities[id].name }
					for row, nodes in lanes[id] do
						table.sort(nodes, function(a, b) return a.id < b.id end)
						for rank, node in nodes do
							positions[node.id] = origin + Vector2.new(149 + (rank - (#nodes + 1) / 2) * 142, 79 + (row - 1) * 124)
						end
					end
				end
				local slotY = 52 + math.ceil(#order / 3) * 662
				local slotOrigin = start + Vector2.new(18, slotY)
				subtrees.slot_capacity = { start = slotOrigin, size = Vector2.new(299, 276), title = "Ability slots" }
				for index, id in { "ability_second_slot", "ability_third_slot" } do
					positions[id] = slotOrigin + Vector2.new(149, 79 + (index - 1) * 124)
				end
				local size = Vector2.new(970, slotY + 290)
				regions[branch] = { start = start, size = size }
				y += size.Y + 24
				groupWidth = math.max(groupWidth, size.X)
				continue
			end
			local width = 0
			local lanes: { [string]: number } = {}
			for rowIndex, row in rows do
				table.sort(row, function(a, b)
					local function key(node: Catalog.Node): number
						local sum, count = 0, 0
						for _, id in node.requires do
							if lanes[id] then sum += lanes[id]; count += 1 end
						end
						return if count > 0 then sum / count else node.position.X / 142
					end
					local ax, bx = key(a), key(b)
					return if ax == bx then a.id < b.id else ax < bx
				end)
				width = math.max(width, #row)
				for index, node in row do lanes[node.id] = index - (#row + 1) / 2 end
			end
			local size = Vector2.new(math.max(315, width * 142 + 30), #rows * 124 + 62)
			regions[branch] = { start = Vector2.new(x, y), size = size }
			for rowIndex, row in rows do
				for _, node in row do
					positions[node.id] = Vector2.new(x + size.X / 2 + lanes[node.id] * 142, y + 95 + (rowIndex - 1) * 124)
				end
			end
			y += size.Y + 24
			groupWidth = math.max(groupWidth, size.X)
		end
		x += groupWidth + 42
	end
	return positions, regions, subtrees
end

return { layout = layout, branchOf = branchOf, groups = Groups }
