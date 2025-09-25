-- StarterGui/AdminScreenGui/AdminUI.lua

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local AdminRemote: RemoteEvent = ReplicatedStorage:WaitForChild("AdminRemote")

local UI_TOGGLE_KEY = Enum.KeyCode.RightControl
local THEME = {
	Primary = Color3.fromRGB(20, 22, 28),
	Secondary = Color3.fromRGB(30, 34, 44),
	Accent = Color3.fromRGB(74, 144, 226),
	Text = Color3.fromRGB(235, 239, 246),
	Warn = Color3.fromRGB(231, 76, 60),
	Success = Color3.fromRGB(46, 204, 113),
}
local ICON_SIZE = 56
local PANEL_WIDTH = 520
local PANEL_HEIGHT = 380

local uiOpen = false
local flyEnabled = false
local noclipEnabled = false
local walkSpeedValue = 16
local dragging = false
local dragStart, startPos

local function create(tp, props, children)
	local o = Instance.new(tp)
	for k, v in pairs(props or {}) do o[k] = v end
	for _, c in ipairs(children or {}) do c.Parent = o end
	return o
end

local function tween(obj, t, goal)
	local ti = TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	return TweenService:Create(obj, ti, goal)
end

local ScreenGui = create("ScreenGui", { Name = "AdminScreenGui", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local AdminIcon = create("TextButton", {
	Name = "AdminIcon",
	Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE),
	Position = UDim2.fromScale(1, 1) - UDim2.fromOffset(ICON_SIZE + 16, ICON_SIZE + 20),
	BackgroundColor3 = THEME.Accent,
	Text = "Admin",
	TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.GothamBold,
	TextScaled = true,
}, {
	create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	create("UIStroke", { Color = Color3.fromRGB(255,255,255), Thickness = 1, Transparency = 0.25 })
})
AdminIcon.Parent = ScreenGui

local Panel = create("Frame", {
	Name = "AdminPanel",
	Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT),
	Position = AdminIcon.Position - UDim2.fromOffset(PANEL_WIDTH - ICON_SIZE, PANEL_HEIGHT + 8),
	BackgroundColor3 = THEME.Primary,
	Visible = false,
}, {
	create("UICorner", { CornerRadius = UDim.new(0, 10) }),
	create("UIStroke", { Color = THEME.Accent, Thickness = 1, Transparency = 0.35 })
})
Panel.Parent = ScreenGui

local TitleBar = create("Frame", { Name = "TitleBar", Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = THEME.Secondary }, {
	create("UICorner", { CornerRadius = UDim.new(0, 10) })
})
TitleBar.Parent = Panel

local Title = create("TextLabel", {
	Size = UDim2.new(1, -72, 1, 0), Position = UDim2.fromOffset(12, 0),
	BackgroundTransparency = 1, Text = "Admin Panel", TextColor3 = THEME.Text,
	Font = Enum.Font.GothamSemibold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left
})
Title.Parent = TitleBar

local CloseBtn = create("TextButton", { Name = "Close", Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -34, 0, 4), BackgroundColor3 = THEME.Warn, Text = "X", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold, TextSize = 16 })
CloseBtn.Parent = TitleBar
create("UICorner", { CornerRadius = UDim.new(0, 6) }).Parent = CloseBtn

-- Body with columns in Scrollings
local Body = create("Frame", { Name = "Body", Size = UDim2.new(1, -24, 1, -36 - 48), Position = UDim2.fromOffset(12, 40), BackgroundTransparency = 1 })
Body.Parent = Panel

local LeftScroll = create("ScrollingFrame", {
	Name = "LeftScroll",
	Size = UDim2.new(0.52, -6, 1, 0),
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollBarThickness = 6,
	BackgroundTransparency = 1,
})
LeftScroll.Parent = Body

local RightScroll = create("ScrollingFrame", {
	Name = "RightScroll",
	Size = UDim2.new(0.48, -6, 1, 0),
	Position = UDim2.new(0.52, 12, 0, 0),
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollBarThickness = 6,
	BackgroundTransparency = 1,
})
RightScroll.Parent = Body

local function addListLayout(parent)
	local lay = create("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) })
	lay.Parent = parent
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		local s = lay.AbsoluteContentSize
		parent.CanvasSize = UDim2.fromOffset(s.X, s.Y + 12)
	end)
end
addListLayout(LeftScroll)
addListLayout(RightScroll)

local Footer = create("Frame", { Name = "Footer", Size = UDim2.new(1, -24, 0, 36), Position = UDim2.new(0, 12, 1, -40), BackgroundTransparency = 1 })
Footer.Parent = Panel

local Notification = create("TextLabel", { Name = "Notification", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", TextColor3 = THEME.Text, Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
Notification.Parent = Footer

-- Log Panel
local LogPanel = create("Frame", { Name = "LogPanel", Size = UDim2.new(1, -24, 0, 110), Position = UDim2.fromOffset(12, PANEL_HEIGHT - 110 - 8 - 36), BackgroundColor3 = THEME.Secondary })
LogPanel.Parent = Panel
create("UICorner", { CornerRadius = UDim.new(0, 8) }).Parent = LogPanel
create("UIStroke", { Color = THEME.Accent, Transparency = 0.6 }).Parent = LogPanel

local LogTitle = create("TextLabel", { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(8, 4), BackgroundTransparency = 1, Text = "Logs", TextColor3 = THEME.Text, Font = Enum.Font.GothamSemibold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
LogTitle.Parent = LogPanel

local LogScroll = create("ScrollingFrame", { Name = "LogScroll", Size = UDim2.new(1, -8, 1, -26), Position = UDim2.fromOffset(4, 24), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(0, 0, 0, 0) })
LogScroll.Parent = LogPanel
addListLayout(LogScroll)

local logEntries = {}
local function appendLog(level, text)
	local color = THEME.Text
	if level == "success" then color = THEME.Success elseif level == "error" then color = THEME.Warn end
	local l = create("TextLabel", { Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1, Text = ("[%s] %s"):format(string.upper(level), text), TextColor3 = color, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
	l.Parent = LogScroll
	table.insert(logEntries, l)
	if #logEntries > 50 then
		local old = table.remove(logEntries, 1)
		if old then old:Destroy() end
	end
end

-- Broadcast overlay
local BroadcastLabel = create("TextLabel", { Name = "BroadcastLabel", Size = UDim2.new(1, 0, 0, 38), Position = UDim2.new(0, 0, 0, 8), BackgroundTransparency = 0.2, BackgroundColor3 = THEME.Secondary, Text = "", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamSemibold, TextSize = 16, TextWrapped = true, Visible = false })
create("UICorner", { CornerRadius = UDim.new(0, 8) }).Parent = BroadcastLabel
create("UIStroke", { Color = THEME.Accent, Transparency = 0.3 }).Parent = BroadcastLabel
BroadcastLabel.Parent = ScreenGui

local currentBroadcast
local function showBroadcast(text, duration)
	if currentBroadcast then currentBroadcast:Cancel() end
	BroadcastLabel.Text = text
	BroadcastLabel.TextTransparency = 1
	BroadcastLabel.BackgroundTransparency = 1
	BroadcastLabel.Visible = true
	tween(BroadcastLabel, 0.25, { TextTransparency = 0, BackgroundTransparency = 0.2 }):Play()
	local tweenOut
	currentBroadcast = task.delay(duration or 5, function()
		tweenOut = tween(BroadcastLabel, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 })
		tweenOut.Completed:Wait()
		BroadcastLabel.Visible = false
	end)
end

-- Helpers
local function notify(text)
	Notification.Text = text
	Notification.Visible = true
	task.delay(2.2, function()
		Notification.Visible = false
	end)
end

local function makeTitle(text, parent)
	local l = create("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = text, TextColor3 = THEME.Text, Font = Enum.Font.GothamSemibold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
	l.Parent = parent
	l.LayoutOrder = -100
end

local function makeButton(text, color, parent)
	local b = create("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = color, Text = text, TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamMedium, TextSize = 14 })
	create("UICorner", { CornerRadius = UDim.new(0, 6) }).Parent = b
	create("UIStroke", { Color = Color3.new(1,1,1), Transparency = 0.7 }).Parent = b
	b.Parent = parent
	return b
end

local function makeInputRow(label, placeholder, parent)
	local frame = create("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = THEME.Secondary })
	create("UICorner", { CornerRadius = UDim.new(0, 6) }).Parent = frame
	create("UIStroke", { Color = THEME.Accent, Transparency = 0.7 }).Parent = frame
	frame.Parent = parent
	local lab = create("TextLabel", { Size = UDim2.new(0.4, -8, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, Text = label, TextColor3 = THEME.Text, Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
	lab.Parent = frame
	local tb = create("TextBox", { Size = UDim2.new(0.6, -8, 1, -8), Position = UDim2.new(0.4, 0, 0, 4), BackgroundColor3 = THEME.Primary, PlaceholderText = placeholder, Text = "", ClearTextOnFocus = false, TextColor3 = THEME.Text, Font = Enum.Font.Gotham, TextSize = 14 })
	create("UICorner", { CornerRadius = UDim.new(0, 6) }).Parent = tb
	tb.Parent = frame
	return tb
end

-- Sections
makeTitle("Movement", LeftScroll)
local FlyBtn = makeButton("Fly: OFF", THEME.Secondary, LeftScroll)
local NoclipBtn = makeButton("Noclip: OFF", THEME.Secondary, LeftScroll)
local SpeedInput = makeInputRow("WalkSpeed", "16", LeftScroll)
local SetSpeedBtn = makeButton("Set Speed", THEME.Accent, LeftScroll)

makeTitle("Players", LeftScroll)
local PlayerDropdownBtn = makeButton("Select Player: (none)", THEME.Secondary, LeftScroll)
local PlayerListScroll = create("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = THEME.Secondary, Visible = false, ScrollBarThickness = 6 })
create("UICorner", { CornerRadius = UDim.new(0, 6) }).Parent = PlayerListScroll
create("UIStroke", { Color = THEME.Accent, Transparency = 0.6 }).Parent = PlayerListScroll
PlayerListScroll.Parent = LeftScroll
addListLayout(PlayerListScroll)

local selectedPlayerName = ""
local function populatePlayers(list)
	for _, child in ipairs(PlayerListScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, item in ipairs(list or {}) do
		local btn = makeButton(item.name .. " (" .. (item.role or "GUEST") .. ")", THEME.Primary, PlayerListScroll)
		btn.MouseButton1Click:Connect(function()
			selectedPlayerName = item.name
			PlayerDropdownBtn.Text = "Select Player: " .. selectedPlayerName
			PlayerListScroll.Visible = false
		end)
	end
end

-- Right actions
makeTitle("Actions", RightScroll)
local GlobalChatInput = makeInputRow("Broadcast", "Type message...", RightScroll)
local SendGlobalBtn = makeButton("Send Broadcast", THEME.Accent, RightScroll)

local TeleportToPlayerBtn = makeButton("Teleport to Selected Player", THEME.Accent, RightScroll)
local BringPlayerBtn = makeButton("Bring Selected Player", THEME.Accent, RightScroll)

local TPx = makeInputRow("TP X", "0", RightScroll)
local Ty = makeInputRow("TP Y", "0", RightScroll)
local Tz = makeInputRow("TP Z", "0", RightScroll)
local TeleportCoordsBtn = makeButton("Teleport to Coords", THEME.Accent, RightScroll)

local KillBtn = makeButton("Kill Selected Player", THEME.Warn, RightScroll)
local FreezeBtn = makeButton("Freeze Selected Player", Color3.fromRGB(52, 152, 219), RightScroll)
local UnfreezeBtn = makeButton("Unfreeze Selected Player", THEME.Success, RightScroll)

makeTitle("Give Tool/Item", RightScroll)
local ToolNameInput = makeInputRow("Tool Name", "e.g. Sword", RightScroll)
local GiveSelfBtn = makeButton("Give To Self", THEME.Accent, RightScroll)
local GiveToSelectedBtn = makeButton("Give To Selected Player", THEME.Accent, RightScroll)

-- Toggle open/close
local function setOpen(open)
	uiOpen = open
	Panel.Visible = true
	Panel.BackgroundTransparency = open and 0 or 1
	local goalPos = open and (AdminIcon.Position - UDim2.fromOffset(PANEL_WIDTH - ICON_SIZE, PANEL_HEIGHT + 8)) or (AdminIcon.Position - UDim2.fromOffset(PANEL_WIDTH - ICON_SIZE, ICON_SIZE + 8))
	tween(Panel, 0.18, { Position = goalPos, BackgroundTransparency = open and 0 or 1 }):Play()
	if not open then task.delay(0.2, function() if not uiOpen then Panel.Visible = false end end) end
end

AdminIcon.MouseButton1Click:Connect(function() setOpen(not uiOpen) end)
CloseBtn.MouseButton1Click:Connect(function() setOpen(false) end)
UserInputService.InputBegan:Connect(function(input, gp) if gp then return end if input.KeyCode == UI_TOGGLE_KEY then setOpen(not uiOpen) end end)

-- Dragging
TitleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragStart = input.Position
		startPos = Panel.Position
		input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
		local d = input.Position - dragStart
		Panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)

-- Movement
local bodyGyro, bodyVel
local function ensureChar()
	return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end
local function setFly(on)
	flyEnabled = on
	FlyBtn.Text = on and "Fly: ON" or "Fly: OFF"
	FlyBtn.BackgroundColor3 = on and THEME.Success or THEME.Secondary
	local char = ensureChar()
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum) then return end
	if on then
		if not bodyGyro then bodyGyro = Instance.new("BodyGyro"); bodyGyro.D = 500; bodyGyro.P = 3000; bodyGyro.MaxTorque = Vector3.new(9e9,9e9,9e9); bodyGyro.Parent = hrp end
		if not bodyVel then bodyVel = Instance.new("BodyVelocity"); bodyVel.MaxForce = Vector3.new(9e9,9e9,9e9); bodyVel.Velocity = Vector3.zero; bodyVel.Parent = hrp end
		hum.PlatformStand = true
	else
		if bodyGyro then bodyGyro:Destroy(); bodyGyro = nil end
		if bodyVel then bodyVel:Destroy(); bodyVel = nil end
		hum.PlatformStand = false
	end
end
local function setNoclip(on)
	noclipEnabled = on
	NoclipBtn.Text = on and "Noclip: ON" or "Noclip: OFF"
	NoclipBtn.BackgroundColor3 = on and THEME.Success or THEME.Secondary
end
local function setWalkSpeed(v)
	walkSpeedValue = math.clamp(math.floor(tonumber(v) or 16), 1, 200)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = walkSpeedValue end
	notify("WalkSpeed " .. tostring(walkSpeedValue))
end

local moveDir = Vector3.zero
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.W then moveDir = Vector3.new(moveDir.X, moveDir.Y, -1) end
	if input.KeyCode == Enum.KeyCode.S then moveDir = Vector3.new(moveDir.X, moveDir.Y, 1) end
	if input.KeyCode == Enum.KeyCode.A then moveDir = Vector3.new(-1, moveDir.Y, moveDir.Z) end
	if input.KeyCode == Enum.KeyCode.D then moveDir = Vector3.new(1, moveDir.Y, moveDir.Z) end
	if input.KeyCode == Enum.KeyCode.Space then moveDir = Vector3.new(moveDir.X, 1, moveDir.Z) end
	if input.KeyCode == Enum.KeyCode.LeftControl then moveDir = Vector3.new(moveDir.X, -1, moveDir.Z) end
end)
UserInputService.InputEnded:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.S then moveDir = Vector3.new(moveDir.X, moveDir.Y, 0) end
	if input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.D then moveDir = Vector3.new(0, moveDir.Y, moveDir.Z) end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.LeftControl then moveDir = Vector3.new(moveDir.X, 0, moveDir.Z) end
end)

RunService.RenderStepped:Connect(function()
	if flyEnabled and bodyVel and bodyGyro then
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if hrp and cam then
			local cf = CFrame.new(Vector3.zero, cam.CFrame.LookVector)
			local forward = cf.LookVector
			local right = cf.RightVector
			local vel = (forward * -moveDir.Z + right * moveDir.X + Vector3.new(0,1,0) * moveDir.Y) * walkSpeedValue * 3
			bodyVel.Velocity = vel
			bodyGyro.CFrame = CFrame.new(hrp.Position, hrp.Position + forward)
		end
	end
	if noclipEnabled then
		local char = LocalPlayer.Character
		if char then for _, v in ipairs(char:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide = false end end end
	end
end)

-- Wire UI actions
FlyBtn.MouseButton1Click:Connect(function() setFly(not flyEnabled) end)
NoclipBtn.MouseButton1Click:Connect(function() setNoclip(not noclipEnabled) end)
SetSpeedBtn.MouseButton1Click:Connect(function() setWalkSpeed(SpeedInput.Text) end)

PlayerDropdownBtn.MouseButton1Click:Connect(function()
	PlayerListScroll.Visible = not PlayerListScroll.Visible
	AdminRemote:FireServer("LIST_PLAYERS")
end)

SendGlobalBtn.MouseButton1Click:Connect(function()
	local msg = GlobalChatInput.Text
	if msg ~= "" then
		AdminRemote:FireServer("BROADCAST", { text = msg })
	end
end)

TeleportToPlayerBtn.MouseButton1Click:Connect(function()
	if selectedPlayerName ~= "" then
		AdminRemote:FireServer("TELEPORT_TO_PLAYER", { targetName = selectedPlayerName })
	end
end)
BringPlayerBtn.MouseButton1Click:Connect(function()
	if selectedPlayerName ~= "" then
		AdminRemote:FireServer("BRING_PLAYER", { targetName = selectedPlayerName })
	end
end)

TeleportCoordsBtn.MouseButton1Click:Connect(function()
	AdminRemote:FireServer("TELEPORT_TO_COORDS", { x = tonumber(TPx.Text) or 0, y = tonumber(Ty.Text) or 0, z = tonumber(Tz.Text) or 0 })
end)

KillBtn.MouseButton1Click:Connect(function()
	if selectedPlayerName ~= "" then
		AdminRemote:FireServer("KILL", { targetName = selectedPlayerName })
	end
end)
FreezeBtn.MouseButton1Click:Connect(function()
	if selectedPlayerName ~= "" then
		AdminRemote:FireServer("FREEZE", { targetName = selectedPlayerName })
	end
end)
UnfreezeBtn.MouseButton1Click:Connect(function()
	if selectedPlayerName ~= "" then
		AdminRemote:FireServer("UNFREEZE", { targetName = selectedPlayerName })
	end
end)

GiveSelfBtn.MouseButton1Click:Connect(function()
	local toolName = ToolNameInput.Text
	if toolName ~= "" then
		AdminRemote:FireServer("GIVE_TOOL", { targetName = "", toolName = toolName })
	end
end)
GiveToSelectedBtn.MouseButton1Click:Connect(function()
	local toolName = ToolNameInput.Text
	if toolName ~= "" and selectedPlayerName ~= "" then
		AdminRemote:FireServer("GIVE_TOOL", { targetName = selectedPlayerName, toolName = toolName })
	end
end)

-- Remote handlers
AdminRemote.OnClientEvent:Connect(function(kind, payload)
	if kind == "BROADCAST" then
		showBroadcast(tostring(payload and payload.text or ""), tonumber(payload and payload.duration) or 5)
	elseif kind == "LIST_PLAYERS_RESPONSE" then
		populatePlayers(payload and payload.players or {})
	elseif kind == "LOG" then
		appendLog(payload.level or "info", payload.text or "")
	end
end)

-- Init
setWalkSpeed(16)
appendLog("info", "Admin UI loaded. Use RightCtrl to toggle.")

