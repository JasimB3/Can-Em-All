--!strict
local Catalog = require(script.Parent.UpgradeCatalog)

local function layout()
	local depth: { [string]: number } = {}
	local function level(node: Catalog.Node): number
		if depth[node.id] then return depth[node.id] end
		local result = 1
		for _, id in node.requires do
			local parent = Catalog.ById[id]
			if parent.branch == node.branch then result = math.max(result, level(parent) + 1) end
		end
		depth[node.id] = result
		return result
	end
	local positions: { [string]: Vector2 } = {}
	local regions: { [string]: { start: Vector2, size: Vector2 } } = {}
	local groups = {}
	for _, branch in Catalog.Branches do
		local rows: { { Catalog.Node } } = {}
		local width = 0
		for _, node in Catalog.List do
			if node.branch == branch.id then
				local index = level(node)
				rows[index] = rows[index] or {}
				table.insert(rows[index], node)
				width = math.max(width, #rows[index])
			end
		end
		if width == 0 then continue end
		for _, row in rows do
			table.sort(row, function(a, b)
				local ap, bp = Catalog.ById[a.requires[1]], Catalog.ById[b.requires[1]]
				local ax, bx = if ap and ap.branch == a.branch then ap.position.X else a.position.X,
					if bp and bp.branch == b.branch then bp.position.X else b.position.X
				return if ax == bx then a.id < b.id else ax < bx
			end)
		end
		table.insert(groups, { id = branch.id, rows = rows, size = Vector2.new(math.max(315, width * 142 + 30), #rows * 124 + 62) })
	end
	local y = 35
	for first = 1, #groups, 3 do
		local x, height = 35, 0
		for index = first, math.min(first + 2, #groups) do
			local cluster = groups[index]
			regions[cluster.id] = { start = Vector2.new(x, y), size = cluster.size }
			for rowIndex, row in cluster.rows do
				for column, node in row do
					positions[node.id] = Vector2.new(x + cluster.size.X / 2 + (column - (#row + 1) / 2) * 142,
						y + 95 + (rowIndex - 1) * 124)
				end
			end
			x += cluster.size.X + 34
			height = math.max(height, cluster.size.Y)
		end
		y += height + 38
	end
	return positions, regions
end

return layout
