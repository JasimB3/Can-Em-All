local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local serde = require("@lune/serde")

local function signal()
	local callbacks = {}
	return {
		Connect = function(_, callback) table.insert(callbacks, callback) end,
		Fire = function(_, ...) for _, callback in callbacks do callback(...) end end,
	}
end

-- Use serialized Roblox instances for property validation and ancestry, with
-- synthetic input, remote responses and tween completion for headless testing.
local objects, instances = {}, {}
local desktop = rb.Vector2.new(960, 700)
local function new(class)
	local actual = rb.Instance.new(class)
	local events, changes = {}, {}
	local ref = {}
	objects[actual], instances[ref] = ref, actual
	function ref:GetPropertyChangedSignal(key)
		changes[key] = changes[key] or signal()
		return changes[key]
	end
	function ref:GetChildren()
		local list = {}
		for _, child in actual:GetChildren() do table.insert(list, objects[child]) end
		return list
	end
	function ref:FindFirstChild(name)
		return objects[actual:FindFirstChild(name)]
	end
	function ref:Destroy() actual:Destroy() end
	function ref:IsA(name) return actual:IsA(name) end
	return setmetatable(ref, {
		__index = function(_, key)
			if key == "AbsoluteSize" then return desktop end
			if key == "Activated" or key == "MouseEnter" or key == "MouseLeave" then
				events[key] = events[key] or signal()
				return events[key]
			end
			local value = actual[key]
			return if typeof(value) == "Instance" then objects[value] else value
		end,
		__newindex = function(_, key, value)
			actual[key] = instances[value] or value
			if changes[key] then changes[key]:Fire() end
		end,
	})
end
local function attrs()
	local values, events = {}, {}
	return {
		GetAttribute = function(_, name) return values[name] end,
		SetAttribute = function(_, name, value)
			values[name] = value
			if events[name] then events[name]:Fire() end
		end,
		GetAttributeChangedSignal = function(_, name)
			events[name] = events[name] or signal()
			return events[name]
		end,
		FindFirstChild = function() return nil end,
	}
end

local function verify(width)
	desktop = rb.Vector2.new(width, if width < 500 then 630 else 710)
	local pending, sent, shared, modules = {}, {}, {}, {}
	local remote = { OnClientEvent = signal(), FireServer = function(_, ...) table.insert(sent, { ... }) end }
	local services = {
		ReplicatedStorage = { FactoryShared = shared, WaitForChild = function() return remote end, FindFirstChild = function() return nil end },
		TweenService = { Create = function(_, item, _, goal)
			local finished = signal()
			return { Completed = finished, Cancel = function() finished:Fire(rb.Enum.PlaybackState.Cancelled) end,
				Play = function()
					for key, value in goal do item[key] = value end
					finished:Fire(rb.Enum.PlaybackState.Completed)
				end }
		end },
		HttpService = { JSONDecode = function(_, value) return serde.decode("json", value) end },
		Debris = { AddItem = function() end },
	}
	local function load(path, parent)
		local main = assert(loadstring(fs.readFile("src/" .. path .. ".luau"), path))
		setfenv(main, setmetatable({
			script = { Parent = parent }, require = function(value) return value end,
			game = { GetService = function(_, name) return services[name] end },
			Instance = { new = new }, Enum = rb.Enum, TweenInfo = { new = function() return {} end },
			UDim2 = rb.UDim2, UDim = rb.UDim, Vector2 = rb.Vector2, Vector3 = rb.Vector3,
			CFrame = rb.CFrame, Color3 = rb.Color3, NumberSequence = rb.NumberSequence,
			NumberSequenceKeypoint = rb.NumberSequenceKeypoint, Random = { new = function()
				return { NextNumber = function(_, minimum) return minimum end }
			end },
			task = { delay = function(after, callback) table.insert(pending, { after = after, callback = callback }) end },
		}, { __index = getfenv() }))
		return main()
	end
	for _, name in { "BiomeCatalog", "CreatureVariants", "PetCatalog" } do shared[name] = load("shared/" .. name, shared) end
	shared.UpgradeCatalog, shared.PresentationAssets = { Stats = {} }, { sound = function() return nil end }
	for _, name in { "FactoryTheme", "PetModels" } do modules[name] = load("client/FactoryHUD/" .. name, modules) end
	modules.MenuFocus = { open = function(gui, flag) gui:SetAttribute(flag, true) end }
	local playerGui, player = new("Folder"), attrs()
	for name, func in attrs() do if name ~= "FindFirstChild" then rawset(playerGui, name, func) end end
	local data = { crates = { ["1"] = 2 }, stacks = {} }
	player:SetAttribute("PetInventory", serde.encode("json", data))
	local menu = load("client/FactoryHUD/PetMenu", modules)
	local gui = new("ScreenGui")
	gui.DisplayOrder = 0
	menu.mount(gui, playerGui, player)
	local function text(root, caption)
		for _, item in root:GetChildren() do
			if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Text == caption then return item end
			local found = text(item, caption)
			if found then return found end
		end
		return nil
	end
	local function click(root, caption)
		local control = assert(text(root, caption), "Missing button " .. caption)
		assert(control:IsA("TextButton"), caption)
		control.Activated:Fire()
	end

	click(gui, "Pets")
	local screen = assert(playerGui:FindFirstChild("FactoryPetMenu"))
	assert(screen.Enabled)
	click(screen, "Crates")
	click(screen, "Common Slime Crate\n2 earned")
	assert(text(screen, "2 earned crates available"))
	assert(text(screen, "Mythic  0.2%"))
	click(screen, "Open earned crate")
	click(screen, "Opening…")
	assert(#sent == 1 and sent[1][1] == "Open" and sent[1][2] == "1")
	remote.OnClientEvent:Fire("No crate available.")
	assert(not text(screen, "Opening…") and text(screen, "Common Slime Crate\n2 earned"))

	click(screen, "Common Slime Crate\n2 earned")
	click(screen, "Open earned crate")
	remote.OnClientEvent:Fire("Pet earned.", "1_6_0")
	click(screen, "Skip")
	assert(text(screen, "MYTHIC"))
	assert(text(screen, "Common Nova\nMythic · E0"))
	click(screen, "Close")
	assert(not screen.Enabled)

	click(gui, "Pets")
	click(screen, "Common Slime Crate\n2 earned")
	click(screen, "Open earned crate")
	remote.OnClientEvent:Fire("Pet earned.", "1_2_0")
	for _, callback in table.clone(pending) do
		if callback.after == 0.62 then callback.callback() end
	end
	assert(text(screen, "UNCOMMON"))
	assert(text(screen, "Common Scout\nUncommon · E0"))
end

verify(960)
verify(365)
print("Pet crates passed: desktop/mobile paths, odds, one request, denial, skip, and animated server award")
