--!strict

local Presentation = require(game:GetService("ReplicatedStorage"):WaitForChild("FactoryShared"):WaitForChild("PresentationAssets") :: ModuleScript)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Catalog = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("UpgradeCatalog") :: ModuleScript)

local Weapons = require(ReplicatedStorage.FactoryShared.WeaponCatalog)
local Variants = require(ReplicatedStorage.FactoryShared.CreatureVariants)
local Machines = require(ReplicatedStorage.FactoryShared.AutomationCatalog)

local MenuFocus = require(script.Parent.MenuFocus)
local Tree = {}

local palette = {
	background = Color3.fromRGB(13, 24, 43),
	panel = Color3.fromRGB(29, 40, 54),
	button = Color3.fromRGB(55, 74, 98),
	text = Color3.fromRGB(242, 247, 252),
	subtle = Color3.fromRGB(173, 190, 207),
	edge = Color3.fromRGB(79, 105, 132),
	purchased = Color3.fromRGB(40, 93, 70),
	available = Color3.fromRGB(43, 81, 130),
	unaffordable = Color3.fromRGB(103, 75, 39),
	locked = Color3.fromRGB(51, 57, 71),
}

local nodeSize = Vector2.new(172, 62)
local minimumZoom = 0.14
local maximumZoom = 1.6
local zoomStep = 1.2

local Biomes = require(game:GetService("ReplicatedStorage").FactoryShared.BiomeCatalog)

local function frame(parent: Instance, name: string, color: Color3): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

local function label(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = Enum.Font.GothamMedium
	item.Text = text
	item.TextSize = size
	item.TextColor3 = color
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Parent = parent
	return item
end

local function button(parent: Instance, text: string): TextButton
	local item = Instance.new("TextButton")
	item.BackgroundColor3 = palette.button
	item.BorderSizePixel = 0
	item.Font = Enum.Font.GothamBold
	item.Text = text
	item.TextColor3 = palette.text
	item.TextSize = 15
	item.Parent = parent
	return item
end

function Tree.mount(gui: ScreenGui, player: Player, owned: Folder, remote: RemoteEvent): () -> ()
	local menu = frame(gui, "SkillTree", palette.background)
	menu.Size = UDim2.fromScale(1, 1)
	menu.Visible = false
	menu.Active = true
	menu.ZIndex = 5

	local title = label(menu, "Skill tree", 24, palette.text)
	title.Position = UDim2.fromOffset(18, 10)
	title.Size = UDim2.fromOffset(150, 34)
	local hint = label(menu, "Drag to pan   •   Scroll or + / − to zoom", 14, palette.subtle)
	hint.Position = UDim2.fromOffset(177, 10)
	hint.Size = UDim2.new(1, -410, 0, 34)

	local wallet = label(menu, "", 17, palette.text)
	wallet.AnchorPoint = Vector2.new(1, 0)
	wallet.Position = UDim2.new(1, -110, 0, 12)
	wallet.Size = UDim2.fromOffset(112, 29)
	wallet.TextXAlignment = Enum.TextXAlignment.Right
	local close = button(menu, "Close  [K]")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 11)
	close.Size = UDim2.fromOffset(90, 34)
	close.Modal = true

	local viewport = frame(menu, "TreeViewport", Color3.fromRGB(23, 32, 46))
	viewport.Active = true
	viewport.ClipsDescendants = true
	local canvas = frame(viewport, "Graph", palette.background)
	canvas.BackgroundTransparency = 1
	canvas.Size = UDim2.fromOffset(1, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = canvas

	local detail = frame(menu, "UpgradeDetails", palette.panel)
	local details = Instance.new("ScrollingFrame")
	details.Size = UDim2.new(1, -24, 1, -56)
	details.Position = UDim2.fromOffset(12, 8)
	details.BackgroundTransparency = 1
	details.BorderSizePixel = 0
	details.CanvasSize = UDim2.fromOffset(0, 0)
	details.AutomaticCanvasSize = Enum.AutomaticSize.Y
	details.ScrollingDirection = Enum.ScrollingDirection.Y
	details.ScrollBarThickness = 5
	details.Parent = detail
	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 9)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = details

	local function detailRow(text: string, size: number, color: Color3, order: number): TextLabel
		local item = label(details, text, size, color)
		item.LayoutOrder = order
		item.Size = UDim2.new(1, -7, 0, 22)
		item.AutomaticSize = Enum.AutomaticSize.Y
		item.TextWrapped = true
		return item
	end

	local name = detailRow("Select an upgrade", 21, palette.text, 1)
	local description = detailRow("", 15, palette.subtle, 2)
	local effect = detailRow("", 15, palette.text, 3)
	local prerequisites = detailRow("", 14, palette.subtle, 4)
	local price = detailRow("", 16, palette.text, 5)
	local status = detailRow("", 14, palette.subtle, 6)
	local buy = button(detail, "Select an upgrade")
	buy.Position = UDim2.new(0, 12, 1, -42)
	buy.Size = UDim2.new(1, -24, 0, 32)

	local controls = frame(menu, "ZoomControls", palette.panel)
	controls.Size = UDim2.fromOffset(340, 37)
	local zoomOut = button(controls, "−")
	zoomOut.Size = UDim2.fromOffset(32, 31)
	zoomOut.Position = UDim2.fromOffset(3, 3)
	local resetView = button(controls, "Fit")
	resetView.Size = UDim2.fromOffset(32, 31)
	resetView.Position = UDim2.fromOffset(37, 3)
	local zoomIn = button(controls, "+")
	zoomIn.Size = UDim2.fromOffset(32, 31)
	zoomIn.Position = UDim2.fromOffset(71, 3)

	local branchFinder = button(controls, "Next branch")
	branchFinder.Size, branchFinder.Position = UDim2.fromOffset(102, 31), UDim2.fromOffset(106, 3)
	local search = Instance.new("TextBox")
	search.PlaceholderText, search.Text, search.ClearTextOnFocus = "Find upgrade", "", false
	search.BackgroundColor3, search.TextColor3, search.Font, search.TextSize = palette.background, palette.text, Enum.Font.GothamMedium, 14
	search.Size, search.Position, search.Parent = UDim2.fromOffset(116, 31), UDim2.fromOffset(214, 3), controls

	local selected: Catalog.Node? = nil
	local requesting = false
	local pendingNode: string? = nil
	local requestNumber = 0
	local playerGui = assert(gui.Parent)
	local zoom, offset = 1, Vector2.zero
	local graphMin = Vector2.new(math.huge, math.huge)
	local graphMax = Vector2.new(-math.huge, -math.huge)
	local branchTop: { [string]: number } = {}
	local branchBottom: { [string]: number } = {}
	local branchColors: { [string]: Color3 } = {}
	local buttons: { [string]: TextButton } = {}
	local outlines: { [string]: UIStroke } = {}
	local connections: { { line: Frame, first: string, last: string } } = {}
	local captions: { [string]: TextLabel } = {}

	for _, node in Catalog.List do
		graphMin = Vector2.new(math.min(graphMin.X, node.position.X - nodeSize.X / 2),
			math.min(graphMin.Y, node.position.Y - nodeSize.Y / 2 - 48))
		graphMax = Vector2.new(math.max(graphMax.X, node.position.X + nodeSize.X / 2),
			math.max(graphMax.Y, node.position.Y + nodeSize.Y / 2))
		branchTop[node.branch] = math.min(branchTop[node.branch] or math.huge, node.position.Y - nodeSize.Y / 2)
		branchBottom[node.branch] = math.max(branchBottom[node.branch] or -math.huge, node.position.Y + nodeSize.Y / 2)
		for _, prerequisite in node.requires do
			local other = Catalog.ById[prerequisite]
			local delta = node.position - other.position
			local mid = (node.position + other.position) / 2
			local line = frame(canvas, "Prerequisite", palette.edge)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Position = UDim2.fromOffset(mid.X, mid.Y)
			line.Size = UDim2.fromOffset(delta.Magnitude, 3)
			line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			table.insert(connections, { line = line, first = prerequisite, last = node.id })
		end
	end

	canvas.Size = UDim2.fromOffset(math.max(1, graphMax.X), math.max(1, graphMax.Y))

	for _, branch in Catalog.Branches do
		branchColors[branch.id] = branch.color
		local top = branchTop[branch.id]
		if top then
			local caption = label(canvas, branch.id, 23, branch.color)
			caption.Position = UDim2.fromOffset(graphMin.X, top - 34)
			caption.Size = UDim2.fromOffset(200, 28)
			local rule = frame(canvas, "BranchRule", branch.color)
			rule.Position = UDim2.fromOffset(graphMin.X, branchBottom[branch.id] + 8)
			rule.Size = UDim2.fromOffset(graphMax.X - graphMin.X, 2)
			rule.BackgroundTransparency = 0.6
		end
	end

	local function money(): number
		if player:GetAttribute("DevInfiniteMoney") then
			return math.huge
		end
		local balance = player:GetAttribute("Money")
		return if typeof(balance) == "number" then balance else 0
	end

	local function state(node: Catalog.Node, balance: number): (string, Color3)
		if owned:GetAttribute(node.id) then
			return if node.rank and node.rank.level == node.rank.maximum then "Maxed" else "Purchased", palette.purchased
		end
		local milestone = node.unlock and node.unlock.milestone
		if milestone then
			local progress = player:GetAttribute(milestone.attribute)
			local value = if typeof(progress) == "number" then progress elseif progress == true then 1 else 0
			if value < milestone.minimum then return "Locked", palette.locked end
		end
		if node.biome and player:GetAttribute("FacilityUnlocked_" .. node.biome) ~= true then return "Locked", palette.locked end
		if (player:GetAttribute("AscensionCount") :: number? or 0) < (node.ascension or 0) then return "Locked", palette.locked end
		if (player:GetAttribute("PrestigeCount") :: number? or 0) < (node.prestige or 0) then return "Locked", palette.locked end
		for _, prerequisite in node.requires do
			if not owned:GetAttribute(prerequisite) then
				return "Locked", palette.locked
			end
		end
		if balance < node.price then
			return "Unaffordable", palette.unaffordable
		end
		return "Available", palette.available
	end

	local function updateDetails()
		local node = selected
		if not node then
			buy.Active = false
			return
		end

		local changes = {}
		for key, amount in node.effects do
			local meta = Catalog.Stats[key]
			local prefix = if amount > 0 then "+" else ""
			table.insert(changes, meta.label .. "  " .. prefix .. tostring(amount) .. meta.unit)
		end
		local unlock = node.unlock
		if unlock then
			if unlock.weapon then
				table.insert(changes, "Weapon: " .. Weapons.ById[unlock.weapon].name)
			end
			if unlock.machine then
				table.insert(changes, "Machine: " .. Machines[unlock.machine])
			end
			if unlock.variant then
				local variant = Variants.ById[unlock.variant]
				table.insert(changes, string.format("Your plot spawn pool: %s (weight %g)", variant.name, variant.weight))
			end
			for id, weight in unlock.weights or {} do
				table.insert(changes, string.format("%s spawn weight  +%g", Variants.ById[id].name, weight))
			end
		end
		table.sort(changes)
		local required = {}
		if node.unlock and node.unlock.milestone then table.insert(required, node.unlock.milestone.label) end
		if node.prestige then table.insert(required, "Prestige " .. node.prestige) end
		if node.biome then table.insert(required, Biomes.ById[node.biome].name) end
		if node.ascension then table.insert(required, "Ascension " .. node.ascension) end
		for _, id in node.requires do
			local check = if owned:GetAttribute(id) then " (purchased)" else ""
			table.insert(required, Catalog.ById[id].name .. check)
		end
		local current, color = state(node, money())
		name.Text = node.name
		name.TextColor3 = branchColors[node.branch]
		description.Text = node.description
		if node.rank then
			local rank = node.rank
			local nextRank = Catalog.ById[rank.family .. "_" .. (rank.level + 1)]
			description.Text ..= string.format("\nRank %d / %d", rank.level, rank.maximum)
			if nextRank then
				for key, amount in nextRank.effects do
					local meta = Catalog.Stats[key]
					description.Text ..= string.format("\nNext rank  %+.2g%s · $%d", amount, meta.unit, nextRank.price)
				end
			end
		end
		effect.Text = "Effects\n" .. table.concat(changes, "\n")
		prerequisites.Text = "Prerequisites\n" .. (if #required > 0 then table.concat(required, "\n") else "None")
		price.Text = string.format("Price  $%d", node.price)
		buy.Active = current == "Available" and not requesting
		buy.AutoButtonColor = buy.Active
		buy.BackgroundColor3 = color
		buy.Text = if requesting then "Purchasing…" elseif current == "Available" then "Buy upgrade" else current
	end

	local maxButtons: { [string]: TextButton } = {}
	local function refresh()
		local balance = money()
		wallet.Text = if balance == math.huge then "∞ (DEV)" else string.format("$%d", balance)
		local remaining: { [string]: boolean } = {}
		for id, nodeButton in buttons do
			local current, color = state(Catalog.ById[id], balance)
			if current ~= "Purchased" and current ~= "Maxed" then
				remaining[Catalog.ById[id].branch] = true
			end
			nodeButton.BackgroundColor3 = color
			captions[id].Text = if current == "Purchased" or current == "Maxed" then current
				else string.format("%s  ·  $%d", current, Catalog.ById[id].price)
			local chosen = selected ~= nil and selected.id == id
			outlines[id].Enabled = chosen or current == "Available" or current == "Purchased" or current == "Maxed"
			outlines[id].Thickness = if chosen then 3 else 1.5
			outlines[id].Transparency = if chosen then 0 else 0.34
		end
		for _, connection in connections do
			local finished = owned:GetAttribute(connection.first) and owned:GetAttribute(connection.last)
			connection.line.BackgroundColor3 = if finished then branchColors[Catalog.ById[connection.last].branch] else palette.edge
			connection.line.BackgroundTransparency = if finished then 0 else 0.5
		end
		for branch, maxButton in maxButtons do
			local unfinished = remaining[branch] == true
			maxButton.Text = if unfinished then "Max " .. branch else branch .. " maxed"
			maxButton.Active = unfinished
			maxButton.AutoButtonColor = unfinished
			maxButton.BackgroundColor3 = if unfinished then palette.button else palette.purchased
		end
		updateDetails()
	end

	if RunService:IsStudio() then
		task.spawn(function()
			local dev = ReplicatedStorage:WaitForChild("FactoryDevMaxBranch", 8)
			if not dev or not dev:IsA("RemoteEvent") then
				return
			end
			detailRow("Studio testing", 15, palette.text, 7)
			for i, branch in Catalog.Branches do
				local maxButton = button(details, "")
				maxButton.Name = "Max" .. branch.id
				maxButton.LayoutOrder = 7 + i
				maxButton.Size = UDim2.new(1, -8, 0, 29)
				maxButtons[branch.id] = maxButton
				maxButton.Activated:Connect(function()
					if maxButton.Active then
						dev:FireServer(branch.id)
					end
				end)
			end
			refresh()
		end)
	end

	if RunService:IsStudio() then
		task.spawn(function()
			local remote = ReplicatedStorage:WaitForChild("FactoryDevWipeProfile", 8)
			if not remote or not remote:IsA("RemoteEvent") then return end

			local wipe = button(details, "Wipe my test save")
			wipe.Name = "WipeTestSave"
			wipe.LayoutOrder = 8 + #Catalog.Branches
			wipe.Size = UDim2.new(1, -8, 0, 29)
			local confirmationUntil = 0
			local pending = false
			wipe.Activated:Connect(function()
				if pending then return end
				local now = os.clock()
				if now < confirmationUntil then
					pending = true
					wipe.Active = false
					wipe.Text = "Wiping test save…"
					remote:FireServer()
				else
					confirmationUntil = now + 6
					wipe.Text = "Confirm wipe and exit"
					task.delay(6, function()
						if not pending and os.clock() >= confirmationUntil then
							wipe.Text = "Wipe my test save"
						end
					end)
				end
			end)
		end)
	end

	for _, node in Catalog.List do
		local nodeButton = button(canvas, "")
		nodeButton.Name = node.id
		nodeButton.AnchorPoint = Vector2.new(0.5, 0.5)
		nodeButton.Position = UDim2.fromOffset(node.position.X, node.position.Y)
		nodeButton.Size = UDim2.fromOffset(nodeSize.X, nodeSize.Y)
		nodeButton.ZIndex = 2
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, if node.unlock then 16 else 8)
		round.Parent = nodeButton

		local caption = label(nodeButton, node.name, 16, palette.text)
		caption.Position = UDim2.fromOffset(8, 5)
		caption.Size = UDim2.new(1, -16, 0, 25)
		caption.TextTruncate = Enum.TextTruncate.AtEnd
		local iconId = Presentation.id("Branch_" .. node.branch)
		if iconId then
			local icon = Instance.new("ImageLabel")
			icon.Name = "BranchIcon"
			icon.Position = UDim2.fromOffset(8, 8)
			icon.Size = UDim2.fromOffset(18, 18)
			icon.BackgroundTransparency = 1
			icon.Image = iconId
			icon.ZIndex = caption.ZIndex
			icon.Parent = nodeButton
			caption.Position = UDim2.fromOffset(32, 5)
			caption.Size = UDim2.new(1, -40, 0, 25)
		end
		local summary = label(nodeButton, "", 13, palette.subtle)
		summary.Position = UDim2.fromOffset(8, 30)
		summary.Size = UDim2.new(1, -16, 0, 22)
		local outline = Instance.new("UIStroke")
		outline.Color = branchColors[node.branch]
		outline.Thickness = 3
		outline.Enabled = false
		outline.Parent = nodeButton

		buttons[node.id], captions[node.id], outlines[node.id] = nodeButton, summary, outline
		nodeButton.Activated:Connect(function()
			selected = node
			details.CanvasPosition = Vector2.zero
			status.Text = ""
			refresh()
		end)
	end

	local function applyView()
		canvas.Position = UDim2.fromOffset(offset.X, offset.Y)
		scale.Scale = zoom
	end

	local function zoomAt(factor: number, point: Vector2)
		local nextZoom = math.clamp(zoom * factor, minimumZoom, maximumZoom)
		offset = point - (point - offset) * (nextZoom / zoom)
		zoom = nextZoom
		applyView()
	end

	local function fit()
		local bounds = graphMax - graphMin
		local size = viewport.AbsoluteSize
		zoom = math.clamp(math.min((size.X - 42) / math.max(1, bounds.X),
			(size.Y - 68) / math.max(1, bounds.Y)), minimumZoom, 1)
		offset = (size - bounds * zoom) / 2 - graphMin * zoom
		applyView()
	end

	local function focusNode(node: Catalog.Node)
		selected = node
		zoom = math.max(0.62, zoom)
		offset = viewport.AbsoluteSize / 2 - node.position * zoom
		applyView()
		details.CanvasPosition = Vector2.zero
		refresh()
	end
	local branchIndex = 0
	branchFinder.Activated:Connect(function()
		branchIndex = branchIndex % #Catalog.Branches + 1
		local branch = Catalog.Branches[branchIndex].id
		branchFinder.Text = branch
		for _, node in Catalog.List do
			if node.branch == branch then focusNode(node); break end
		end
	end)
	search.FocusLost:Connect(function(enter)
		if not enter then return end
		local query = search.Text:lower()
		if #query == 0 then return end
		for _, node in Catalog.List do
			if node.name:lower():find(query, 1, true) then focusNode(node); return end
		end
		status.Text = "No upgrade matched."
	end)

	local function layout()
		local narrow = menu.AbsoluteSize.X < 680
		hint.Visible = not narrow
		viewport.Position = UDim2.fromOffset(12, 54)
		if narrow then
			viewport.Size = UDim2.new(1, -24, 0.64, -54)
			detail.Position = UDim2.new(0, 12, 0.64, 6)
			detail.Size = UDim2.new(1, -24, 0.36, -14)
			controls.Position = UDim2.new(0, 20, 0.64, -43)
		else
			viewport.Size = UDim2.new(1, -320, 1, -66)
			detail.Position = UDim2.new(1, -300, 0, 54)
			detail.Size = UDim2.new(0, 288, 1, -66)
			controls.Position = UDim2.new(0, 20, 1, -56)
		end
	end

	local drag: InputObject? = nil
	local pointer = Vector2.zero
	local moved = false
	local function pointOf(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end

	viewport.InputBegan:Connect(function(input)
		if not drag and (input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.MouseButton2
			or input.UserInputType == Enum.UserInputType.Touch) then
			drag, pointer, moved = input, pointOf(input), false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not menu.Visible then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local mouse = UserInputService:GetMouseLocation()
			local topLeft = viewport.AbsolutePosition
			local relative = mouse - topLeft
			local area = viewport.AbsoluteSize
			if relative.X >= 0 and relative.Y >= 0 and relative.X < area.X and relative.Y < area.Y then
				zoomAt(zoomStep ^ input.Position.Z, relative)
			end
		elseif drag and (input == drag or (drag.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			local nextPoint = pointOf(input)
			local delta = nextPoint - pointer
			if moved or delta.Magnitude >= 4 then
				offset += delta
				pointer, moved = nextPoint, true
				applyView()
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == drag then
			drag = nil
		end
	end)

	zoomIn.Activated:Connect(function() zoomAt(zoomStep, viewport.AbsoluteSize / 2) end)
	zoomOut.Activated:Connect(function() zoomAt(1 / zoomStep, viewport.AbsoluteSize / 2) end)
	resetView.Activated:Connect(fit)
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if menu.Visible then
			fit()
		end
	end)
	menu:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	local function toggle()
		menu.Visible = not menu.Visible
		if menu.Visible then
			MenuFocus.open(playerGui, "FactorySkillTreeOpen")
			refresh()
			task.defer(fit)
		else
			playerGui:SetAttribute("FactorySkillTreeOpen", false)
			drag = nil
		end
	end

	playerGui:GetAttributeChangedSignal("FactorySkillTreeOpen"):Connect(function()
		if not playerGui:GetAttribute("FactorySkillTreeOpen") then
			menu.Visible, drag = false, nil
		end
	end)
	close.Activated:Connect(toggle)
	buy.Activated:Connect(function()
		local node = selected
		if not node or requesting or state(node, money()) ~= "Available" then
			return
		end
		requesting = true
		pendingNode = node.id
		requestNumber += 1
		local sent = requestNumber
		status.Text = ""
		updateDetails()
		remote:FireServer(node.id)
		task.delay(3, function()
			if requesting and sent == requestNumber then
				requesting = false
				pendingNode = nil
				status.Text = "No response. Try again."
				status.TextColor3 = palette.subtle
				refresh()
			end
		end)
	end)
	remote.OnClientEvent:Connect(function(ok: boolean, message: string)
		local node = pendingNode and buttons[pendingNode]
		pendingNode = nil
		requesting = false
		if ok and node and playerGui:GetAttribute("Journey_reduced") ~= true then
			local scale = Instance.new("UIScale")
			scale.Scale, scale.Parent = 1.10, node
			local animation = TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Scale = 1 })
			animation.Completed:Once(function() scale:Destroy() end)
			animation:Play()
		end
		status.Text = message
		status.TextColor3 = if ok then Color3.fromRGB(156, 237, 183) else Color3.fromRGB(255, 185, 141)
		refresh()
	end)
	player:GetAttributeChangedSignal("Money"):Connect(function()
		if menu.Visible then refresh() end
	end)
	player:GetAttributeChangedSignal("DevInfiniteMoney"):Connect(function()
		if menu.Visible then refresh() end
	end)
	player.AttributeChanged:Connect(function(name)
		if menu.Visible and (name == "FactoryMastery" or name == "ExpeditionRank" or name == "BossChallengeRank" or name == "MutationResearchComplete" or name == "AscensionCount" or name == "PrestigeCount" or name:sub(1, 17) == "FacilityUnlocked_") then refresh() end
	end)
	local refreshPending = false
	owned.AttributeChanged:Connect(function()
		if menu.Visible and not refreshPending then
			refreshPending = true
			task.defer(function()
				refreshPending = false
				if menu.Visible then refresh() end
			end)
		end
	end)
	refresh()
	return toggle
end

return Tree
