--!strict

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Cursor = {}

function Cursor.start(player: Player, playerGui: PlayerGui, button: TextButton)
	local unlocked = false
	local previous: boolean? = nil

	local function update()
		local free = unlocked or playerGui:GetAttribute("FactorySkillTreeOpen") == true
			or playerGui:GetAttribute("FactoryCollectionOpen") == true
			or playerGui:GetAttribute("FactoryPrestigeOpen") == true
			or playerGui:GetAttribute("FactoryPetsOpen") == true
			or playerGui:GetAttribute("FactoryEncountersOpen") == true
			or playerGui:GetAttribute("FactoryJourneyOpen") == true
			or playerGui:GetAttribute("FactoryInventoryOpen") == true
			or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil
		if free ~= previous then
			previous = free
			playerGui:SetAttribute("FactoryCursorFree", free)
		end
		if UserInputService.MouseEnabled then
			UserInputService.MouseIconEnabled = free
			if free then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			elseif player.CameraMode == Enum.CameraMode.LockFirstPerson
				and player.Character and player.Character.Parent then
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			end
		end
	end

	local function toggle()
		unlocked = not unlocked
		button.Modal = unlocked
		button.Text = if unlocked then "Lock cursor  [Left Alt]" else "Free cursor  [Left Alt]"
		update()
	end

	button.Activated:Connect(toggle)
	ContextActionService:BindActionAtPriority("FactoryToggleCursor", function(_, state)
		if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen then
			toggle()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.LeftAlt)

	playerGui:GetAttributeChangedSignal("FactorySkillTreeOpen"):Connect(update)
	RunService:BindToRenderStep("FactoryCursor", Enum.RenderPriority.Camera.Value + 1, update)
	update()
end

return Cursor
