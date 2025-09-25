-- ServerScriptService/AdminServer.lua

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AdminRemote: RemoteEvent = ReplicatedStorage:WaitForChild("AdminRemote")

-- Role Levels: higher number => higher privilege
local ROLE = {
	MODERATOR = 1,
	ADMIN = 2,
	OWNER = 3,
}

-- Map userId to role
-- TODO: replace with your actual IDs/roles
local USER_ROLE = {
	[123456789] = ROLE.OWNER,
	-- [111111111] = ROLE.ADMIN,
	-- [222222222] = ROLE.MODERATOR,
}

local ACTION_MIN_ROLE = {
	GLOBAL_CHAT = ROLE.MODERATOR,
	BROADCAST = ROLE.MODERATOR,
	LIST_PLAYERS = ROLE.MODERATOR,
	TELEPORT_TO_PLAYER = ROLE.ADMIN,
	BRING_PLAYER = ROLE.ADMIN,
	TELEPORT_TO_COORDS = ROLE.ADMIN,
	KILL = ROLE.ADMIN,
	FREEZE = ROLE.ADMIN,
	UNFREEZE = ROLE.ADMIN,
	GIVE_TOOL = ROLE.ADMIN,
}

local function getRole(player: Player): number
	return USER_ROLE[player.UserId] or 0
end

local function hasPermission(player: Player, action: string): boolean
	local need = ACTION_MIN_ROLE[action]
	if not need then
		return false
	end
	return getRole(player) >= need
end

local function getPlayerByName(partial: string): Player?
	if not partial or partial == "" then return nil end
	local lower = string.lower(partial)
	for _, p in ipairs(Players:GetPlayers()) do
		if string.find(string.lower(p.Name), lower, 1, true) then
			return p
		end
	end
	return nil
end

local function roleToName(roleNum: number): string
	for k, v in pairs(ROLE) do
		if v == roleNum then return k end
	end
	return "GUEST"
end

local function sendLog(toPlayer: Player, level: string, text: string)
	AdminRemote:FireClient(toPlayer, "LOG", { level = level, text = text })
end

AdminRemote.OnServerEvent:Connect(function(player: Player, action: string, payload: any)
	if not hasPermission(player, action) then
		warn(("Player %s (role %s) tried action without permission: %s"):format(player.Name, roleToName(getRole(player)), tostring(action)))
		sendLog(player, "error", "No permission for action: " .. tostring(action))
		return
	end

	if action == "GLOBAL_CHAT" or action == "BROADCAST" then
		local msg: string = tostring(payload and payload.message or payload and payload.text or "")
		if msg ~= "" then
			AdminRemote:FireAllClients("BROADCAST", { text = ("[ADMIN] %s: %s"):format(player.Name, msg), duration = 5 })
			sendLog(player, "success", "Broadcast sent")
		end

	elseif action == "LIST_PLAYERS" then
		local items = {}
		for _, p in ipairs(Players:GetPlayers()) do
			table.insert(items, { name = p.Name, role = roleToName(getRole(p)) })
		end
		AdminRemote:FireClient(player, "LIST_PLAYERS_RESPONSE", { players = items })

	elseif action == "TELEPORT_TO_PLAYER" then
		local targetName = tostring(payload and payload.targetName or "")
		local target = getPlayerByName(targetName)
		if target and target.Character and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and target.Character:FindFirstChild("HumanoidRootPart") then
			player.Character.HumanoidRootPart.CFrame = target.Character.HumanoidRootPart.CFrame + Vector3.new(2, 0, 0)
			sendLog(player, "success", "Teleported to " .. target.Name)
		else
			sendLog(player, "error", "Teleport failed; target not found")
		end

	elseif action == "BRING_PLAYER" then
		local targetName = tostring(payload and payload.targetName or "")
		local target = getPlayerByName(targetName)
		if target and target.Character and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and target.Character:FindFirstChild("HumanoidRootPart") then
			target.Character.HumanoidRootPart.CFrame = player.Character.HumanoidRootPart.CFrame + Vector3.new(2, 0, 0)
			sendLog(player, "success", "Brought " .. target.Name)
		else
			sendLog(player, "error", "Bring failed; target not found")
		end

	elseif action == "TELEPORT_TO_COORDS" then
		local x = tonumber(payload and payload.x) or 0
		local y = tonumber(payload and payload.y) or 0
		local z = tonumber(payload and payload.z) or 0
		if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
			player.Character.HumanoidRootPart.CFrame = CFrame.new(x, y, z)
			sendLog(player, "success", ("Teleported to (%.1f, %.1f, %.1f)"):format(x,y,z))
		end

	elseif action == "KILL" then
		local targetName = tostring(payload and payload.targetName or "")
		local target = getPlayerByName(targetName)
		if target and target.Character then
			local hum = target.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = 0 end
			sendLog(player, "success", "Killed " .. target.Name)
		else
			sendLog(player, "error", "Kill failed; target not found")
		end

	elseif action == "FREEZE" then
		local targetName = tostring(payload and payload.targetName or "")
		local target = getPlayerByName(targetName)
		if target and target.Character then
			for _, part in ipairs(target.Character:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Anchored = true
				end
			end
			sendLog(player, "success", "Froze " .. target.Name)
		else
			sendLog(player, "error", "Freeze failed; target not found")
		end

	elseif action == "UNFREEZE" then
		local targetName = tostring(payload and payload.targetName or "")
		local target = getPlayerByName(targetName)
		if target and target.Character then
			for _, part in ipairs(target.Character:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Anchored = false
				end
			end
			sendLog(player, "success", "Unfroze " .. target.Name)
		else
			sendLog(player, "error", "Unfreeze failed; target not found")
		end

	elseif action == "GIVE_TOOL" then
		local targetName = tostring(payload and payload.targetName or "")
		local toolName = tostring(payload and payload.toolName or "")
		if toolName == "" then
			sendLog(player, "error", "Tool name required")
			return
		end
		local target = targetName ~= "" and getPlayerByName(targetName) or player
		if not target then
			sendLog(player, "error", "Target not found")
			return
		end
		local folder = ServerStorage:FindFirstChild("AdminTools")
		if not folder then
			sendLog(player, "error", "ServerStorage/AdminTools folder missing")
			return
		end
		local tool = folder:FindFirstChild(toolName)
		if not tool then
			sendLog(player, "error", "Tool not found: " .. toolName)
			return
		end
		local clone = tool:Clone()
		clone.Parent = target:WaitForChild("Backpack")
		sendLog(player, "success", ("Gave %s to %s"):format(toolName, target.Name))
	end
end)

