-- NeoHub | Ood Piece : Auto Farm + ESP + Island Teleport
local env = (type(getgenv) == "function" and getgenv()) or _G
if env.OodESPStop then env.OodESPStop() end

---------------------------------------------------------------- Load UI
-- Raw GitHub link of OodPiece_UI.lua. Leave empty to read it from the executor workspace folder.
local UI_URL = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/NeoHub.lua"
local uiSource
if UI_URL ~= "" then
	uiSource = game:HttpGet(UI_URL)
else
	assert(isfile and isfile("OodPiece_UI.lua"), "Put OodPiece_UI.lua in the workspace folder or set UI_URL")
	uiSource = readfile("OodPiece_UI.lua")
end
local UI = loadstring(uiSource)()

---------------------------------------------------------------- Ood Piece
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer

local CONFIG = {
	-- Paths under Workspace that may hold the islands (first match wins)
	IslandPaths = { "Islands", "Island", "Map.Islands", "Map.Island", "World.Islands", "Zones" },
	UpdateRate = 0.25,
	MaxHighlights = 30,
	File = "NeoHubOodPiece.json",
	AutoFile = "NeoHubOodPiece_auto.json", -- exists only while Auto Save is on
}

local guiRoot = (gethui and gethui()) or CoreGui
local holder = Instance.new("Folder")
holder.Name = "OodESP"
holder.Parent = guiRoot

local running = true
local mobEnabled, islandEnabled = false, false
local farmEnabled = false
local position, distance = "Above", 7
local weaponName, target = nil, nil
local holdCFrame, fought = nil, false
local mobs, islands, connections = {}, {}, {}
local selected, known, lastSeen, noclipped = {}, {}, {}, {}

local function notify(title, text)
	UI:Notify(title, text)
end

---------------- Helpers ----------------
local function getCharacter()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hum.Health > 0 then return char, hum, hrp end
end

local function origin()
	local _, _, hrp = getCharacter()
	return hrp and hrp.Position or workspace.CurrentCamera.CFrame.Position
end

local function baseName(name)
	local base = name:gsub("[%s_%-]*%d+$", "")
	return base ~= "" and base or name
end

local function getMobPart(hum)
	local model = hum.Parent
	if not model or not model:IsA("Model") or hum.Health <= 0 then return end
	if Players:GetPlayerFromCharacter(model) then return end
	-- Skip quest givers and shop NPCs (deep search runs once per mob, then cached)
	local data = mobs[hum]
	if not data then return end
	if data.skip == nil then
		data.skip = model:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
			or model:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
	end
	if data.skip then return end
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart")
end

local scanCache, scanTime = {}, -math.huge
local function scanMobs()
	-- callers within the same farm tick share one pass
	if os.clock() - scanTime < 0.1 then return scanCache end
	local list = {}
	for hum in pairs(mobs) do
		local part = hum:IsDescendantOf(workspace) and getMobPart(hum)
		if part then
			local name = baseName(hum.Parent.Name)
			known[name], lastSeen[name] = true, part.Position
			table.insert(list, { hum = hum, part = part, name = name })
		end
	end
	scanCache, scanTime = list, os.clock()
	return list
end

---------------- ESP ----------------
local function newLabel(adornee, color)
	local board = Instance.new("BillboardGui")
	board.AlwaysOnTop = true
	board.Size = UDim2.fromOffset(200, 36)
	board.StudsOffset = Vector3.new(0, 3, 0)
	board.Adornee = adornee
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = color
	text.TextStrokeTransparency = 0
	text.Font = Enum.Font.GothamBold
	text.TextSize = 13
	text.Parent = board
	board.Parent = holder
	return board, text
end

local function clearMob(data)
	if data.board then data.board:Destroy() end
	if data.highlight then data.highlight:Destroy() end
	data.board, data.text, data.highlight = nil, nil, nil
end

local function updateMobs()
	local from, list = origin(), {}
	for hum, data in pairs(mobs) do
		if not hum:IsDescendantOf(workspace) then
			clearMob(data)
			mobs[hum] = nil
		else
			local part = mobEnabled and getMobPart(hum)
			if part then
				table.insert(list, { hum = hum, data = data, part = part, dist = (part.Position - from).Magnitude })
			else
				clearMob(data)
			end
		end
	end
	table.sort(list, function(a, b) return a.dist < b.dist end)

	for i, mob in ipairs(list) do
		local data = mob.data
		if not data.board then
			data.board, data.text = newLabel(mob.part, Color3.fromRGB(255, 80, 80))
		end
		data.board.Adornee = mob.part
		data.text.Text = string.format("%s\nHP %d/%d | %dm", mob.hum.Parent.Name,
			math.floor(mob.hum.Health), math.floor(mob.hum.MaxHealth), math.floor(mob.dist))
		if i <= CONFIG.MaxHighlights then
			if not data.highlight then
				data.highlight = Instance.new("Highlight")
				data.highlight.FillColor = Color3.fromRGB(255, 60, 60)
				data.highlight.FillTransparency = 0.7
				data.highlight.Parent = holder
			end
			data.highlight.Adornee = mob.hum.Parent
		elseif data.highlight then
			data.highlight:Destroy()
			data.highlight = nil
		end
	end
end

-- a quest/shop prompt appeared or left: check its NPC again
local function recheck(obj)
	if not (obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector")) then return end
	local node = obj.Parent
	while node and node ~= workspace do
		local hum = node:FindFirstChildOfClass("Humanoid")
		if hum and mobs[hum] then mobs[hum].skip = nil end
		node = node.Parent
	end
end

local function track(obj)
	if obj:IsA("Humanoid") then
		if not mobs[obj] then mobs[obj] = {} end
	else
		recheck(obj)
	end
end
table.insert(connections, workspace.DescendantAdded:Connect(track))
table.insert(connections, workspace.DescendantRemoving:Connect(recheck))
for _, obj in ipairs(workspace:GetDescendants()) do track(obj) end

---------------- Islands ----------------
local function findIslandFolder()
	for _, path in ipairs(CONFIG.IslandPaths) do
		local node = workspace
		for _, name in ipairs(string.split(path, ".")) do
			node = node and node:FindFirstChild(name)
		end
		if node then return node end
	end
end

local function getPosition(obj)
	if obj:IsA("Model") then return obj:GetPivot().Position end
	if obj:IsA("BasePart") then return obj.Position end
	local part = obj:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position
end

local islandMap = {}
local function islandNames()
	table.clear(islandMap)
	local names = {}
	local folder = findIslandFolder()
	for _, child in ipairs(folder and folder:GetChildren() or {}) do
		if getPosition(child) then
			local name, n = child.Name, 1
			while islandMap[name] do
				n += 1
				name = child.Name .. " #" .. n
			end
			islandMap[name] = child
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

local function clearIslands()
	for _, island in ipairs(islands) do
		island.board:Destroy()
		island.point:Destroy()
	end
	table.clear(islands)
end

local function buildIslands()
	clearIslands()
	for _, name in ipairs(islandNames()) do
		local point = Instance.new("Attachment")
		point.Parent = workspace.Terrain
		point.WorldPosition = getPosition(islandMap[name])
		local board, text = newLabel(point, Color3.fromRGB(80, 220, 255))
		table.insert(islands, { name = name, point = point, board = board, text = text })
	end
	if #islands == 0 then
		warn("[OodPiece] No islands found. Workspace children:")
		for _, child in ipairs(workspace:GetChildren()) do
			print("  ", child.Name, child.ClassName)
		end
		notify("Island ESP", "No islands found. Check console (F9).")
	end
end

local function updateIslands()
	local from = origin()
	for _, island in ipairs(islands) do
		island.text.Text = string.format("%s\n%dm", island.name,
			math.floor((island.point.WorldPosition - from).Magnitude))
	end
end

local function teleportTo(island)
	local char, hum, hrp = getCharacter()
	local pos = island.Parent and getPosition(island)
	if not char or not pos then return end
	pcall(function() LP:RequestStreamAroundAsync(pos, 5) end)
	if not hrp.Parent then return end

	local top, depth = pos.Y + 200, 500
	if island:IsA("Model") then
		local cf, size = island:GetBoundingBox()
		top, depth = cf.Position.Y + size.Y / 2 + 10, size.Y + 50
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { island, workspace.Terrain }
	params.IgnoreWater = true
	params.RespectCanCollide = true
	local hit = workspace:Raycast(Vector3.new(pos.X, top, pos.Z), Vector3.new(0, -depth, 0), params)
	local goal = hit and hit.Position + Vector3.new(0, 5, 0) or Vector3.new(pos.X, top, pos.Z)

	hum.Sit = false
	hrp.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(CFrame.new(goal))
end

---------------- Auto Farm ----------------
local function isValid(mob)
	return mob ~= nil and selected[mob.name] and mob.hum:IsDescendantOf(workspace)
		and mob.hum.Health > 0 and mob.part:IsDescendantOf(workspace)
end

local function findTarget(from)
	local best, bestDist = nil, math.huge
	for _, mob in ipairs(scanMobs()) do
		local dist = (mob.part.Position - from).Magnitude
		if selected[mob.name] and dist < bestDist then
			best, bestDist = mob, dist
		end
	end
	return best
end

local function getWeapons()
	local names, seen = { "Auto" }, {}
	for _, container in ipairs({ LP.Character, LP:FindFirstChildOfClass("Backpack") }) do
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") and not seen[item.Name] then
				seen[item.Name] = true
				table.insert(names, item.Name)
			end
		end
	end
	return names
end

local function equipWeapon(char, hum)
	local current = char:FindFirstChildOfClass("Tool")
	if current and (not weaponName or current.Name == weaponName) then return current end
	local backpack = LP:FindFirstChildOfClass("Backpack")
	if not backpack then return end
	local tool
	if weaponName then
		tool = backpack:FindFirstChild(weaponName)
	else
		tool = backpack:FindFirstChildOfClass("Tool")
	end
	if tool then hum:EquipTool(tool) end
	return tool
end

-- Always go for the highest selected mob around the target (top of a pile)
local targetHighest = true

local function highestNear(current)
	local center, best = current.part.Position, current
	for _, mob in ipairs(scanMobs()) do
		local offset = mob.part.Position - center
		-- must be clearly higher, so the target doesn't flicker
		if selected[mob.name] and Vector3.new(offset.X, 0, offset.Z).Magnitude <= 20
			and math.abs(offset.Y) <= 30 and mob.part.Position.Y > best.part.Position.Y + 2 then
			best = mob
		end
	end
	return best
end

local function setFarm(state)
	if farmEnabled and not state then
		local _, _, hrp = getCharacter()
		if hrp and position == "Below" then
			if isValid(target) then
				hrp.CFrame = CFrame.new(target.part.Position + Vector3.new(0, 4, 0))
			elseif holdCFrame then
				hrp.CFrame = holdCFrame + Vector3.new(0, distance + 4, 0)
			end
		end
		for part in pairs(noclipped) do part.CanCollide = true end
		table.clear(noclipped)
	end
	farmEnabled, target = state, nil
	holdCFrame, fought = nil, false
end

table.insert(connections, RunService.Stepped:Connect(function()
	local char = farmEnabled and LP.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			noclipped[part] = true
			part.CanCollide = false
		end
	end
end))

table.insert(connections, RunService.Heartbeat:Connect(function()
	if not farmEnabled then return end
	local _, _, hrp = getCharacter()
	if not hrp then return end
	if not isValid(target) then
		-- no target (killed / waiting for respawn): hover in place
		holdCFrame = holdCFrame or CFrame.new(hrp.Position)
		hrp.CFrame = holdCFrame
		hrp.AssemblyLinearVelocity = Vector3.zero
		return
	end
	local center = target.part.CFrame
	local pos = center.Position
	if position == "Above" then
		hrp.CFrame = CFrame.new(pos + Vector3.new(0, distance, 0)) * CFrame.Angles(-math.pi / 2, 0, 0)
	elseif position == "Below" then
		hrp.CFrame = CFrame.new(pos - Vector3.new(0, distance, 0)) * CFrame.Angles(math.pi / 2, 0, 0)
	else
		hrp.CFrame = center * CFrame.new(0, 0, distance)
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	holdCFrame, fought = CFrame.new(hrp.Position), true
end))

---------------- Auto Stats ----------------
-- UI name -> name the server expects
local STAT_IDS = { Melee = "Strength", Health = "Defense", Weapon = "Sword", Special = "DF" }
local STAT_ORDER = { "Melee", "Health", "Weapon", "Special" }
local autoStats, statList = false, {}

local function statRemote(name)
	local system = game:GetService("ReplicatedStorage"):FindFirstChild("System")
	return system and system:FindFirstChild(name)
end

-- Split all free points evenly between the selected stats
local function spendPoints()
	local data = LP:FindFirstChild("Data")
	local points = data and data:FindFirstChild("Points")
	local remote = statRemote("UpgradeStats")
	local list = statList
	if not points or not remote or points.Value < 1 or #list == 0 then return end
	local total = math.floor(points.Value)
	local share, extra = math.floor(total / #list), total % #list
	for i, stat in ipairs(list) do
		local amount = share + (i <= extra and 1 or 0)
		if not autoStats or not running then return end
		if amount > 0 then
			remote:FireServer(STAT_IDS[stat], tostring(amount))
			task.wait(0.2)
		end
	end
end

task.spawn(function()
	while running do
		if autoStats then spendPoints() end
		task.wait(1)
	end
end)

---------------- Combat (M1 + Auto Skills) ----------------
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SKILL_KEYS = { "Z", "X", "C", "V", "F" }
local autoSkill, skillKeys = false, {}
local lastCast, cycle, nextKey, lastSkill = {}, {}, 0, 0
local bridgeId, probing, nextProbe = nil, false, 0

-- Hook the game's own skill packets to read the real id instead of guessing it
env.OodOnPacket = function(remote, packet)
	if remote.Name ~= "dataRemoteEvent" or type(packet) ~= "table" then return end
	for i = 1, #packet - 1 do
		local data, id = packet[i], packet[i + 1]
		if type(data) == "table" and data[1] == "Skill" and type(id) == "string" and #id == 1 then
			bridgeId = string.byte(id)
		end
	end
end

-- installed once per session; re-running the script only swaps the handler above
if hookmetamethod and getnamecallmethod and checkcaller and not env.OodHooked then
	local old
	env.OodHooked = pcall(function()
		old = hookmetamethod(game, "__namecall", function(self, ...)
			local handler = env.OodOnPacket
			if handler and getnamecallmethod() == "FireServer" and not checkcaller() then
				pcall(handler, self, (...))
			end
			return old(self, ...)
		end)
	end)
end

local function send(remote, hrp, key, id)
	local aim = CFrame.lookAt(hrp.Position, target.part.Position)
	remote:FireServer({ { "Skill", key, aim }, string.char(id) })
end

-- The packet ends with a one-byte id and the game's Auto Skill just cycles 1-10.
-- Find the id the server accepts (it updates "A_End") and use only that one.
local function probe(tool, hrp, remote)
	probing = true
	task.spawn(function()
		local interrupted = false
		local ok = pcall(function()
			local window = 0.3 + 2 * LP:GetNetworkPing()
			for id = 1, 20 do
				local deadline = os.clock() + 2
				while tool:GetAttribute("A") and os.clock() < deadline do task.wait() end
				if bridgeId then return end -- the hook already got it
				if not farmEnabled or not isValid(target) or tool.Parent ~= LP.Character then
					interrupted = true
					return
				end
				local before = tool:GetAttribute("A_End")
				send(remote, hrp, "A", id)
				deadline = os.clock() + window
				repeat task.wait() until tool:GetAttribute("A_End") ~= before or os.clock() > deadline
				if tool:GetAttribute("A_End") ~= before then
					bridgeId = bridgeId or id
					return
				end
			end
		end)
		-- cut short (mob died, weapon changed): retry right away, not 30s later
		if interrupted or not ok then nextProbe = os.clock() + 1 end
		probing = false
	end)
end

-- runs every frame; M1 and skills have separate timers so neither waits for the other
table.insert(connections, RunService.Heartbeat:Connect(function()
	if not farmEnabled or probing or not isValid(target) then return end
	local char, _, hrp = getCharacter()
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool then return end

	local now = os.clock()
	local skills = ReplicatedStorage:FindFirstChild("Skill")
	local set = skills and skills:FindFirstChild(tool.Name)
	local bridge = ReplicatedStorage:FindFirstChild("BridgeNet2")
	local remote = bridge and bridge:FindFirstChild("dataRemoteEvent")
	if not set or not remote then
		if now - (lastCast.A or 0) >= 0.1 then
			lastCast.A = now
			tool:Activate()
		end
		return
	end

	-- the id is fixed for the whole server: once found it is never thrown away
	if not bridgeId and now >= nextProbe then
		nextProbe = now + 30
		tool:Activate() -- lets the game send its own packet for the hook
		probe(tool, hrp, remote)
		return
	end

	local function fire(key)
		-- the tool attribute is true while that skill is on cooldown
		if tool:GetAttribute(key) or now - (lastCast[key] or 0) < 0.1 then return false end
		lastCast[key] = now
		local id = bridgeId
		if not id then -- detection failed: cycle like the game does
			cycle[key] = (cycle[key] or 0) % 10 + 1
			id = cycle[key]
		end
		send(remote, hrp, key, id)
		return true
	end

	if autoSkill and now - lastSkill >= 0.05 then
		for _ = 1, #skillKeys do
			nextKey = nextKey % #skillKeys + 1
			local key = skillKeys[nextKey]
			if set:FindFirstChild(key) and fire(key) then
				lastSkill = now
				break
			end
		end
	end
	fire("A")
end))

---------------- Auto Store ----------------
local autoStore = false
local tried = setmetatable({}, { __mode = "k" }) -- tools already sent, so rejected ones aren't spammed

-- weapons / equipped specs stay out of storage
local function isSpec(tool)
	if tool.Name == weaponName or tool:GetAttribute("Z") ~= nil then return true end
	local using = LP:FindFirstChild("ItemUsing")
	for _, key in ipairs({ "Melee", "Sword", "Fruit", "Special" }) do
		local value = using and using:FindFirstChild(key)
		if value and value.Value == tool.Name then return true end
	end
	return false
end

local function storeItems()
	local system = game:GetService("ReplicatedStorage"):FindFirstChild("System")
	local inv = system and system:FindFirstChild("Inv")
	local remote = inv and inv:FindFirstChild("Inventory")
	local backpack = LP:FindFirstChildOfClass("Backpack")
	if not remote or not backpack then return end
	local counts = {}
	for _, container in ipairs({ backpack, LP.Character }) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and not tried[tool] and not isSpec(tool) then
				tried[tool] = true
				counts[tool.Name] = (counts[tool.Name] or 0) + 1
			end
		end
	end
	for name, count in pairs(counts) do
		if not autoStore or not running then return end
		pcall(remote.InvokeServer, remote, "Add", name, count)
		task.wait(0.3)
	end
end

task.spawn(function()
	while running do
		if autoStore then storeItems() end
		task.wait(1)
	end
end)

---------------- UI ----------------
local window = UI:CreateWindow("NeoHub", "Ood Piece")

local farmPage = window:AddTab("🎯 Auto Farm")
local combatPage = window:AddTab("🗡️ Combat")
local playerPage = window:AddTab("👤 Player")
local worldPage = window:AddTab("🗺️ World")
local configPage = window:AddTab("🔧 Config")
window:Layout({
	{ "⚔️ Farm", { "🎯 Auto Farm", "🗡️ Combat" } },
	{ "🌍 Game", { "👤 Player", "🗺️ World" } },
	{ "⚙️ System", { "🔧 Config" } },
})

local farm = farmPage:Section("🌾 Auto Farm")
local targets = farmPage:Section("👾 Select Mob")
local skills = combatPage:Section("✨ Auto Skills")
local attack = combatPage:Section("📍 Attack Position")
local stats = playerPage:Section("📊 Auto Stats")
local storage = playerPage:Section("🎒 Auto Store")
local island = worldPage:Section("🌀 Teleport")
local esp = worldPage:Section("👁️ ESP")
local config = configPage:Section("💾 Save & Unload")

local farmToggle = farm:Toggle({ Name = "Auto Farm", Flag = "farm", Callback = function(v)
	setFarm(v)
	if v and not next(selected) then notify("Auto Farm", "Select a mob first.") end
end })
local weaponDrop = farm:Dropdown({ Name = "Weapon", Flag = "weapon", Options = getWeapons(), Default = "Auto", Callback = function(v)
	weaponName = v ~= "Auto" and v or nil
end })

local function mobNames()
	scanMobs()
	local names = {}
	for name in pairs(known) do table.insert(names, name) end
	table.sort(names)
	return names
end

local mobDrop = targets:Dropdown({ Name = "Target Mob", Flag = "mobs", MultiSelect = true, Options = mobNames(), Default = {}, Callback = function(list)
	table.clear(selected)
	for _, name in ipairs(list) do selected[name] = true end
	target = nil
	holdCFrame, fought = nil, false
end })

local statToggle = stats:Toggle({ Name = "Auto Stats", Flag = "autoStats", Callback = function(v)
	autoStats = v
	if v and #statList == 0 then notify("Auto Stats", "Select a stat first.") end
end })
stats:Dropdown({ Name = "Stats", Flag = "statTargets", MultiSelect = true, Options = STAT_ORDER, Default = {}, Callback = function(list)
	local chosen, ordered = {}, {}
	for _, name in ipairs(list) do chosen[name] = true end
	for _, name in ipairs(STAT_ORDER) do
		if chosen[name] then table.insert(ordered, name) end
	end
	statList = ordered
end })
stats:Button({ Name = "Reset Stats", Callback = function()
	local remote = statRemote("ResetStats")
	if not remote then
		notify("Reset Stats", "Remote not found.")
		return
	end
	-- turn Auto Stats off so the refunded points are not spent again right away
	autoStats = false
	statToggle:Set(false)
	remote:FireServer()
	notify("Reset Stats", "Sent. Auto Stats is off.")
end })

skills:Toggle({ Name = "Auto Skills", Flag = "autoSkill", Callback = function(v) autoSkill = v end })
skills:Dropdown({ Name = "Skill Keys", Flag = "skillKeys", MultiSelect = true, Options = SKILL_KEYS, Default = { "Z", "X", "C", "V" }, Callback = function(list)
	skillKeys = table.clone(list)
end })
skillKeys = { "Z", "X", "C", "V" }

storage:Toggle({ Name = "Auto Store Items", Flag = "autoStore", Callback = function(v)
	autoStore = v
	table.clear(tried)
end })

local islandDrop = island:Dropdown({ Name = "Island", Flag = "island", Options = islandNames() })
island:Button({ Name = "Teleport to Island", Callback = function()
	local goal = islandMap[islandDrop:Get()]
	if not goal then
		notify("Teleport", "Select an island first.")
		return
	end
	farmToggle:Set(false)
	setFarm(false)
	teleportTo(goal)
end })
island:Button({ Name = "Refresh Islands", Callback = function() islandDrop:Refresh(islandNames()) end })

esp:Toggle({ Name = "Mob ESP", Flag = "mobEsp", Callback = function(v) mobEnabled = v end })
esp:Toggle({ Name = "Island ESP", Flag = "islandEsp", Callback = function(v)
	islandEnabled = v
	if v then buildIslands() else clearIslands() end
end })

attack:Dropdown({ Name = "Farm Position", Flag = "position", Options = { "Above", "Behind", "Below" }, Default = position, Callback = function(v) position = v end })
attack:Slider({ Name = "Follow Distance", Flag = "distance", Min = 3, Max = 20, Default = distance, Callback = function(v) distance = v end })
local highToggle = attack:Toggle({ Name = "Target Highest Mob", Flag = "targetHighest", Callback = function(v) targetHighest = v end })
highToggle:Set(true)

---------------- Config / Unload ----------------
local autoSave, restoring, lastSaved = false, true, nil

local function readConfig(file)
	if not (isfile and readfile and isfile(file)) then return end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
	if ok and type(data) == "table" then return data end
end

local function applyConfig(data)
	-- keep saved mobs / weapon selectable even if they have not spawned or loaded yet
	if type(data.mobs) == "table" then
		for _, name in ipairs(data.mobs) do known[name] = true end
		mobDrop:Refresh(mobNames())
	end
	if type(data.weapon) == "string" then
		local options = getWeapons()
		if not table.find(options, data.weapon) then table.insert(options, data.weapon) end
		weaponDrop:Refresh(options)
	end
	local function set(flagName)
		local control, value = UI.Controls[flagName], data[flagName]
		if control and value ~= nil then pcall(function() control:Set(value) end) end
	end
	-- options first, then toggles, Auto Farm last
	for flagName, value in pairs(data) do
		if type(value) ~= "boolean" then set(flagName) end
	end
	for flagName, value in pairs(data) do
		if type(value) == "boolean" and flagName ~= "farm" then set(flagName) end
	end
	set("farm")
end

local function loadConfig()
	local data = readConfig(CONFIG.File)
	if data then applyConfig(data) end
end

local function autoSaveNow()
	if not (autoSave and writefile) then return end
	pcall(function()
		local names, data, parts = {}, {}, {}
		for flagName in pairs(UI.Controls) do table.insert(names, flagName) end
		table.sort(names)
		for _, flagName in ipairs(names) do
			local value = UI.Controls[flagName]:Get()
			data[flagName] = value
			table.insert(parts, flagName .. "=" .. HttpService:JSONEncode({ value }))
		end
		-- only write when something actually changed
		local signature = table.concat(parts, ";")
		if signature ~= lastSaved then
			writefile(CONFIG.AutoFile, HttpService:JSONEncode(data))
			lastSaved = signature
		end
	end)
end

-- no Flag: this switch is not part of the manual Save/Load Config
local autoSaveToggle = config:Toggle({ Name = "Auto Save", Callback = function(v)
	if restoring then return end
	autoSave, lastSaved = v, nil
	if v then
		autoSaveNow()
	elseif isfile and isfile(CONFIG.AutoFile) then
		if delfile then
			pcall(delfile, CONFIG.AutoFile)
		else
			pcall(writefile, CONFIG.AutoFile, "")
		end
	end
end })

config:Button({ Name = "Save Config", Callback = function()
	local data = {}
	for flagName, control in pairs(UI.Controls) do data[flagName] = control:Get() end
	local ok = writefile and pcall(writefile, CONFIG.File, HttpService:JSONEncode(data))
	notify("Config", ok and "Saved." or "Save failed.")
end })
config:Button({ Name = "Load Config", Callback = loadConfig })

local function stop()
	if not running then return end
	autoSaveNow()
	running = false
	env.OodOnPacket = nil
	setFarm(false)
	for _, c in ipairs(connections) do c:Disconnect() end
	clearIslands()
	holder:Destroy()
	UI:Destroy()
	env.OodESPStop = nil
end
env.OodESPStop = stop
config:Button({ Name = "Unload Script", Callback = stop })

local autoData = readConfig(CONFIG.AutoFile)
if autoData then
	applyConfig(autoData)
	restoring = false
	autoSaveToggle:Set(true)
else
	loadConfig()
	restoring = false
end

---------------- Loops ----------------
-- auto scan: refresh the dropdowns only when their content changes
task.spawn(function()
	local mobKey, weaponKey
	while running do
		local names = mobNames()
		local key = table.concat(names, "\0")
		if key ~= mobKey then
			mobKey = key
			mobDrop:Refresh(names)
		end

		local weapons = getWeapons()
		if weaponName and not table.find(weapons, weaponName) then table.insert(weapons, weaponName) end
		local sorted = table.clone(weapons)
		table.sort(sorted)
		key = table.concat(sorted, "\0")
		if key ~= weaponKey then
			weaponKey = key
			weaponDrop:Refresh(weapons)
		end
		task.wait(1)
	end
end)

task.spawn(function()
	while running do
		task.wait(0.5)
		if running then autoSaveNow() end
	end
end)

task.spawn(function()
	while running do
		updateMobs()
		if islandEnabled then updateIslands() end
		task.wait(CONFIG.UpdateRate)
	end
end)

task.spawn(function()
	while running do
		local char, hum, hrp = getCharacter()
		if farmEnabled and char then
			if not isValid(target) then
				target = findTarget(hrp.Position)
			end
			if target then
				if targetHighest then target = highestNear(target) end
				equipWeapon(char, hum) -- attacks are sent by the combat loop
			else
				-- Nothing fought yet: hover where a selected mob was last seen
				if not fought then
					for name in pairs(selected) do
						if lastSeen[name] then
							holdCFrame = CFrame.new(lastSeen[name] + Vector3.new(0, distance, 0))
							break
						end
					end
				end
			end
		end
		task.wait(0.15)
	end
end)
