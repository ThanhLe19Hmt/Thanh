-- Sailor Piece | Auto Quest + Auto Farm (NeoHub)
local env = (getgenv and getgenv()) or _G
if env.SP_Unload then pcall(env.SP_Unload) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local QuestAccept = RS:WaitForChild("RemoteEvents"):WaitForChild("QuestAccept")
local QuestAbandon = RS.RemoteEvents:WaitForChild("QuestAbandon")
local RequestHit = RS:WaitForChild("CombatSystem"):WaitForChild("Remotes"):WaitForChild("RequestHit")
local RequestAbility = RS:WaitForChild("AbilitySystem"):WaitForChild("Remotes"):WaitForChild("RequestAbility")

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/NeoHub.lua"))()

-- order Z, X, C, V, F (latest log confirms Z = 1)
local SKILL_ORDER = { "Z", "X", "C", "V", "F" }
local S = { alive = true, farm = false, skills = { Z = true, X = true, C = true, V = true, F = true }, distance = 6, method = "Above", weapon = "Combat", autoSpawn = true, speed = 250, traveling = false, autoStat = false, stats = { Melee = true }, statAmount = 1, weakest = false }
local target, status = nil, "Off"
local learnTried = {} -- weapons already tried for animation learning during this farm session
local lastSpot = {} -- mob positions seen before, to return and wait for respawn
local spawnPoints = {} -- Set Spawn points (ProximityPrompt) seen before, saved to file
local mobHP = {} -- mob base name -> Humanoid.MaxHealth seen in game (saved to file, used to pick the weakest quest)
local mobSpot = {} -- mob name -> position seen before (saved to file, remembers unloaded islands too)

local function character()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return char, hum, root end
end

local function isAlive(m)
    local hum = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
    local root = m and m:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return hum, root end
end

local function teleport(cf)
    local _, _, root = character()
    if root then
        root.CFrame = cf
        root.AssemblyLinearVelocity = Vector3.zero
    end
end

-- game pushes you back on long teleports: fly in short hops, auto-slow if pushed back
local sweepFloor = Instance.new("Part")
sweepFloor.Name = "SP_SweepFloor"
sweepFloor.Size = Vector3.new(30, 1, 30)
sweepFloor.Anchored = true
sweepFloor.Transparency = 1
sweepFloor.CanQuery = false
sweepFloor.CanTouch = false

local function flyToRaw(pos)
    S.traveling = true
    local speed, bad, ok = S.speed, 0, false
    while S.alive and S.farm do
        local _, _, root = character()
        if not root then break end
        local delta = pos - root.Position
        local dist = delta.Magnitude
        if dist < 8 then ok = true; break end
        local nextPos = root.Position + delta.Unit * math.min(dist, speed * 0.1)
        sweepFloor.CFrame = CFrame.new(nextPos - Vector3.new(0, 3.5, 0))
        sweepFloor.Parent = workspace
        root.CFrame = CFrame.new(nextPos) * (root.CFrame - root.CFrame.Position)
        root.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.1)
        local _, _, r2 = character()
        if not r2 then break end
        if (r2.Position - nextPos).Magnitude > 25 then -- pushed back by the game
            bad = bad + 1
            speed = math.max(40, speed * 0.6)
            if bad > 12 then break end
        end
    end
    sweepFloor.Parent = nil
    S.traveling = false
    return ok
end

local function flyTo(pos)
    local okCall, res = pcall(flyToRaw, pos)
    if not okCall then
        warn("SP flyTo: " .. tostring(res))
        sweepFloor.Parent = nil
        S.traveling = false
        return false
    end
    return res
end

local portalTo -- assigned after scanSpawns exists

local function travel(cf)
    local _, _, root = character()
    if not root then return false end
    if (root.Position - cf.Position).Magnitude > 1500 and portalTo then portalTo(cf.Position) end
    root = select(3, character())
    if not root then return false end
    if (root.Position - cf.Position).Magnitude > 120 then
        pcall(function() LP:RequestStreamAroundAsync(cf.Position, 0.5) end)
        if not flyTo(cf.Position) then return false end
    end
    teleport(cf)
    return true
end

-- pick quest NPC by level, read from the text "Quest 1 • Lvl 0-99"
-- NPCs on far islands aren't loaded by streaming -> cache to file to remember every NPC ever seen
local HttpService = game:GetService("HttpService")
local CACHE_FILE = "SP_QuestCache.json"
local npcCache = {}

local function saveCache()
    if not writefile then return end
    local out = { npc = {}, spot = {}, mob = {}, spawn = {}, hp = mobHP, cur = S.curSpawn }
    for k, q in pairs(npcCache) do
        out.npc[k] = { low = q.low, high = q.high, cf = q.cf and { q.cf:GetComponents() } or nil }
    end
    for k, p in pairs(lastSpot) do out.spot[k] = { p.X, p.Y, p.Z } end
    for k, p in pairs(mobSpot) do out.mob[k] = { p.X, p.Y, p.Z } end
    for k, sp in pairs(spawnPoints) do out.spawn[k] = { cf = { sp.cf:GetComponents() } } end
    pcall(writefile, CACHE_FILE, HttpService:JSONEncode(out))
end

pcall(function()
    if not (isfile and isfile(CACHE_FILE)) then return end
    local d = HttpService:JSONDecode(readfile(CACHE_FILE))
    for k, q in pairs(d.npc or {}) do
        if q.cf then -- drop old entries from remote probing (no real position, wrong level)
            npcCache[k] = { name = k, low = q.low, high = q.high, cf = CFrame.new(table.unpack(q.cf)) }
        end
    end
    for k, p in pairs(d.spot or {}) do lastSpot[k] = Vector3.new(p[1], p[2], p[3]) end
    for k, p in pairs(d.mob or {}) do mobSpot[k] = Vector3.new(p[1], p[2], p[3]) end
    for k, sp in pairs(d.spawn or {}) do spawnPoints[k] = { key = k, cf = CFrame.new(table.unpack(sp.cf)) } end
    for k, v in pairs(d.hp or {}) do if type(v) == "number" then mobHP[k] = v end end
    S.curSpawn = d.cur
end)

-- ===== Quest: read ReplicatedStorage.Modules.QuestConfig.RepeatableQuests directly (no guessing) =====
-- each QuestNPCn has: title, recommendedLevel (level threshold), requirements[1] = { npcType = mob name, amount }
local QuestList = {}
do
    local ok, QC = pcall(function() return require(RS.Modules.QuestConfig) end)
    local rq = ok and type(QC) == "table" and QC.RepeatableQuests
    if rq then
        local lows = {}
        for name, q in pairs(rq) do
            if name:match("^QuestNPC%d+$") then
                local req = q.requirements and q.requirements[1]
                QuestList[name] = { name = name, low = q.recommendedLevel or 0, title = q.title, mob = req and req.npcType, amount = req and req.amount }
                lows[#lows + 1] = q.recommendedLevel or 0
            end
        end
        table.sort(lows)
        for name, q in pairs(QuestList) do
            q.high = 1e9
            for _, l in ipairs(lows) do
                if l > q.low then q.high = l - 1; break end
            end
            local old = npcCache[name]
            q.cf = old and old.cf -- NPC position known from last time
            npcCache[name] = q
        end
        for k in pairs(npcCache) do
            if not QuestList[k] then npcCache[k] = nil end
        end
    else
        warn("SP: cannot read QuestConfig: " .. tostring(QC))
    end
end

-- server returns the quest NPC matching the level + real position, even when the island isn't loaded
local arrowLevel
local function refreshArrow(level)
    arrowLevel = level
    local rf = RS.RemoteEvents:FindFirstChild("GetQuestArrowTarget")
    if not rf then return end
    local done, ok, res = false, false, nil
    task.spawn(function() ok, res = pcall(function() return rf:InvokeServer() end); done = true end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < 4 do task.wait(0.1) end
    if done and ok and type(res) == "table" and res.npcName and res.position then
        local q = QuestList[res.npcName]
        if q and (not q.cf or (q.cf.Position - res.position).Magnitude > 3) then
            q.cf = CFrame.new(res.position)
            saveCache()
        end
    end
end

-- learn each mob type's max HP from live mobs (throttled)
local lastHPScan = 0
local function recordHP()
    if os.clock() - lastHPScan < 2 then return end
    lastHPScan = os.clock()
    local folder = workspace:FindFirstChild("NPCs")
    local dirty = false
    for _, m in ipairs(folder and folder:GetChildren() or {}) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        if hum and hum.MaxHealth > 0 then
            local base = m.Name:gsub("%d+$", ""):lower()
            if base ~= "trainingdummy" and mobHP[base] ~= hum.MaxHealth then mobHP[base] = hum.MaxHealth; dirty = true end
        end
    end
    if dirty then task.defer(saveCache) end
end

local function findQuestNPC()
    recordHP()
    local folder = workspace:FindFirstChild("ServiceNPCs")
    local changed = false
    for _, npc in ipairs(folder and folder:GetChildren() or {}) do
        local q = QuestList[npc.Name]
        if q then
            local ok, cf = pcall(npc.GetPivot, npc)
            if ok and (not q.cf or (q.cf.Position - cf.Position).Magnitude > 3) then q.cf = cf; changed = true end
        end
    end
    if changed then saveCache() end
    local data = LP:FindFirstChild("Data")
    local level = data and data:FindFirstChild("Level") and data.Level.Value or 0
    local best
    if S.weakest then -- among unlocked quests, pick the one whose mob has the lowest known max HP
        local bestHP
        for _, q in pairs(QuestList) do
            local hp = q.mob and mobHP[q.mob:lower()]
            if level >= q.low and hp and q.cf and (not bestHP or hp < bestHP or (hp == bestHP and q.low > best.low)) then best, bestHP = q, hp end
        end
    end
    if not best then -- highest unlocked quest (default, or no HP data yet)
        for _, q in pairs(QuestList) do
            if level >= q.low and (not best or q.low > best.low) then best = q end
        end
    end
    return best, level
end

local function onScreen(obj)
    while obj and not obj:IsA("PlayerGui") do
        if obj:IsA("GuiObject") and not obj.Visible then return false end
        if obj:IsA("ScreenGui") and not obj.Enabled then return false end
        obj = obj.Parent
    end
    return true
end

-- returns the quest name if one is in progress
local function activeQuest()
    local ui = LP.PlayerGui:FindFirstChild("QuestUI")
    local info = ui and ui:FindFirstChild("QuestInfo", true)
    local req = info and info:FindFirstChild("QuestRequirement")
    local holder = info and info:FindFirstChild("QuestTitle")
    local title = holder and holder:FindFirstChild("QuestTitle")
    if not (req and title and (onScreen(req) or LP:GetAttribute("HideQuestUI"))) then return end
    local cur, need = req.Text:gsub(",", ""):match("(%d+)%s*/%s*(%d+)")
    if cur and tonumber(cur) < tonumber(need) then return title.Text end
end

-- mob name = model name minus trailing number; matched against quest name, longest name preferred
local function baseName(name)
    return (name:gsub("%d+$", ""))
end

local questMob = {} -- quest name -> mob name, remembered even while the mob is dead
local seenNames = {}
for base in pairs(mobSpot) do seenNames[base] = true end

local function findTarget(title)
    local folder = workspace:FindFirstChild("NPCs")
    if not folder then return end
    local dirty = false
    for _, m in ipairs(folder:GetChildren()) do
        local base = baseName(m.Name):lower()
        if base ~= "trainingdummy" then
            seenNames[base] = true
            if not mobSpot[base] then
                local ok, cf = pcall(m.GetPivot, m)
                if ok then mobSpot[base] = cf.Position; dirty = true end
            end
        end
    end

    -- match the longest name among all mobs ever seen (including dead ones)
    local q = S.questNPC and QuestList[S.questNPC]
    if not (q and q.title == title) then
        q = nil
        for _, x in pairs(QuestList) do
            if x.title == title then q = x; if x.name == S.questNPC then break end end
        end
    end
    local cfgMob = q and q.mob and q.mob:lower()
    local mobName = cfgMob
    if not (cfgMob and seenNames[cfgMob]) then -- this name hasn't been seen in game: fall back to matching by quest name
        local key = title:lower():gsub("%s", "")
        mobName = questMob[title] or cfgMob
        for base in pairs(seenNames) do
            if key:find(base, 1, true) and (not mobName or #base > #mobName) then mobName = base end
        end
    end
    if not mobName then return end
    questMob[title] = mobName
    -- if we know where the mob used to be (even on an unloaded island), use it as the waiting point
    if not lastSpot[title] and mobSpot[mobName] then lastSpot[title] = mobSpot[mobName]; dirty = true end

    local _, _, me = character()
    local best, dist
    for _, m in ipairs(folder:GetChildren()) do
        local _, root = isAlive(m)
        if root and baseName(m.Name):lower() == mobName then
            local d = me and (root.Position - me.Position).Magnitude or 0
            if not dist or d < dist then best, dist = m, d end
        end
    end
    if best and not lastSpot[title] then
        lastSpot[title] = best:GetPivot().Position
        dirty = true
    end
    if dirty then task.defer(saveCache) end
    return best
end

-- stand and wait on the ground where the mob spawns
local function waitAtSpawn(pos)
    local char, hum, me = character()
    if not me then return end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char, workspace:FindFirstChild("NPCs") }
    local hit = workspace:Raycast(pos + Vector3.new(0, 5, 0), Vector3.new(0, -100, 0), params)
    local ground = hit and hit.Position or pos
    local goal = ground + Vector3.new(0, me.Size.Y / 2 + math.max(hum.HipHeight, 2), 0)
    if (me.Position - goal).Magnitude > 8 then travel(CFrame.new(goal)) end
end

-- weapon types come from the game's own Modules.WeaponClassification.Tools (name -> Melee/Sword/...)
local weaponTypes
local function pickByType()
    if not S.weaponType or S.weaponType == "Manual" then return true end
    if not weaponTypes then
        local ok, m = pcall(function() return require(RS.Modules.WeaponClassification) end)
        weaponTypes = ok and type(m) == "table" and m.Tools or nil
        if not weaponTypes then return false end
    end
    local found = {}
    -- the held tool wins, then the current pick, then the first name in the backpack
    for _, box in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
        for _, t in ipairs(box:GetChildren()) do
            if t:IsA("Tool") and weaponTypes[t.Name] == S.weaponType then
                if box == LP.Character then S.weapon = t.Name; return true end
                found[#found + 1] = t.Name
            end
        end
    end
    if #found == 0 then return false end
    if not table.find(found, S.weapon) then
        table.sort(found)
        S.weapon = found[1]
    end
    return true
end

local function equip()
    pickByType()
    local char, hum = character()
    if not char or char:FindFirstChild(S.weapon) then return end
    local tool = LP.Backpack:FindFirstChild(S.weapon)
    if tool then hum:EquipTool(tool) end
end

local function weaponNames()
    local names = {}
    for _, container in ipairs({ LP.Backpack, LP.Character }) do
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") then names[#names + 1] = t.Name end
        end
    end
    return names
end

local function toSet(v)
    local set = {}
    if type(v) ~= "table" then v = { v } end
    for k, val in pairs(v) do
        if type(k) == "number" then set[val] = true elseif val then set[k] = true end
    end
    return set
end

-- ===== Attack animations: learned from your own clicks, replayed while farming =====
local UIS = game:GetService("UserInputService")
env.SP_Anims = env.SP_Anims or {} -- [weapon] = { animationId, ... }
local lastClick, animIndex, playing = 0, 0, nil
local tracks, animConn = {}, nil

local clickConn = UIS.InputBegan:Connect(function(input, processed)
    if not processed and (input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch) then
        lastClick = os.clock()
    end
end)

local function watchAnimations(char)
    if animConn then animConn:Disconnect() end
    tracks, playing = {}, nil
    local animator = char:WaitForChild("Humanoid"):WaitForChild("Animator", 10)
    if not animator then return end
    animConn = animator.AnimationPlayed:Connect(function(track)
        if (S.farm and not S.learning) or os.clock() - lastClick > 0.6 or not track.Animation or track.Looped then return end
        -- skip default movement animations (walk, jump, fall...)
        local animate = char:FindFirstChild("Animate")
        for _, d in ipairs(animate and animate:GetDescendants() or {}) do
            if d:IsA("Animation") and d.AnimationId == track.Animation.AnimationId then return end
        end
        local tool = char:FindFirstChildOfClass("Tool")
        if not tool then return end
        local list = env.SP_Anims[tool.Name] or {}
        env.SP_Anims[tool.Name] = list
        local id = track.Animation.AnimationId
        if not table.find(list, id) then list[#list + 1] = id end
    end)
end

local charConn = LP.CharacterAdded:Connect(watchAnimations)
if LP.Character then task.spawn(watchAnimations, LP.Character) end

local function playAttack()
    if playing and playing.IsPlaying then return end
    local list = env.SP_Anims[S.weapon]
    local _, hum = character()
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    if not (list and animator) then return end
    animIndex = animIndex % #list + 1
    local id = list[animIndex]
    if not tracks[id] then
        local anim = Instance.new("Animation")
        anim.AnimationId = id
        tracks[id] = animator:LoadAnimation(anim)
    end
    playing = tracks[id]
    playing.Priority = Enum.AnimationPriority.Action4
    playing.Looped = false
    playing:Play()
end

-- ===== Mobs currently on the map, grouped by name =====
local function scanMobs() -- returns { [displayName] = aliveCount }
    local folder = workspace:FindFirstChild("NPCs")
    local counts, key = {}, {}
    for _, m in ipairs(folder and folder:GetChildren() or {}) do
        if isAlive(m) then
            local base = baseName(m.Name)
            local low = base:lower()
            if low ~= "trainingdummy" then
                key[low] = key[low] or base
                counts[key[low]] = (counts[key[low]] or 0) + 1
                if not mobSpot[low] then
                    local ok, cf = pcall(m.GetPivot, m)
                    if ok then mobSpot[low] = cf.Position end
                end
            end
        end
    end
    return counts
end

local function nearestMob(low)
    local folder = workspace:FindFirstChild("NPCs")
    local _, _, me = character()
    local best, bd
    for _, m in ipairs(folder and folder:GetChildren() or {}) do
        local _, root = isAlive(m)
        if root and baseName(m.Name):lower() == low then
            local d = me and (root.Position - me.Position).Magnitude or 0
            if not bd or d < bd then best, bd = m, d end
        end
    end
    return best
end

-- ===== UI =====
local Window = Library:CreateWindow({
    Title = "NeoHub", Subtitle = "", Map = "Sailor Piece",
    ConfigName = "SailorPiece", Key = Enum.KeyCode.RightControl,
})

-- Tab Main: Auto Farm Level / Auto Farm Mob on the left, Status on the right
local Main = Window:CreateTab("Main", true, false):CreatePage("Auto Farm")
local Farm = Main:CreateSection("⚔️ Auto Farm", "Left")
local StatusSec = Main:CreateSection("📊 Status", "Right")
local Info = StatusSec:Paragraph({ Title = "Status", Content = status })

-- the two farm modes are exclusive: turning one on turns the other off (both share the Status box)
local LevelToggle, MobToggle
LevelToggle = Farm:Toggle({ Title = "Auto Farm Level", Id = "AutoFarm", Value = false, Callback = function(v)
    target = nil
    if v then
        S.mode, S.farm, learnTried = "level", true, {}
        if MobToggle then pcall(MobToggle.Set, false) end
    elseif S.mode == "level" then
        S.farm = false
    end
end })
MobToggle = Farm:Toggle({ Title = "Auto Farm Mob", Id = "AutoFarmMob", Value = false, Callback = function(v)
    target = nil
    if v then
        S.mode, S.farm, learnTried = "mob", true, {}
        if LevelToggle then pcall(LevelToggle.Set, false) end
    elseif S.mode == "mob" then
        S.farm = false
    end
end })

-- Select Mob: mobs currently on the map as "Name (count)", rescanned automatically
local MobDD, lastMobKey

local function mobOptions(counts)
    local names = {}
    for name in pairs(counts) do names[#names + 1] = name end
    if S.pickMob and not counts[S.pickMob] then counts[S.pickMob] = 0; names[#names + 1] = S.pickMob end -- keep the pick listed even if streamed out
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    local opts, sel = { "None" }, "None"
    for _, name in ipairs(names) do
        local label = name .. " (" .. counts[name] .. ")"
        opts[#opts + 1] = label
        if name == S.pickMob then sel = label end
    end
    return opts, sel, table.concat(opts, "|")
end

local function refreshMobs()
    local opts, sel, key = mobOptions(scanMobs())
    if MobDD and key ~= lastMobKey then
        lastMobKey = key
        pcall(MobDD.Load, opts, sel)
    end
end

local initOpts = mobOptions(scanMobs())
MobDD = Farm:Dropdown({ Title = "Select Mob", Id = "MobPick", Options = initOpts, Multi = false, Value = "None",
    Callback = function(v)
        S.pickMob = type(v) == "string" and v ~= "None" and (v:match("^(.-) %(%d+%)$") or v) or nil
        target = nil
    end })

-- Tab Setting > Setting: Farm on the left, Utility on the right
local SettingPage = Window:CreateTab("Setting", false, false):CreatePage("Setting")
local Setting = SettingPage:CreateSection("⚔️ Combat", "Left")
local Utility = SettingPage:CreateSection("⚙️ Utility", "Right")

S.weaponType = "Melee"
Setting:Dropdown({ Title = "Weapon", Id = "WeaponType", Options = { "Melee", "Sword", "Power" }, Multi = false, Value = "Melee",
    Callback = function(v)
        S.weaponType = v
        if pickByType() then learnTried[S.weapon] = nil end
    end })
Setting:Dropdown({ Title = "Skills", Id = "Skills", Options = SKILL_ORDER, Multi = true, Value = SKILL_ORDER,
    Callback = function(v) S.skills = toSet(v) end })
Setting:Dropdown({ Title = "Position", Id = "Method", Options = { "Above", "Behind" }, Multi = false, Value = "Above",
    Callback = function(v) S.method = v end })
Setting:Slider({ Title = "Distance", Id = "Distance", Min = 2, Max = 15, Value = 6, Callback = function(v) S.distance = v end })

Utility:Toggle({ Title = "Auto Set Spawn", Id = "AutoSpawn", Value = true, Callback = function(v) S.autoSpawn = v end })
Utility:Toggle({ Title = "Weakest Quest", Id = "WeakestQuest", Value = false, Callback = function(v) S.weakest = v end })

-- Auto Haki: HakiRemote("Toggle") flips on/off, so only fire when the arms have no Haki effect
do
    local enabled, fails, lastChar = false, 0, nil
    Utility:Toggle({ Title = "Auto Haki", Id = "AutoHaki", Value = false, Callback = function(v) enabled, fails = v, 0 end })

    local function hakiOn(char)
        for _, name in ipairs({ "Right Arm", "Left Arm", "RightHand", "LeftHand" }) do
            local arm = char:FindFirstChild(name)
            if arm and arm:FindFirstChild("Lightning Strike") then return true end
        end
        return false
    end

    task.spawn(function()
        local remote = RS.RemoteEvents:WaitForChild("HakiRemote")
        while S.alive do
            local char = character()
            if char and char ~= lastChar then
                lastChar, fails = char, 0
                task.wait(2) -- let the new character finish loading
            elseif char and enabled and fails < 3 then -- stop after 3 tries (Haki not unlocked / effect differs)
                if hakiOn(char) then
                    fails = 0
                else
                    remote:FireServer("Toggle")
                    fails = fails + 1
                    task.wait(2)
                end
            end
            task.wait(0.5)
        end
    end)
end

-- Disable VFX (only hides, never destroys: Auto Haki still needs the Haki emitters to exist)
do
    local Lighting = game:GetService("Lighting")
    local enabled, saved, conns = false, setmetatable({}, { __mode = "k" }), {}

    local function hide(d)
        if saved[d] then return end
        if d:IsA("ParticleEmitter") then
            saved[d] = { Enabled = d.Enabled, Transparency = d.Transparency }
            d.Enabled, d.Transparency = false, NumberSequence.new(1) -- transparency also covers :Emit()
        elseif d:IsA("Trail") or d:IsA("Beam") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("PostEffect") then
            saved[d] = { Enabled = d.Enabled }
            d.Enabled = false
        elseif d:IsA("Explosion") then
            d.Visible = false
        end
    end

    local function set(v)
        if v == enabled then return end
        enabled = v
        for _, c in ipairs(conns) do c:Disconnect() end
        table.clear(conns)
        if v then
            for _, root in ipairs({ workspace, Lighting }) do
                conns[#conns + 1] = root.DescendantAdded:Connect(function(d) pcall(hide, d) end)
                for _, d in ipairs(root:GetDescendants()) do pcall(hide, d) end
            end
        else
            for d, props in pairs(saved) do
                for k, val in pairs(props) do pcall(function() d[k] = val end) end
            end
            table.clear(saved)
        end
    end

    Utility:Toggle({ Title = "Disable VFX", Id = "DisableVFX", Value = false, Callback = set })
    task.spawn(function()
        while S.alive do task.wait(1) end
        set(false)
    end)
end

-- Anti AFK: Roblox kicks after 20 idle minutes; Idled fires well before that
do
    local enabled = true
    local vu = game:GetService("VirtualUser")
    local conn = LP.Idled:Connect(function()
        if not enabled then return end
        pcall(function()
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
    Utility:Toggle({ Title = "Anti AFK", Id = "AntiAFK", Value = true, Callback = function(v) enabled = v end })
    task.spawn(function()
        while S.alive do task.wait(1) end
        conn:Disconnect()
    end)
end

-- Tab Other > Stat
local Stat = Window:CreateTab("Other", false, false):CreatePage("Stat"):CreateSection("📊 Stat", "Left")
Stat:Toggle({ Title = "Auto Upgrade Stats", Id = "AutoStat", Value = false, Callback = function(v) S.autoStat = v end })
Stat:Dropdown({ Title = "Stats to Upgrade", Id = "StatPick", Options = { "Melee", "Defense", "Sword", "Power" }, Multi = true, Value = { "Melee" },
    Callback = function(v) S.stats = toSet(v) end })
Stat:Slider({ Title = "Points per Upgrade", Id = "StatAmount", Min = 1, Max = 100, Value = 1, Callback = function(v) S.statAmount = math.floor(v) end })

-- Tab Config: NeoHub built-in (Transparency + Save Manager), same as the JoodPiece script
local tabCfg = Window:CreateTab("Config", false, false)
local MySaveManager = Library.SaveManager
pcall(function()
    MySaveManager:SetFolder("MarvenRiz_SailorPiece")
    MySaveManager:BuildConfigTab(tabCfg)
end)

-- ===== Loops =====
-- invisible floor so the character "stands" instead of falling, keeping animations from freezing
local floor = Instance.new("Part")
floor.Name = "SP_Floor"
floor.Size = Vector3.new(6, 1, 6)
floor.Anchored = true
floor.Transparency = 1
floor.CanQuery = false
floor.CanTouch = false

-- force a standing pose while flying: disable falling states and play the game's own stand animation
local STATES = { Enum.HumanoidStateType.Freefall, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll }
local stanceHum, idleTrack

local function releaseStance()
    if idleTrack then idleTrack:Stop(); idleTrack = nil end
    if stanceHum then
        for _, st in ipairs(STATES) do stanceHum:SetStateEnabled(st, true) end
        stanceHum:ChangeState(Enum.HumanoidStateType.Freefall)
        stanceHum = nil
    end
end

local function holdStance(char, hum)
    if stanceHum ~= hum then
        releaseStance()
        stanceHum = hum
        for _, st in ipairs(STATES) do hum:SetStateEnabled(st, false) end
        local animate = char:FindFirstChild("Animate")
        local idle = animate and animate:FindFirstChild("idle")
        local anim = idle and idle:FindFirstChildOfClass("Animation")
        local animator = hum:FindFirstChildOfClass("Animator")
        if anim and animator then
            idleTrack = animator:LoadAnimation(anim)
            idleTrack.Priority = Enum.AnimationPriority.Movement
            idleTrack.Looped = true
            idleTrack:Play()
        end
    end
    if hum:GetState() ~= Enum.HumanoidStateType.Running then
        hum:ChangeState(Enum.HumanoidStateType.Running)
    end
end

local follow = RunService.Heartbeat:Connect(function()
    local _, troot = isAlive(target)
    local char, hum, me = character()
    if not (S.farm and troot and me) or S.traveling or S.busy then floor.Parent = nil; releaseStance(); return end
    holdStance(char, hum)

    if S.method == "Above" then -- hover above the head, looking straight down at the mob
        floor.Parent = nil
        teleport(CFrame.new(troot.Position + Vector3.new(0, S.distance, 0)) * CFrame.Angles(math.rad(-90), 0, 0))
        return
    end

    -- behind the mob, looking straight at it
    local pos
    do
        local back = -troot.CFrame.LookVector * Vector3.new(1, 0, 1)
        back = back.Magnitude > 0.1 and back.Unit or Vector3.zAxis
        pos = troot.Position + back * S.distance
    end

    local height = me.Size.Y / 2 + (hum.RigType == Enum.HumanoidRigType.R6 and 2 or hum.HipHeight)
    floor.CFrame = CFrame.new(pos - Vector3.new(0, height + 0.5, 0))
    floor.Parent = workspace

    -- only teleport when far off, don't overwrite position every frame
    local look = Vector3.new(troot.Position.X, pos.Y, troot.Position.Z)
    local facing = (look - me.Position) * Vector3.new(1, 0, 1)
    local turned = facing.Magnitude > 0.5 and me.CFrame.LookVector:Dot(facing.Unit) < 0.9
    if (me.Position - pos).Magnitude > 1.5 or turned then
        local cf = (look - pos).Magnitude > 0.1 and CFrame.lookAt(pos, look) or CFrame.new(pos)
        teleport(cf)
    end
end)

-- ===== Auto Set Spawn: set a respawn point near the quest island so you respawn right there after dying =====
-- Game: each island has a SpawnPointCrystal_<Island> model (visible from very far), with a CheckpointPrompt "Set Spawn" inside the Crystal.
-- On success the server moves your own SpawnLocation (LP.RespawnLocation) to the crystal.
local SPAWN_WORDS = { "spawn", "checkpoint", "respawn", "save point" }
local function hasSpawnWord(t)
    t = tostring(t or ""):lower()
    for _, w in ipairs(SPAWN_WORDS) do
        if t:find(w, 1, true) then return true end
    end
    return false
end

local function resolvePath(path)
    local cur = game
    for part in path:gmatch("[^%.]+") do
        cur = cur and cur:FindFirstChild(part)
    end
    return cur
end

local checkpointMsg = 0 -- time when the game announced "Checkpoint Enabled: ..."
local spawnMsgConn = LP:WaitForChild("PlayerGui").DescendantAdded:Connect(function(d)
    if d:IsA("TextLabel") then
        task.defer(function()
            if tostring(d.Text):find("Checkpoint Enabled", 1, true) then checkpointMsg = os.clock() end
        end)
    end
end)

local lastScan = 0
local function scanSpawns()
    lastScan = os.clock()
    local changed = false
    local function add(key, cf, prompt)
        local old = spawnPoints[key]
        if not old then changed = true end
        spawnPoints[key] = { key = key, cf = cf, prompt = prompt or (old and old.prompt) }
    end
    local foundModel = false
    for _, isl in ipairs(workspace:GetChildren()) do
        for _, c in ipairs(isl:GetChildren()) do
            if c:IsA("Model") and c.Name:match("^SpawnPointCrystal_") then
                local ok, cf = pcall(function() return c:GetPivot() end)
                if ok then add(c:GetFullName(), cf); foundModel = true end
            end
        end
    end
    if not foundModel then -- different game structure: search by prompt
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") and (d.Name == "CheckpointPrompt" or tostring(d.ActionText):lower():find("set spawn", 1, true)) then
                local ok, cf = pcall(function()
                    local p = d.Parent
                    return p:IsA("BasePart") and p.CFrame or p:GetPivot()
                end)
                if ok then add(d:GetFullName(), cf, d) end
            end
        end
    end
    if changed then saveCache() end
end

local function nearestSpawn(ref, maxDist)
    local best, bd
    for _, sp in pairs(spawnPoints) do
        local d = (sp.cf.Position - ref).Magnitude
        if d <= maxDist and (not bd or d < bd) then best, bd = sp, d end
    end
    return best
end

-- teleport via the game's portals: crystal nearest the destination, PortalId = the part after "SpawnPointCrystal_"
portalTo = function(pos)
    local TP = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("TeleportToPortal")
    if not TP then return false end
    if os.clock() - lastScan > 10 or next(spawnPoints) == nil then scanSpawns() end
    local best, bd
    for _, sp in pairs(spawnPoints) do
        local id = sp.key:match("SpawnPointCrystal_([%w_]+)$")
        local d = (sp.cf.Position - pos).Magnitude
        if id and (not bd or d < bd) then best, bd = { id = id, cf = sp.cf }, d end
    end
    local _, _, me = character()
    if not (best and me) then return false end
    if (me.Position - pos).Magnitude <= bd + 300 then return false end -- already closer to the destination than the portal
    status = "Portal teleport: " .. best.id
    S.busy = true
    TP:FireServer(best.id)
    local ok = false
    local t0 = os.clock()
    while os.clock() - t0 < 12 and S.farm and S.alive do
        task.wait(0.3)
        local _, _, r = character()
        if r and (r.Position - best.cf.Position).Magnitude < 400 then ok = true; break end
    end
    S.busy = false
    return ok
end

-- sweep the map grid (nearest first) until check() returns a result. Pass 1: ask the game to load the area (fast);
-- pass 2: actually fly hop by hop (slow but reliable). Quest NPCs and mobs seen on the way are cached.
local sweepFailed, visitedNPC = {}, {}
local function sweep(key, label, check, isActive, cooldown)
    if sweepFailed[key] and os.clock() - sweepFailed[key] < cooldown then return end
    local _, _, me = character()
    if not me then return end
    local origin = me.Position
    scanSpawns() -- island (crystal) positions known in advance
    local pts = { origin }
    for _, sp in pairs(spawnPoints) do pts[#pts + 1] = sp.cf.Position end
    for _, q in pairs(npcCache) do if q.cf then pts[#pts + 1] = q.cf.Position end end
    for _, p in pairs(lastSpot) do pts[#pts + 1] = p end
    for _, p in pairs(mobSpot) do pts[#pts + 1] = p end
    local minX, maxX, minZ, maxZ, sumY = math.huge, -math.huge, math.huge, -math.huge, 0
    for _, p in ipairs(pts) do
        minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
        minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
        sumY = sumY + p.Y
    end
    local margin = 3000
    minX, maxX, minZ, maxZ = minX - margin, maxX + margin, minZ - margin, maxZ + margin
    local height = sumY / #pts + 40
    local step = math.max(500, math.sqrt((maxX - minX) * (maxZ - minZ) / 400))
    local cells = {}
    for x = minX, maxX, step do
        for z = minZ, maxZ, step do cells[#cells + 1] = Vector3.new(x, height, z) end
    end
    table.sort(cells, function(a, b) return (a - origin).Magnitude < (b - origin).Magnitude end)
    -- scan islands with known positions FIRST (nearest first); the blind grid is only a fallback
    local islands = {}
    for _, sp in pairs(spawnPoints) do islands[#islands + 1] = sp.cf.Position + Vector3.new(0, 10, 0) end
    table.sort(islands, function(a, b) return (a - origin).Magnitude < (b - origin).Magnitude end)
    for i = #islands, 1, -1 do table.insert(cells, 1, islands[i]) end

    for pass = 1, 2 do
        for i, c in ipairs(cells) do
            if not (S.farm and S.alive and character()) or (isActive and not isActive()) then
                sweepFloor.Parent = nil
                return
            end
            status = ("%s (%s) %d/%d"):format(label, pass == 1 and "load" or "bay", i, #cells)
            if pass == 1 then
                pcall(function() LP:RequestStreamAroundAsync(c, 0.6) end)
            else
                if not flyTo(c) then break end
                task.wait(0.4)
            end
            findQuestNPC() -- cache newly seen quest NPCs
            local r = check()
            if r then
                sweepFloor.Parent = nil
                saveCache()
                return r
            end
        end
    end
    sweepFloor.Parent = nil
    sweepFailed[key] = os.clock()
    saveCache()
end

-- find the island of the current quest (mobs)
local function sweepFor(title)
    local r = sweep("mob:" .. title, "Scanning for quest mobs", function()
        local t = findTarget(title)
        return t or (lastSpot[title] and true) or nil
    end, function() return activeQuest() == title end, 60)
    if r ~= true then return r end
end

-- find a new quest NPC when the level exceeds the known NPC's range
local function discoverNPC()
    sweep("npc", "Scanning for new quest NPC", function()
        local n = findQuestNPC()
        return n and n.cf and n or nil
    end, nil, 300)
end

-- auto-learn animations: basic-attack a few times with the selected weapon, recording the animations the game plays
local function learnAnimations()
    local weapon = S.weapon
    learnTried[weapon] = true
    S.learning = true
    pcall(function()
        equip()
        task.wait(0.8) -- wait for the equip animation to finish to avoid learning it by mistake
        local okV, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
        for i = 1, 6 do
            if not (S.farm and S.alive and character()) or S.weapon ~= weapon then break end
            equip()
            status = ("Learning attack animation: %d/6 (learned %d)"):format(i, #(env.SP_Anims[weapon] or {}))
            lastClick = os.clock()
            if okV and VIM then
                local vp = workspace.CurrentCamera.ViewportSize
                pcall(function()
                    VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 0)
                    VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 0)
                end)
            end
            local char = character()
            local tool = char and char:FindFirstChild(weapon)
            if tool then pcall(function() tool:Activate() end) end
            RequestHit:FireServer()
            task.wait(0.6)
        end
    end)
    S.learning = false
end

local function spawnIsSet(sp)
    local rl = LP.RespawnLocation
    if rl and rl.Parent then return (rl.Position - sp.cf.Position).Magnitude < 80 end
    return S.curSpawn == sp.key
end

local function findSpawnPrompt(sp)
    if sp.prompt and sp.prompt.Parent then return sp.prompt end
    local inst = resolvePath(sp.key)
    if not inst then return nil end
    if inst:IsA("ProximityPrompt") then return inst end
    return inst:FindFirstChild("CheckpointPrompt", true) or inst:FindFirstChildWhichIsA("ProximityPrompt", true)
end

local function promptPos(prompt, sp)
    local p = prompt.Parent
    if p then
        if p:IsA("Attachment") then return p.WorldPosition end
        if p:IsA("BasePart") then return p.Position end
        if p:IsA("Model") then return p:GetPivot().Position end
    end
    return sp.cf.Position
end

local function setSpawn(sp)
    status = "Set Spawn: " .. sp.key
    S.busy = true -- block follow from dragging the character away
    local ok, res = pcall(function()
        if not travel(CFrame.new(sp.cf.Position + Vector3.new(0, 4, 0))) then return false end
        pcall(function() LP:RequestStreamAroundAsync(sp.cf.Position, 1) end)
        local prompt
        for _ = 1, 25 do -- wait for the Crystal to finish loading
            prompt = findSpawnPrompt(sp)
            if prompt then break end
            task.wait(0.2)
        end
        if not prompt then return false end
        sp.prompt = prompt
        pcall(function()
            prompt.RequiresLineOfSight = false
            prompt.MaxActivationDistance = math.max(prompt.MaxActivationDistance, 20)
        end)
        for attempt = 1, 3 do
            local t = os.clock()
            teleport(CFrame.new(promptPos(prompt, sp) + Vector3.new(0, 3, 0)))
            task.wait(0.3)
            if fireproximityprompt and attempt ~= 2 then
                pcall(fireproximityprompt, prompt)
            else -- hold the real key for the prompt's hold duration
                local okV, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
                if okV and VIM and prompt.KeyboardKeyCode ~= Enum.KeyCode.Unknown then
                    pcall(function()
                        VIM:SendKeyEvent(true, prompt.KeyboardKeyCode, false, game)
                        task.wait(prompt.HoldDuration + 0.3)
                        VIM:SendKeyEvent(false, prompt.KeyboardKeyCode, false, game)
                    end)
                end
            end
            for _ = 1, 10 do -- wait for game confirmation
                task.wait(0.25)
                teleport(CFrame.new(promptPos(prompt, sp) + Vector3.new(0, 3, 0)))
                if checkpointMsg > t or spawnIsSet(sp) then return true end
            end
        end
        return false
    end)
    S.busy = false
    if not ok then warn("SP setSpawn: " .. tostring(res)) end
    return ok and res or false
end

local spawnTried = {}
-- returns true if it just did something (fly/scan/set) so step rests one tick
local function ensureSpawn(title)
    local ref = lastSpot[title]
    if not ref then
        local _, troot = isAlive(target)
        ref = troot and troot.Position
    end
    if not ref then return false end
    if os.clock() - lastScan > 10 then scanSpawns() end
    local sp = nearestSpawn(ref, 2500)
    if not sp then return false end -- no crystal near this island: don't set
    if spawnIsSet(sp) then S.curSpawn = sp.key; return false end
    if spawnTried[sp.key] and os.clock() - spawnTried[sp.key] < 120 then return false end
    spawnTried[sp.key] = os.clock()
    if setSpawn(sp) then
        S.curSpawn = sp.key
        saveCache()
    end
    return true
end

local function attackTarget()
    equip()
    local learned = env.SP_Anims[S.weapon]
    if (not learned or #learned == 0) and not learnTried[S.weapon] then
        learnAnimations()
        return
    end
    if not learned or #learned == 0 then status = status .. "\nCould not learn animation, using Tool:Activate" end
    if env.SP_Anims[S.weapon] then
        playAttack()
    else
        local char = character()
        local tool = char and char:FindFirstChild(S.weapon)
        if tool then tool:Activate() end -- let the game run the animation itself if it listens to Tool.Activated
    end
    status = status .. "\nAttack animations learned: " .. #(env.SP_Anims[S.weapon] or {})
    RequestHit:FireServer()
end

-- farm the mob picked in the dropdown (ignores quests): teleport to it, then attack
local function pickStep()
    if not S.pickMob then target = nil; status = "Select a mob first"; return end
    local low = S.pickMob:lower()
    if not (isAlive(target) and baseName(target.Name):lower() == low) then target = nearestMob(low) end
    if not target then
        status = "Waiting for mob: " .. S.pickMob
        floor.Parent = nil
        releaseStance()
        if mobSpot[low] then waitAtSpawn(mobSpot[low]) end
        return
    end
    status = "Farming: " .. S.pickMob .. " → " .. target.Name
    local _, troot = isAlive(target)
    local _, _, me = character()
    if troot and me and (troot.Position - me.Position).Magnitude > 150 then
        status = "Flying to mob: " .. target.Name
        travel(CFrame.new(troot.Position + Vector3.new(0, 5, 0)))
        return
    end
    attackTarget()
end

local function step()
    if not character() then target = nil; status = "Waiting to respawn"; return end
    if S.mode == "mob" then return pickStep() end
    local title = activeQuest()
    local npc, level = findQuestNPC()
    -- level exceeds the known NPC's range: scan for a new quest NPC (get level range + real position from the NPC)
    if S.farm and arrowLevel ~= level then refreshArrow(level); npc, level = findQuestNPC() end
    if S.farm and (not npc or not npc.cf) then
        status = "Quest NPC position unknown, scanning"
        discoverNPC()
        npc, level = findQuestNPC()
    end
    -- enough level for a higher NPC: abandon the old quest to take the new one
    if title and npc and S.questNPC ~= npc.name then
        local cur
        if S.weakest then -- weakest-HP mode: keep an in-progress quest that is still valid for our level
            for _, q in pairs(QuestList) do
                if q.title == title and level >= q.low then cur = q; break end
            end
        end
        if title == npc.title then
            S.questNPC = npc.name -- already on the correct quest
        elseif cur then
            S.questNPC = cur.name
        else
            status = "Switching to new quest: " .. npc.name
            target = nil
            QuestAbandon:FireServer("repeatable")
            task.wait(0.5)
            title = nil
        end
    end
    if not title then
        target = nil
        if not npc then status = "Quest NPC not found, go to the island matching your level"; return end
        status = "Accepting quest: " .. npc.name
        if npc.cf then travel(npc.cf * CFrame.new(0, 0, -4)) end
        task.wait(0.5)
        if S.farm then
            QuestAccept:FireServer(npc.name)
            S.questNPC = npc.name
        end
        task.wait(1)
        return
    end
    if not isAlive(target) then target = findTarget(title) end
    if not target then
        status = "Waiting for mob respawn: " .. title
        floor.Parent = nil
        releaseStance()
        if lastSpot[title] then
            waitAtSpawn(lastSpot[title])
        elseif npc and npc.cf and not visitedNPC[npc.name] then
            visitedNPC[npc.name] = true
            travel(npc.cf * CFrame.new(0, 0, -4)) -- fly to the NPC so the game loads mobs around it
            task.wait(0.5)
        else
            target = sweepFor(title)
        end
        return
    end
    status = title .. " → " .. target.Name
    if S.autoSpawn and ensureSpawn(title) then return end
    local _, troot = isAlive(target)
    local _, _, me = character()
    if troot and me and (troot.Position - me.Position).Magnitude > 150 then
        status = "Flying to mob: " .. target.Name
        travel(CFrame.new(troot.Position + Vector3.new(0, 5, 0)))
        return
    end
    local data = LP:FindFirstChild("Data")
    if npc and data and not S.weakest and data.Level.Value > npc.high then
        status = status .. "\nOutleveled this quest, next island unknown"
    end
    attackTarget()
end

local main = task.spawn(function()
    while S.alive do
        if S.farm then
            local ok, err = pcall(step)
            if not ok then status = "Error: " .. tostring(err); warn("SP: " .. tostring(err)) end
        else
            status = "Off"
        end
        pcall(function() Info:SetContent(status) end)
        task.wait(0.15)
    end
end)

local skills = task.spawn(function()
    while S.alive do
        for i, key in ipairs(SKILL_ORDER) do
            if S.farm and S.skills[key] and isAlive(target) then
                RequestAbility:FireServer(i)
                task.wait(0.08)
            end
        end
        task.wait(0.1)
    end
end)

-- Auto Upgrade Stats: RemoteEvents.AllocateStat:FireServer(<Melee|Defense|Sword|Power>, <points>), remaining points = Data.StatPoints
local statThread = task.spawn(function()
    local pts = LP:WaitForChild("Data"):WaitForChild("StatPoints")
    local remote = RS:WaitForChild("RemoteEvents"):WaitForChild("AllocateStat")
    while S.alive do
        if S.autoStat and pts.Value > 0 then
            local before = pts.Value
            for _, name in ipairs({ "Melee", "Defense", "Sword", "Power" }) do
                if S.autoStat and S.stats[name] and pts.Value > 0 then
                    remote:FireServer(name, math.min(S.statAmount, pts.Value))
                    task.wait(0.1)
                end
            end
            if pts.Value == before then task.wait(2) end -- no stat selected / server rejected
        else
            task.wait(0.5)
        end
    end
end)

local mobThread = task.spawn(function()
    while S.alive do
        pcall(refreshMobs)
        task.wait(3)
    end
end)

task.spawn(function()
    task.wait(1)
    pcall(function() MySaveManager:LoadAutoloadConfig() end)
end)

env.SP_Unload = function()
    S.alive, S.farm, S.busy = false, false, false
    follow:Disconnect()
    floor:Destroy()
    sweepFloor:Destroy()
    releaseStance()
    clickConn:Disconnect()
    spawnMsgConn:Disconnect()
    charConn:Disconnect()
    if animConn then animConn:Disconnect() end
    if playing then playing:Stop() end
    pcall(task.cancel, main)
    pcall(task.cancel, skills)
    pcall(task.cancel, statThread)
    pcall(task.cancel, mobThread)
    pcall(function() Window:Destroy() end)
    env.SP_Unload = nil
end
-- ===== ESP: mobs, players, islands =====
do
    local E = { mob = false, player = false, island = false, hp = true, range = 2000 }
    local holder = Instance.new("Folder")
    holder.Name = "SP_ESP"
    if not pcall(function() holder.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
        holder.Parent = LP:WaitForChild("PlayerGui")
    end
    local tags = {} -- key (model or island name) -> tag

    local function label(parent, y, h, size, color)
        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Position, t.Size = UDim2.new(0, 0, 0, y), UDim2.new(1, 0, 0, h)
        t.Font, t.TextSize, t.TextColor3 = Enum.Font.GothamBold, size, color
        t.TextStrokeTransparency = 0.3
        t.Parent = parent
        return t
    end

    local function newTag(adornee, color, offset)
        local g = Instance.new("BillboardGui")
        g.Adornee, g.AlwaysOnTop = adornee, true
        g.Size = UDim2.fromOffset(160, 40)
        g.StudsOffsetWorldSpace = Vector3.new(0, offset, 0)
        local t = { gui = g, name = label(g, 0, 16, 14, color), info = label(g, 16, 13, 12, Color3.new(1, 1, 1)) }
        local bar = Instance.new("Frame")
        bar.Position, bar.Size = UDim2.new(0.2, 0, 0, 31), UDim2.new(0.6, 0, 0, 5)
        bar.BackgroundColor3, bar.BorderSizePixel = Color3.fromRGB(30, 30, 30), 0
        bar.Parent = g
        local fill = Instance.new("Frame")
        fill.BorderSizePixel = 0
        fill.Parent = bar
        t.bar, t.fill = bar, fill
        g.Parent = holder
        return t
    end

    local function remove(key)
        local t = tags[key]
        if not t then return end
        t.gui:Destroy()
        if t.att then t.att:Destroy() end
        tags[key] = nil
    end

    local function short(n)
        if n >= 1e9 then return string.format("%.1fB", n / 1e9) end
        if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
        if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
        return tostring(math.floor(n))
    end

    local function unit(model, name, color, origin, seen)
        local hum, root = isAlive(model)
        if not hum then return end
        local dist = (root.Position - origin).Magnitude
        if dist > E.range then return end
        seen[model] = true
        local t = tags[model]
        if t and t.gui.Adornee ~= root then remove(model); t = nil end
        if not t then t = newTag(root, color, 4); tags[model] = t end
        local r = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        t.name.Text = name .. "  [" .. math.floor(dist) .. "m]"
        t.info.Text = E.hp and (short(hum.Health) .. " / " .. short(hum.MaxHealth) .. " (" .. math.floor(r * 100) .. "%)") or ""
        t.bar.Visible = E.hp
        t.fill.Size = UDim2.fromScale(r, 1)
        t.fill.BackgroundColor3 = Color3.fromHSV(r * 0.33, 0.9, 1) -- red -> green
    end

    local lastIsland = 0
    local function update()
        local cam = workspace.CurrentCamera
        local _, _, me = character()
        local origin = me and me.Position or cam.CFrame.Position
        local seen = {}
        if E.mob then
            local folder = workspace:FindFirstChild("NPCs")
            for _, m in ipairs(folder and folder:GetChildren() or {}) do
                if not m.Name:match("^QuestNPC") then
                    unit(m, (m.Name:gsub("%d+$", "")), Color3.fromRGB(255, 90, 90), origin, seen)
                end
            end
        end
        if E.player then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then unit(p.Character, p.DisplayName, Color3.fromRGB(80, 200, 255), origin, seen) end
            end
        end
        if E.island then
            if os.clock() - lastIsland > 10 then lastIsland = os.clock(); pcall(scanSpawns) end
            for key, sp in pairs(spawnPoints) do
                local name = key:match("SpawnPointCrystal_(.+)$")
                if name then
                    local id = "island:" .. name
                    seen[id] = true
                    local t = tags[id]
                    if not t then
                        local att = Instance.new("Attachment")
                        att.Parent = workspace.Terrain
                        t = newTag(att, Color3.fromRGB(255, 220, 70), 25)
                        t.att, t.bar.Visible = att, false
                        tags[id] = t
                    end
                    t.att.WorldPosition = sp.cf.Position
                    t.name.Text = "🏝 " .. name
                    t.info.Text = math.floor((sp.cf.Position - origin).Magnitude) .. "m"
                end
            end
        end
        for key in pairs(tags) do
            if not seen[key] then remove(key) end
        end
    end

    local sec = SettingPage:CreateSection("👁 ESP", "Left")
    sec:Toggle({ Title = "ESP Mob", Id = "EspMob", Value = false, Callback = function(v) E.mob = v end })
    sec:Toggle({ Title = "ESP Player", Id = "EspPlayer", Value = false, Callback = function(v) E.player = v end })
    sec:Toggle({ Title = "ESP Island", Id = "EspIsland", Value = false, Callback = function(v) E.island = v end })
    sec:Toggle({ Title = "Show HP", Id = "EspHP", Value = true, Callback = function(v) E.hp = v end })
    sec:Slider({ Title = "Mob/Player Range", Id = "EspRange", Min = 100, Max = 10000, Value = 2000, Callback = function(v) E.range = v end })

    local thread = task.spawn(function()
        while S.alive do
            pcall(update)
            task.wait(0.2)
        end
    end)

    local oldUnload = env.SP_Unload
    env.SP_Unload = function()
        pcall(task.cancel, thread)
        for key in pairs(tags) do remove(key) end
        holder:Destroy()
        oldUnload()
    end
end
