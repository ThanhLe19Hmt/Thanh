-- ============================================================
-- SAKURA | Arise Crossover | MarvenRiz UI Lib
-- New standalone script (separate from the Jood Piece script, same UI library).
-- Included: Auto Farm, Auto Arise, Rewards, ESP (Mob/Island/Player), VFX + accessories remover, low graphics.
-- Remote format taken from AriseScan.txt (BridgeNet2 / Jolt buffer).
-- ============================================================

local Players  = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer
local alive = true
local conns = {}

-- =================== LOAD MARVENRIZ UI LIB (same as Jood Piece script) ===================
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/MarvenRizLib.lua"))()

local Window = Library:CreateWindow({
    Title = "MarvenRiz Hub",
    Subtitle = "Map : Arise Crossover",
    Size = UDim2.fromOffset(500, 370),
    AccentColor = Color3.fromRGB(50, 150, 255),
    SideBarWidth = 120,
    Logo = "rbxassetid://87526284179554",
    LogoSize = 32,
    SphereText = false,
    SphereImage = "rbxassetid://87526284179554",
    SphereIconSize = 38,
    Map = "AriseCrossover",
})

-- =================== VFX / PERFORMANCE ===================
local VFX = {
    enabled = false, destroy = false, post = false, low = false, acc = false, extreme = false,
    conn = nil, postOrig = {}, lowOrig = nil,
}

local VFX_CLASSES = {
    ParticleEmitter = true, Beam = true, Trail = true,
    Fire = true, Smoke = true, Sparkles = true, Explosion = true,
    Highlight = true, ForceField = true,
}
-- extreme cleanup: lights, decals/textures, surface appearance (always destroyed)
local EXTREME_CLASSES = {
    PointLight = true, SpotLight = true, SurfaceLight = true,
    Decal = true, Texture = true, SurfaceAppearance = true,
}
-- accessories + clothing
local ACC_CLASSES = { Accessory = true, Shirt = true, Pants = true, ShirtGraphic = true }

local function anyStrip() return VFX.enabled or VFX.acc or VFX.extreme end

local function stripVFX(inst)
    local c = inst.ClassName
    local isVfx = VFX.enabled and VFX_CLASSES[c]
    local isExt = VFX.extreme and EXTREME_CLASSES[c]
    local isAcc = VFX.acc and ACC_CLASSES[c]
    if not (isVfx or isExt or isAcc) then return end
    if isAcc or isExt or VFX.destroy then pcall(function() inst:Destroy() end) return end
    pcall(function()
        if c == "ParticleEmitter" then
            inst.Enabled = false
            inst.Rate = 0
            inst.Lifetime = NumberRange.new(0) -- :Emit() then produces nothing
        elseif c == "Explosion" then
            inst.Visible = false
            inst.BlastPressure = 0
        elseif c == "Trail" then
            inst.Enabled = false
            inst.Lifetime = 0
        elseif c == "ForceField" then
            inst.Visible = false
        else
            inst.Enabled = false
        end
    end)
end

local function sweepVFX()
    local n = 0
    for _, d in ipairs(Workspace:GetDescendants()) do
        if not alive or not anyStrip() then return end
        stripVFX(d)
        n += 1
        if n % 400 == 0 then task.wait() end -- batches: no freeze on big maps
    end
end

local function refreshStrip()
    if VFX.conn then pcall(function() VFX.conn:Disconnect() end); VFX.conn = nil end
    if not anyStrip() then return end
    task.spawn(sweepVFX)
    VFX.conn = Workspace.DescendantAdded:Connect(stripVFX)
end

local function applyVFX(on) VFX.enabled = on; refreshStrip() end
local function applyAcc(on) VFX.acc = on; refreshStrip() end
local function applyExtreme(on) VFX.extreme = on; refreshStrip() end

-- Lighting post effects (bloom, blur, sunrays, color correction, depth of field)
local POST_CLASSES = { BloomEffect = true, BlurEffect = true, SunRaysEffect = true, ColorCorrectionEffect = true, DepthOfFieldEffect = true }
local postConns = {}
local function disablePost(e)
    if not POST_CLASSES[e.ClassName] then return end
    if VFX.postOrig[e] == nil then
        local ok, v = pcall(function() return e.Enabled end)
        if ok then VFX.postOrig[e] = v end
    end
    pcall(function() e.Enabled = false end)
end
local function applyPost(on)
    VFX.post = on
    for _, c in ipairs(postConns) do pcall(function() c:Disconnect() end) end
    postConns = {}
    if on then
        for _, p in ipairs({ Lighting, Workspace.CurrentCamera }) do
            for _, e in ipairs(p:GetChildren()) do disablePost(e) end
            table.insert(postConns, p.ChildAdded:Connect(disablePost)) -- effects the game adds later
        end
    else
        for e, was in pairs(VFX.postOrig) do pcall(function() e.Enabled = was end) end
        VFX.postOrig = {}
    end
end

-- low graphics: quality level 1, no shadows, no terrain decoration, calm water, no atmosphere/env reflections, lowest mesh detail
local function applyLow(on)
    VFX.low = on
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    if on then
        if not VFX.lowOrig then
            local o = { shadows = Lighting.GlobalShadows }
            pcall(function() o.quality = settings().Rendering.QualityLevel end)
            pcall(function() o.mesh = settings().Rendering.MeshPartDetailLevel end)
            pcall(function() o.diff = Lighting.EnvironmentDiffuseScale; o.spec = Lighting.EnvironmentSpecularScale end)
            local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
            if atmo then o.atmo = { atmo, atmo.Density, atmo.Haze, atmo.Glare } end
            if terrain then o.deco = terrain.Decoration; o.wave = terrain.WaterWaveSize; o.refl = terrain.WaterReflectance end
            VFX.lowOrig = o
        end
        pcall(function() Lighting.GlobalShadows = false end)
        pcall(function() Lighting.EnvironmentDiffuseScale = 0; Lighting.EnvironmentSpecularScale = 0 end)
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04 end)
        local a = VFX.lowOrig.atmo
        if a then pcall(function() a[1].Density = 0; a[1].Haze = 0; a[1].Glare = 0 end) end
        if terrain then
            pcall(function() terrain.Decoration = false end)
            pcall(function() terrain.WaterWaveSize = 0; terrain.WaterReflectance = 0 end)
        end
    elseif VFX.lowOrig then
        local o = VFX.lowOrig
        pcall(function() Lighting.GlobalShadows = o.shadows end)
        if o.diff then pcall(function() Lighting.EnvironmentDiffuseScale = o.diff; Lighting.EnvironmentSpecularScale = o.spec end) end
        if o.quality then pcall(function() settings().Rendering.QualityLevel = o.quality end) end
        if o.mesh then pcall(function() settings().Rendering.MeshPartDetailLevel = o.mesh end) end
        if o.atmo then pcall(function() local a = o.atmo; a[1].Density = a[2]; a[1].Haze = a[3]; a[1].Glare = a[4] end) end
        if terrain then
            if o.deco ~= nil then pcall(function() terrain.Decoration = o.deco end) end
            if o.wave ~= nil then pcall(function() terrain.WaterWaveSize = o.wave end) end
            if o.refl ~= nil then pcall(function() terrain.WaterReflectance = o.refl end) end
        end
        VFX.lowOrig = nil
    end
end

-- =================== FARM / ARISE ===================
-- Verified from the scans:
--  * every action = ONE buffer + {} through ReplicatedStorage.BridgeNet2.Jolt.Utils.Remotes.Jolt_Reliable
--    buffer = [len][name] 0x41 0x10 { 0x18 [len][key] 0x18 [len][value] }* 0x00   (76B PunchAttack / 77B EnemyCapture)
--    ENEMY_EVENT {Event="PunchAttack", Enemy=<id>}   ENEMY_EVENT {Event="EnemyCapture", Enemy=<id>}
--  * enemies: Workspace.__Main.__Enemies.Client.<32-char id> (model) + .Server.<same id> (Part with HP/Dead/SoulMine attrs)
--  * a dead enemy is NOT removed: the SAME model stays as a corpse (Client attr IsDeadEffect=true, ArisePrompt appears
--    while it can be extracted, Arised=true after) and later RESPAWNS reusing the same id.
--    => "alive" must be checked with those attributes, never by "has no ArisePrompt".
local FARM = { enabled = false, arise = false, destroy = false, destroyed = 0, destroyAt = {}, direct = false, all = true, range = 1000, dist = 6, delay = 0.5,
               ariseDelay = 1.2, aoe = 45, killed = 0, tries = 0, arised = 0, target = nil, useTp = true, t0 = 0,
               skip = {}, ariseAt = {}, status = nil,
               normal = true, shadows = true, petTp = true, petRadius = 3 }

-- status only shows the Auto Farm fight (mob, HP, kills); nothing from Arise/Destroy/other features
local function farmStatus(m) if FARM.status and (FARM.enabled or m == "OFF") then pcall(FARM.status, m) end end

-- the game's own modules (their sources were read from AriseSource): used instead of re-implementing their logic
local MODS = {}
local function mod(key, path)
    if MODS[key] then return MODS[key] end
    local obj = ReplicatedStorage
    for _, n in ipairs(path) do obj = obj and obj:FindFirstChild(n) end
    if obj and obj:IsA("ModuleScript") then
        local ok, m = pcall(require, obj)
        if ok and m then MODS[key] = m end
    end
    return MODS[key]
end

local function joltRemote()
    local b = ReplicatedStorage:FindFirstChild("BridgeNet2")
    local j = b and b:FindFirstChild("Jolt")
    local u = j and j:FindFirstChild("Utils")
    local r = u and u:FindFirstChild("Remotes")
    return r and r:FindFirstChild("Jolt_Reliable")
end

local function joltBuffer(name, kv)
    local size = 1 + #name + 2 + 1
    for _, p in ipairs(kv) do size += 2 + #p[1] + 2 + #p[2] end
    local b = buffer.create(size)
    local o = 0
    buffer.writeu8(b, o, #name); buffer.writestring(b, o + 1, name); o += 1 + #name
    buffer.writeu8(b, o, 0x41); buffer.writeu8(b, o + 1, 0x10); o += 2
    for _, p in ipairs(kv) do
        for _, str in ipairs(p) do
            buffer.writeu8(b, o, 0x18); buffer.writeu8(b, o + 1, #str); buffer.writestring(b, o + 2, str); o += 2 + #str
        end
    end
    buffer.writeu8(b, o, 0)
    return b
end

local function enemyEvent(event, id)
    local r = joltRemote()
    if not r then return false end
    return pcall(function() r:FireServer(joltBuffer("ENEMY_EVENT", { { "Event", event }, { "Enemy", id } }), {}) end)
end

local function enemiesRoot()
    local m = Workspace:FindFirstChild("__Main")
    return m and m:FindFirstChild("__Enemies")
end
local function enemiesFolder() local e = enemiesRoot(); return e and e:FindFirstChild("Client") end
local function serverPart(id)
    local e = enemiesRoot()
    local f = e and e:FindFirstChild("Server")
    return f and f:FindFirstChild(id)
end

local function enemyRoot(m) return m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart) end

-- real mob name: looks for a string attribute (Name/EnemyName/MobName/...) on the model or its server part,
-- then Humanoid.DisplayName; cached per enemy id. Falls back to "Mob" (use the Debug button to see what the game stores).
local NAME_KEYS = { "Name", "EnemyName", "MobName", "DisplayName", "Title", "ID", "Id", "Model" }
local nameCache = {}
local function validName(v, id) return type(v) == "string" and v ~= "" and v ~= id and #v < 40 end
local function mobName(m)
    local c = nameCache[m.Name]
    if c then return c end
    local sp = serverPart(m.Name)
    local found
    for _, o in ipairs({ m, sp or m }) do
        for _, k in ipairs(NAME_KEYS) do
            local v = o:GetAttribute(k)
            if validName(v, m.Name) then found = v break end
        end
        if found then break end
        for k, v in pairs(o:GetAttributes()) do
            local kl = k:lower()
            if validName(v, m.Name) and (kl:find("name", 1, true) or kl:find("enemy", 1, true) or kl:find("mob", 1, true)) then found = v break end
        end
        if found then break end
    end
    if not found then
        local h = m:FindFirstChildOfClass("Humanoid")
        if h and validName(h.DisplayName, m.Name) then found = h.DisplayName end
    end
    if found then
        local lv = sp and sp:GetAttribute("Level")
        if lv then found = found .. " Lv" .. tostring(lv) end
        nameCache[m.Name] = found
    end
    return found or "Mob"
end

local function isAlive(m)
    if not m.Parent then return false end
    if m:GetAttribute("IsDeadEffect") == true or m:GetAttribute("Arised") == true then return false end
    local r = enemyRoot(m)
    if not r or r:FindFirstChild("ArisePrompt") then return false end
    local sp = serverPart(m.Name)
    if sp then
        if sp:GetAttribute("Dead") == true or sp:GetAttribute("SoulMine") == true then return false end
        local el = mod("enemy", { "SharedModules", "Enemies", "EnemyLocal" })
        if el and type(el.Dead) == "function" then
            local ok, dead = pcall(el.Dead, sp)
            if ok and dead == true then return false end
        end
    end
    return true
end

local function myRoot()
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health > 0 and root then return root end
end

-- alive enemies within `radius`, nearest first
local function aliveEnemies(root, radius)
    local f = enemiesFolder()
    local list = {}
    if not f then return list end
    local now = tick()
    for _, m in ipairs(f:GetChildren()) do
        if m:IsA("Model") and #m.Name == 32 and (FARM.skip[m.Name] or 0) < now and isAlive(m) then
            local d = (enemyRoot(m).Position - root.Position).Magnitude
            if d <= radius then table.insert(list, { m = m, d = d }) end
        end
    end
    table.sort(list, function(x, y) return x.d < y.d end)
    return list
end

-- a corpse whose soul can be extracted right now
local function nextArise(root, at)
    at = at or FARM.ariseAt
    local f = enemiesFolder()
    if not f then return end
    local best, bd, now = nil, FARM.range, tick()
    for _, m in ipairs(f:GetChildren()) do
        if m:IsA("Model") and #m.Name == 32 and m:GetAttribute("Arised") ~= true and now - (at[m.Name] or 0) > 10 then
            local r = enemyRoot(m)
            if r and r:FindFirstChild("ArisePrompt") then
                local d = (r.Position - root.Position).Magnitude
                if d < bd then best, bd = m, d end
            end
        end
    end
    return best
end

-- SHADOWS TELEPORT: moves YOUR shadow models next to the target together with you.
-- Looks in Workspace.__Main.<folder containing "pet"> for a folder named like you (or models with an Owner attribute = you).
local PETS = { list = {}, at = 0, folder = "-" }
local function petModels()
    if tick() - PETS.at < 1 then return PETS.list end
    PETS.at = tick()
    local list = {}
    local main = Workspace:FindFirstChild("__Main")
    local pets = main and main:FindFirstChild("__Pets")
    local mine = pets and pets:FindFirstChild(tostring(LP.UserId)) -- one Folder per equipped shadow
    local cl = pets and pets:FindFirstChild("__Client")           -- the visible shadow Models, same names
    if mine and cl then
        for _, f in ipairs(mine:GetChildren()) do
            local m = cl:FindFirstChild(f.Name)
            if m and m:IsA("Model") then table.insert(list, m) end
        end
        PETS.folder = cl:GetFullName()
    end
    PETS.list = list
    return list
end

local function movePets(center)
    if not FARM.petTp then return end
    local list = petModels()
    for i, m in ipairs(list) do
        if m.Parent then
            local a = (i / #list) * math.pi * 2
            pcall(function() m:PivotTo(CFrame.new(center + Vector3.new(math.cos(a) * FARM.petRadius, 0, math.sin(a) * FARM.petRadius))) end)
        end
    end
end

-- Arise: the prompt disappears the moment the capture is resolved (success or no chances left); if it stays
-- but its text changes ("3 Chances!" -> "2 Chances!") a chance was used -> retry at once. No fixed sleeps.
local function ariseTarget(m)
    FARM.ariseAt[m.Name] = tick()
    for i = 1, 3 do
        local r, root = m.Parent and enemyRoot(m), myRoot()
        local prompt = r and r:FindFirstChild("ArisePrompt")
        if not (alive and FARM.arise and not FARM.destroy and root and prompt) then break end
        root.CFrame = CFrame.new(r.Position + Vector3.new(0, 0, FARM.dist), r.Position)
        root.AssemblyLinearVelocity = Vector3.zero
        movePets(r.Position)
        local before = prompt.ActionText
        enemyEvent("EnemyCapture", m.Name)
        FARM.tries += 1
        local t0 = tick()
        while tick() - t0 < FARM.ariseDelay do
            task.wait(0.05)
            if not (prompt.Parent and m.Parent) or prompt.ActionText ~= before then break end
        end
        if not prompt.Parent then break end
    end
    -- the game sets Arised a few seconds later: count it in the background, do not wait for it
    task.spawn(function()
        local t = tick()
        while alive and m.Parent and tick() - t < 8 do
            if m:GetAttribute("Arised") == true then FARM.arised += 1; return end
            task.wait(0.25)
        end
    end)
end

-- Auto Destroy: same corpse prompt as Arise, but sends ENEMY_EVENT {Event="EnemyDestroy"} instead of EnemyCapture.
-- (event name taken from the game's destroy option; the prompt disappears once the corpse is resolved)
local function destroyTarget(m)
    FARM.destroyAt[m.Name] = tick()
    for i = 1, 2 do
        local r, root = m.Parent and enemyRoot(m), myRoot()
        local prompt = r and r:FindFirstChild("ArisePrompt")
        if not (alive and FARM.destroy and root and prompt) then break end
        root.CFrame = CFrame.new(r.Position + Vector3.new(0, 0, FARM.dist), r.Position)
        root.AssemblyLinearVelocity = Vector3.zero
        enemyEvent("EnemyDestroy", m.Name)
        local t0 = tick()
        while tick() - t0 < FARM.ariseDelay do
            task.wait(0.05)
            if not (prompt.Parent and m.Parent) then break end
        end
        if not (prompt.Parent and m.Parent) then FARM.destroyed += 1 break end
    end
end

-- PetsController.AutoEnemy(enemy) is what the game itself calls right after a punch (NoviceSendShadows):
-- it sends PET_EVENT {Event="Attack", Enemy=id, PetPos=<positions of YOUR shadows>} so they attack that enemy.
-- AutoEnemy builds PetPos from the game's INTERNAL pet table (not from the models we teleport), so the server/clients
-- still think the shadows are far away and make them walk. We hook the game's PET_EVENT bridge and rewrite the positions
-- inside PetPos of every "Attack" event so they are next to the target.
local petHook = { bridge = nil, installed = false, err = nil, orig = "-", sent = "-", count = 0, hooked = {}, names = "?" }

local function ser(v, d, max)
    d = d or 0
    max = max or 8
    if type(v) ~= "table" then
        if typeof(v) == "Vector3" then return string.format("V3(%.0f,%.0f,%.0f)", v.X, v.Y, v.Z) end
        if typeof(v) == "CFrame" then local p = v.Position return string.format("CF(%.0f,%.0f,%.0f)", p.X, p.Y, p.Z) end
        return tostring(v)
    end
    if d >= 3 then return "{...}" end
    local t, n = {}, 0
    for k, x in pairs(v) do
        n += 1
        if n > max then table.insert(t, "...") break end
        table.insert(t, tostring(k) .. "=" .. ser(x, d + 1, max))
    end
    return "{" .. table.concat(t, ", ") .. "}"
end

local function retarget(v, pos, st)
    local t = typeof(v)
    if t == "Vector3" or t == "CFrame" then
        st.i += 1
        local a = st.i * 2.4
        local p = pos + Vector3.new(math.cos(a) * FARM.petRadius, 0, math.sin(a) * FARM.petRadius)
        return t == "Vector3" and p or CFrame.new(p)
    elseif t == "table" then
        local out = {}
        for k, x in pairs(v) do out[k] = retarget(x, pos, st) end
        return out
    end
    return v
end

local function gameBridgeFromAutoEnemy()
    local pc = mod("pets", { "SharedModules", "Pets", "PetsController" })
    local gu = (debug and debug.getupvalues) or getupvalues
    if pc and type(pc.AutoEnemy) == "function" and gu then
        local ok, u = pcall(gu, pc.AutoEnemy)
        if ok and type(u) == "table" then
            for _, v in pairs(u) do
                if type(v) == "table" and rawget(v, "_name") ~= nil then return v end
            end
        end
    end
end

local function hookBridge(b)
    if petHook.hooked[b] then return true end
    local ok = pcall(function()
        local old = b.Fire
        b.Fire = function(self, tbl, ...)
            if type(tbl) == "table" and tbl.Event == "Attack" and tbl.PetPos ~= nil then
                petHook.orig = ser(tbl.PetPos)
                local m = FARM.target
                local er = m and m.Parent and enemyRoot(m)
                if er and alive and FARM.enabled and FARM.petTp and FARM.useTp then
                    tbl.PetPos = retarget(tbl.PetPos, er.Position, { i = 0 })
                    petHook.count += 1
                end
                petHook.sent = ser(tbl.PetPos)
            end
            return old(self, tbl, ...)
        end
    end)
    if ok then petHook.hooked[b] = true end
    return ok
end

local function installPetHook()
    if petHook.installed then return end
    local list = {}
    local gb = gameBridgeFromAutoEnemy()
    if gb then table.insert(list, gb) end
    local ok, rb = pcall(function()
        return require(ReplicatedStorage:WaitForChild("BridgeNet2")).ReferenceBridge("PET_EVENT")
    end)
    if ok and rb and rb ~= gb then table.insert(list, rb) end
    petHook.bridge = gb
    local any = false
    for _, b in ipairs(list) do if hookBridge(b) then any = true end end
    petHook.installed = any
    petHook.err = any and nil or ("no bridge hooked (game bridge " .. tostring(gb ~= nil) .. ", reference " .. tostring(ok and rb ~= nil) .. ")")
    petHook.names = gb and tostring(rawget(gb, "_name")) or "?"
end

local function sendShadows(enemy)
    installPetHook()
    local pc = mod("pets", { "SharedModules", "Pets", "PetsController" })
    if pc and type(pc.AutoEnemy) == "function" then
        task.spawn(function() pcall(pc.AutoEnemy, enemy) end)
        return true
    end
    return false
end

-- WeaponsModule.Click(input) is the game's own click handler: punch animation + PunchAttack on the nearest
-- enemy + visual. We call it with a fake left click.
local FAKE_INPUT = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown }
local function realPunch()
    local wm = mod("weapons", { "SharedModules", "WeaponsModule" })
    if wm and type(wm.Click) == "function" then
        task.spawn(function() pcall(wm.Click, FAKE_INPUT, false) end)
        return true
    end
    return false
end

-- FOLLOW: glued to the target every frame (it keeps moving), attacks are sent by a separate loop
local followConn = RunService.Heartbeat:Connect(function()
    if not (alive and FARM.enabled and FARM.useTp) then return end
    local m = FARM.target
    local er = m and m.Parent and enemyRoot(m)
    local root = er and myRoot()
    if not root then return end
    root.CFrame = CFrame.new(er.Position + Vector3.new(0, 0, FARM.dist), er.Position)
    root.AssemblyLinearVelocity = Vector3.zero
end)
table.insert(conns, followConn)

-- shadows: forced next to the target at the very end of the render step (the game's pet controller moves them earlier)
RunService:BindToRenderStep("MR_PetTp", Enum.RenderPriority.Last.Value + 1, function()
    if not (alive and FARM.enabled and FARM.useTp) then return end
    local m = FARM.target
    local er = m and m.Parent and enemyRoot(m)
    if er then movePets(er.Position) end
end)

-- ATTACK: independent of movement -> keeps hitting while following (or without moving at all in direct mode)
task.spawn(function()
    while alive do
        task.wait(FARM.delay)
        if not FARM.enabled then continue end
        local m = FARM.target
        if m and isAlive(m) then
            if not (FARM.normal and realPunch()) then enemyEvent("PunchAttack", m.Name) end
            if FARM.shadows then
                local er = enemyRoot(m)
                if er and FARM.useTp then movePets(er.Position) end -- PetPos is read from their CURRENT position
                sendShadows(m)
            end
            if FARM.all then
                local root = myRoot()
                if root then
                    local n = 0
                    for _, e in ipairs(aliveEnemies(root, FARM.aoe)) do
                        if e.m ~= m then
                            enemyEvent("PunchAttack", e.m.Name)
                            n += 1
                            if n >= 8 then break end
                        end
                    end
                end
            end
        end
    end
end)

-- TARGETING / ARISE arbiter
task.spawn(function()
    while alive do
        task.wait(0.05)
        if not (FARM.enabled or FARM.arise or FARM.destroy) then FARM.target = nil; continue end
        local root = myRoot()
        if not root then FARM.target = nil; continue end
        if not joltRemote() then farmStatus("Jolt_Reliable remote not found"); task.wait(1); continue end

        if FARM.arise and not FARM.destroy then
            local d = nextArise(root)
            if d then FARM.target = nil; ariseTarget(d); continue end
        end
        if FARM.destroy then
            local d = nextArise(root, FARM.destroyAt)
            if d then FARM.target = nil; destroyTarget(d); continue end
        end
        if not FARM.enabled then FARM.target = nil; continue end

        local m = FARM.target
        if m and not isAlive(m) then
            if m.Parent then FARM.killed += 1 end -- corpse / soul available / respawn pending
            m = nil
        end
        if m and tick() - FARM.t0 > 30 then FARM.skip[m.Name] = tick() + 15; m = nil end -- stuck on one target
        if not m then
            local list = aliveEnemies(root, FARM.range)
            m = list[1] and list[1].m
            FARM.target = m
            FARM.t0 = tick()
            FARM.useTp = (not FARM.direct) or FARM.normal
            if not m then
                farmStatus("No alive enemy in range | killed " .. FARM.killed)
                task.wait(0.4)
            end
        elseif FARM.direct and not FARM.normal and not FARM.useTp and tick() - FARM.t0 > 8 then
            FARM.useTp = true -- direct hits did not kill it in 8s: follow it instead
        end
        if m then
            local sp = serverPart(m.Name)
            farmStatus(string.format("%s %s | HP %s\nkilled %d",
                FARM.normal and "Normal punch" or (FARM.useTp and "Following" or "Direct hit"), mobName(m), sp and tostring(sp:GetAttribute("HP")) or "?",
                FARM.killed))
        end
    end
end)

-- =================== REWARDS / AUTO CLAIM ===================
-- Verified from AriseCallSites: the game sends plain tables through its own bridges:
--   require(ReplicatedStorage.BridgeNet2).ReferenceBridge("GENERAL_EVENT"):Fire({Event = "...", ...})
-- so we reuse the game's bridge (no manual buffers) with exactly the tables the game's own buttons send.
local RW = { interval = 30, on = {}, sent = 0, status = nil, bridges = {} }

local function rwStatus(m) if RW.status then pcall(RW.status, m) end end

local function getBridge(name)
    if RW.bridges[name] then return RW.bridges[name] end
    local ok, b = pcall(function()
        return require(ReplicatedStorage:WaitForChild("BridgeNet2")).ReferenceBridge(name)
    end)
    if ok and b then RW.bridges[name] = b; return b end
end

local function fireBridge(name, tbl)
    local b = getBridge(name)
    if not b then rwStatus("BridgeNet2 bridge " .. name .. " not available"); return false end
    RW.sent += 1
    return pcall(function() b:Fire(tbl) end)
end
local function general(tbl) return fireBridge("GENERAL_EVENT", tbl) end

local REWARDS = {
    { id = "quests", title = "Auto Claim Quests", desc = "Daily, weekly and world quests (ClaimAllQuests)",
      run = function()
          for _, t in ipairs({ "Daily", "Weekly", "Normal" }) do general({ Event = "ClaimAllQuests", Type = t }); task.wait(0.4) end
      end },
    { id = "achievements", title = "Auto Claim Achievements", desc = "AchievementsAction ClaimAll",
      run = function() general({ Event = "AchievementsAction", Action = "ClaimAll" }) end },
    { id = "battlepass", title = "Auto Claim Battle Pass", desc = "BattlePass ClaimAll",
      run = function() general({ Event = "BattlePass", Action = "ClaimAll" }) end },
    { id = "season", title = "Auto Claim Event Season", desc = "SeasonAction ClaimAll + Cauldron",
      run = function()
          general({ Event = "SeasonAction", Action = "ClaimAll" }); task.wait(0.4)
          general({ Event = "SeasonAction", Action = "CauldronClaimAll" })
      end },
    { id = "island", title = "Auto Claim Island Levels", desc = "IslandLevelsAction ClaimAll + ClaimRuns",
      run = function()
          general({ Event = "IslandLevelsAction", Action = "ClaimAll" }); task.wait(0.4)
          general({ Event = "IslandLevelsAction", Action = "ClaimRuns" })
      end },
    { id = "expedition", title = "Auto Claim Expeditions", desc = "ExpeditionAction ClaimAll",
      run = function() general({ Event = "ExpeditionAction", Action = "ClaimAll" }) end },
    { id = "gifts", title = "Auto Claim Gifts", desc = "Claims every gift in Gifts.NotClaimed",
      run = function()
          local okm, cd = pcall(function() return require(ReplicatedStorage.SharedModules.ClientData) end)
          if not (okm and cd) then return end
          local okg, list = pcall(cd.Get, "Gifts", "NotClaimed")
          if okg and type(list) == "table" then
              for id in pairs(list) do general({ Event = "ClaimGift", Id = id }); task.wait(0.4) end
          end
      end },
    -- Ancient Hospital opens at minutes 00 and 30 for about 15 min (text in the Entries script); join = HLRaidAction Join
    { id = "hospital", title = "Auto Join Hospital Raid", desc = "At minute 00 and 30 sends HLRaidAction Join (up to 3 tries per window)", every = 5,
      run = function()
          local now = workspace:GetServerTimeNow()
          local minute = math.floor(now / 60) % 60
          local window = math.floor(now / 1800)
          RW.hl = RW.hl or { window = -1, tries = 0, last = 0 }
          if RW.hl.window ~= window then RW.hl = { window = window, tries = 0, last = 0 } end
          if minute % 30 < 15 and RW.hl.tries < 3 and now - RW.hl.last > 15 then
              RW.hl.tries += 1
              RW.hl.last = now
              general({ Event = "HLRaidAction", Action = "Join" })
          end
      end },
    { id = "rebirth", title = "Auto Rebirth (when allowed)", desc = "RebirthPlayer: RESETS your level (+75 stat points each). The server refuses it until you qualify",
      run = function() general({ Event = "RebirthPlayer" }) end },
}

task.spawn(function()
    local nextAt = {}
    while alive do
        task.wait(1)
        local active = {}
        for _, f in ipairs(REWARDS) do
            if RW.on[f.id] then
                table.insert(active, f.id)
                if tick() >= (nextAt[f.id] or 0) then
                    nextAt[f.id] = tick() + (f.every or RW.interval)
                    pcall(f.run)
                end
            end
        end
        if #active > 0 then
            rwStatus(string.format("Active: %s\nEvery %ds | requests sent: %d", table.concat(active, ", "), RW.interval, RW.sent))
        end
    end
end)

-- =================== ESP (Mob / Island / Player) ===================
-- BillboardGui labels refreshed 5x/s (cheap); only the nearest ESP.max mobs are drawn.
local ESP = { mob = false, island = false, player = false, range = 2000, max = 40, gui = nil, items = {},
              islands = {}, islandAt = 0, scanning = false, box = false, islandNames = {}, islandOrder = {}, islandWorld = {} }

local function espFolder()
    if ESP.gui and ESP.gui.Parent then return ESP.gui end
    local f = Instance.new("Folder")
    f.Name = "MR_ESP"
    local ok, p = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    f.Parent = (ok and p) or LP:WaitForChild("PlayerGui")
    ESP.gui = f
    return f
end

local function espDestroy(it)
    pcall(function() it.gui:Destroy() end)
    if it.box then pcall(function() it.box:Destroy() end) end
end

local function espShow(key, adornee, color, text, tickId, maxDist)
    local it = ESP.items[key]
    if not (it and it.gui.Parent and it.gui.Adornee == adornee) then
        if it then espDestroy(it) end
        local g = Instance.new("BillboardGui")
        g.AlwaysOnTop = true
        g.Size = UDim2.fromOffset(150, 34)
        g.StudsOffset = Vector3.new(0, 3, 0)
        g.ResetOnSpawn = false
        g.Adornee = adornee
        g.Parent = espFolder()
        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Size = UDim2.fromScale(1, 1)
        t.TextColor3 = color
        t.TextStrokeTransparency = 0.4
        t.Font = Enum.Font.GothamBold
        t.TextSize = 12
        t.Parent = g
        it = { gui = g, label = t }
        ESP.items[key] = it
    end
    it.gui.MaxDistance = maxDist
    it.label.Text = text
    it.seen = tickId
end

-- islands: Models/Folders whose name contains "island" (outermost match only). Cached part = label anchor.
local function scanIslands()
    -- islands = the game's own spawn points: Workspace.__Extra.__Spawns.<MapName> (SpawnLocation); real names from Indexer.MapInfo
    local found = {}
    local ex = Workspace:FindFirstChild("__Extra")
    local sp = ex and ex:FindFirstChild("__Spawns")
    local okm, info = pcall(function() return require(ReplicatedStorage.Indexer.MapInfo) end)
    if sp then
        for _, c in ipairs(sp:GetChildren()) do
            if c:IsA("BasePart") then
                found[c] = c
                local mi = okm and type(info) == "table" and info[c.Name]
                ESP.islandNames[c] = type(mi) == "table" and mi.Name or c.Name
                ESP.islandOrder[c] = type(mi) == "table" and mi.Order or 99
                ESP.islandWorld[c] = type(mi) == "table" and mi.World or nil
            end
        end
    end
    return found
end

local function espClear()
    for k, it in pairs(ESP.items) do espDestroy(it); ESP.items[k] = nil end
end

task.spawn(function()
    local tickId = 0
    while alive do
        task.wait(0.2)
        if not (ESP.mob or ESP.island or ESP.player) then
            if next(ESP.items) then espClear() end
            continue
        end
        tickId += 1
        local root = myRoot()
        if root then
            local pos = root.Position
            if ESP.player then
                for _, p in ipairs(Players:GetPlayers()) do
                    local ch = p ~= LP and p.Character
                    local r = ch and ch:FindFirstChild("HumanoidRootPart")
                    if r then
                        local d = (r.Position - pos).Magnitude
                        if d <= ESP.range then
                            local h = ch:FindFirstChildOfClass("Humanoid")
                            espShow(p, r, Color3.fromRGB(80, 255, 120),
                                string.format("%s [%d HP]\n%dm", p.DisplayName, h and math.floor(h.Health) or 0, math.floor(d)),
                                tickId, ESP.range)
                        end
                    end
                end
            end
            if ESP.mob then
                local list = aliveEnemies(root, ESP.range)
                for i = 1, math.min(#list, ESP.max) do
                    local e = list[i]
                    local sp = serverPart(e.m.Name)
                    espShow(e.m, enemyRoot(e.m), Color3.fromRGB(255, 90, 90),
                        string.format("%s [HP %s]\n%dm", mobName(e.m), sp and tostring(sp:GetAttribute("HP")) or "?", math.floor(e.d)),
                        tickId, ESP.range)
                    -- hitbox: outline box around the whole mob model
                    local it = ESP.items[e.m]
                    if ESP.box then
                        if not (it.box and it.box.Parent) then
                            local b = Instance.new("SelectionBox")
                            b.Color3 = Color3.fromRGB(255, 90, 90)
                            b.LineThickness = 0.04
                            b.SurfaceTransparency = 1
                            b.Adornee = e.m
                            b.Parent = espFolder()
                            it.box = b
                        end
                    elseif it.box then
                        it.box:Destroy(); it.box = nil
                    end
                end
            end
            if ESP.island then
                if not ESP.scanning and tick() - ESP.islandAt > 20 then
                    ESP.scanning, ESP.islandAt = true, tick()
                    task.spawn(function() ESP.islands = scanIslands(); ESP.scanning = false end)
                end
                for d, part in pairs(ESP.islands) do
                    if part and d.Parent and part.Parent then
                        espShow(d, part, Color3.fromRGB(255, 220, 80),
                            string.format("%s\n%dm", ESP.islandNames[d] or d.Name, math.floor((part.Position - pos).Magnitude)),
                            tickId, 1e6)
                    end
                end
            end
        end
        for k, it in pairs(ESP.items) do
            if it.seen ~= tickId then espDestroy(it); ESP.items[k] = nil end
        end
    end
end)


-- =================== DUNGEON PLACE / AUTO DUNGEON / AUTO RANK UP ===================
-- From the scan: every dungeon (incl. Dark Dungeon and the rank test) runs in ONE place "Arise Dungeon" (PlaceId below).
-- The place is known when the script starts, so the UI is simply built differently there (no tab hiding needed).
-- Cells ("hầm") = rooms: Workspace.__Main.__World.Room_<n> (Model).
local DG_PLACE_ID = 128336380114944
local IN_DG = game.PlaceId == DG_PLACE_ID or ReplicatedStorage:GetAttribute("Dungeon") == true
local DG = { enabled = false, since = nil, idx = 0, cells = {}, scanAt = 0, oldRange = nil, leave = false, leaveAt = 0 }

-- LEAVE: 1) clicks a game GUI button whose name/text says "leave" (the topbar "Leave the Dungeon" icon), 2) sends DungeonAction Leave
local function leaveDungeon()
    local pg = LP:FindFirstChild("PlayerGui")
    if pg and getconnections then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiButton") and d.Visible then
                local hit = d.Name:lower():find("leave", 1, true)
                if not hit then
                    local t = d:FindFirstChildWhichIsA("TextLabel", true)
                    hit = t and t.Text:lower():find("leave the dungeon", 1, true)
                end
                if hit then
                    for _, sig in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down" }) do
                        pcall(function() for _, c in ipairs(getconnections(d[sig])) do c:Fire() end end)
                    end
                end
            end
        end
    end
    general({Event = "DungeonAction", Action = "Leave"})
end

local function scanCells()
    DG.scanAt = tick()
    local main = Workspace:FindFirstChild("__Main")
    local w = main and main:FindFirstChild("__World")
    local list = {}
    if w then
        for _, c in ipairs(w:GetChildren()) do
            local n = c.Name:match("^Room_(%d+)$")
            if n and c:IsA("Model") then
                local ok, pv = pcall(function() return c:GetPivot().Position end)
                if ok then table.insert(list, { num = tonumber(n), name = c.Name, pos = pv }) end
            end
        end
    end
    table.sort(list, function(a, b) return a.num > b.num end) -- newest room first
    DG.cells = list
end

local function dgSet(v)
    if v == DG.enabled then return end
    DG.enabled = v
    if v then
        DG.oldRange = FARM.range
        FARM.range, FARM.all, FARM.enabled = 1e9, true, true
        DG.since = tick()
    else
        FARM.range = DG.oldRange or 1000
        FARM.enabled = false
        farmStatus("OFF")
    end
end

task.spawn(function()
    while alive do
        task.wait(0.5)
        if not DG.enabled then DG.since = nil; continue end
        local root = myRoot()
        if root then
            if #aliveEnemies(root, math.huge) > 0 then
                DG.since = tick()
            else
                DG.since = DG.since or tick()
                local cur, mx = tonumber(ReplicatedStorage:GetAttribute("CurrentRoom")), tonumber(ReplicatedStorage:GetAttribute("MaxDGRoom"))
                if DG.leave and cur and mx and cur >= mx and tick() - DG.since >= 5 then -- last room cleared -> leave
                    if tick() - DG.leaveAt > 10 then
                        DG.leaveAt = tick()
                        farmStatus("Dungeon cleared -> leaving")
                        leaveDungeon()
                    end
                elseif tick() - DG.since >= 5 then -- 5s without any mob -> next room
                    scanCells()
                    if #DG.cells > 0 then
                        DG.idx = DG.idx % #DG.cells + 1
                        local c = DG.cells[DG.idx]
                        root.CFrame = CFrame.new(c.pos + Vector3.new(0, 5, 0))
                        root.AssemblyLinearVelocity = Vector3.zero
                        farmStatus(string.format("No mob for 5s -> %s (%d/%d)", c.name, DG.idx, #DG.cells))
                    else
                        farmStatus("No mob and no Room_N found")
                    end
                    DG.since = tick()
                end
            end
        end
    end
end)

-- AUTO RANK UP (outside the dungeon only): sends the rank test enter (DungeonAction TestEnter) every 15s
-- until the game teleports us into Dark Dungeon; Auto Dungeon takes over there.
local RANK = { on = false, interval = 15, last = 0, dg = false }
task.spawn(function()
    while alive do
        task.wait(1)
        if not RANK.on then continue end
        if not IN_DG and myRoot() and tick() - RANK.last >= RANK.interval then
            RANK.last = tick()
            general({Event = "DungeonAction", Action = "TestEnter"}) -- the server checks your rank requirements
        end
    end
end)

-- =================== UI ===================
local tabMain    = Window:CreateTab("Main", true, false)
local tabOther   = (not IN_DG) and Window:CreateTab("Other", false, false) or nil
local tabSetting = Window:CreateTab("Setting", false, false)
local tabCfg     = Window:CreateTab("Config", false, false)
local pgFarm, pgDungeon, dgToggle

if not IN_DG then
    local page = tabMain:CreatePage("Farm")
    pgFarm = page
    local s1 = page:CreateSection("🌾 Auto Farm", "Left")
    local s2 = page:CreateSection("📊 Status", "Right")
    local para = s2:Paragraph({Title = "Farm", Content = "OFF"})
    FARM.status = function(m) pcall(function() para:SetContent(m) end) end

    s1:Toggle({Title = "Auto Farm", Desc = "Teleports to the nearest enemy and punches it (shadows follow and attack too)", Id = "ARISE_FARM", Value = false, Callback = function(v)
        FARM.enabled = v
        if not v then farmStatus("OFF") end
    end})
    -- Auto Arise and Auto Destroy are mutually exclusive: turning one on switches the other off
    local ariseT, destroyT, syncing
    local function setToggle(t, v)
        -- MarvenRiz Toggle api: t.Set(value) (plain function, no self) -> moves the switch and fires its Callback
        if type(t) == "table" and type(t.Set) == "function" then pcall(t.Set, v) end
    end

    -- the game has its own auto-arise setting; if it is on, the game arises the corpse before we can destroy it.
    -- Rows are discovered from ClientData.Settings (names containing "auto" + "arise"/"destroy"), guessed if unreadable.
    local function gameRows(word, fallback)
        local rows = {}
        local okm, cd = pcall(function() return require(ReplicatedStorage.SharedModules.ClientData) end)
        local ok, t = false, nil
        if okm and cd then ok, t = pcall(cd.Get, "Settings") end
        if ok and type(t) == "table" then
            for k in pairs(t) do
                local kl = type(k) == "string" and k:lower()
                if kl and kl:find("auto", 1, true) and kl:find(word, 1, true) then table.insert(rows, k) end
            end
        end
        if #rows == 0 then rows = { fallback } end
        return rows, okm and cd or nil
    end
    local function setGame(row, v) general({Event = "SettingsSet", Row = row, Value = v}) end
    local savedArise = {}
    local function applyDestroyMode(on)
        local arise, cd = gameRows("arise", "AutoArise")
        local destroy = gameRows("destroy", "AutoDestroy")
        if on then
            for _, r in ipairs(arise) do
                local okg, cur = false, nil
                if cd then okg, cur = pcall(cd.Get, "Settings", r) end
                savedArise[r] = okg and cur or false
                setGame(r, false)
                task.wait(0.3)
            end
            for _, r in ipairs(destroy) do setGame(r, true); task.wait(0.3) end
        else
            for _, r in ipairs(destroy) do setGame(r, false); task.wait(0.3) end
            for r, was in pairs(savedArise) do if was == true then setGame(r, true); task.wait(0.3) end end
            savedArise = {}
        end
    end

    ariseT = s1:Toggle({Title = "Auto Arise", Desc = "Extracts shadows from dead enemies (3 tries each). Turns Auto Destroy off", Id = "ARISE_ARISE", Value = false, Callback = function(v)
        FARM.arise = v
        if v and FARM.destroy and not syncing then
            FARM.destroy = false
            syncing = true; setToggle(destroyT, false); syncing = false
        end
    end})
    destroyT = s1:Toggle({Title = "Auto Destroy", Desc = "Destroys dead enemies instead of extracting them. Turns Auto Arise off", Id = "ARISE_DESTROY", Value = false, Callback = function(v)
        local was = FARM.destroy
        FARM.destroy = v
        if v ~= was then task.spawn(applyDestroyMode, v) end -- the library also calls Callback once on creation
        if v and FARM.arise and not syncing then
            FARM.arise = false
            syncing = true; setToggle(ariseT, false); syncing = false
        end
    end})

end

-- everything else is always on: shadows attack + teleport with you, real punch, hit all nearby, game AutoAttack setting
task.delay(2, function()
    if alive then general({Event = "SettingsSet", Row = "AutoAttack", Value = true}) end
end)

if not IN_DG then
    local page = tabMain:CreatePage("Rank")
    local s1 = page:CreateSection("🏆 Rank", "Left")
    s1:Toggle({Title = "Auto Rank Up", Desc = "Repeatedly sends the rank test enter until the game teleports you into Dark Dungeon", Id = "ARISE_RANKUP", Value = false, Callback = function(v)
        RANK.on = v
        RANK.last = 0
    end})
end

if IN_DG then
    local page = tabMain:CreatePage("Dungeon")
    local s1 = page:CreateSection("🏰 Auto Dungeon", "Left")
    local s2 = page:CreateSection("📊 Status", "Right")
    local para = s2:Paragraph({Title = "Farm", Content = "OFF"})
    FARM.status = function(m) pcall(function() para:SetContent(m) end) end
    s1:Toggle({Title = "Auto Dungeon", Desc = "Attacks every existing mob; moves to the next room after 5s without mobs", Id = "ARISE_DUNGEON", Value = false, Callback = function(v)
        if v and not IN_DG then return end
        dgSet(v)
    end})
    s1:Toggle({Title = "Auto Leave Dungeon", Desc = "Leaves the dungeon after the last room is cleared (no mobs for 5s)", Id = "ARISE_DGLEAVE", Value = false, Callback = function(v)
        DG.leave = v
    end})
end

if not IN_DG then
    local page = tabOther:CreatePage("Rewards")
    local s1 = page:CreateSection("🎁 Auto Claim", "Left")
    local s2 = page:CreateSection("🧭 Actions", "Right")
    local para = s2:Paragraph({Title = "Rewards", Content = "Nothing enabled"})
    RW.status = function(m) pcall(function() para:SetContent(m) end) end

    for _, f in ipairs(REWARDS) do
        s1:Toggle({Title = f.title, Desc = f.desc, Id = "ARISE_RW_" .. f.id, Value = false, Callback = function(v) RW.on[f.id] = v end})
    end
    s1:Slider({Title = "Claim interval (seconds)", Min = 5, Max = 300, Value = 30, Callback = function(v) RW.interval = v end})

    s2:Button({Title = "Redeem all codes", Callback = function()
        general({Event = "UseCode", All = true})
        rwStatus("Sent: UseCode All")
    end})
    for i = 1, 3 do
        s2:Button({Title = "Teleport World " .. i, Callback = function()
            general({Event = "WorldTeleport", World = "World" .. i})
            rwStatus("Sent: WorldTeleport World" .. i .. " (the server needs the rank for it)")
        end})
    end
    s2:Button({Title = "AFK teleport", Callback = function() general({Event = "AfkTeleport"}) end})
    s2:Button({Title = "Guild hall teleport", Callback = function() general({Event = "GuildHallTeleport"}) end})
    s2:Button({Title = "Unequip all shadows", Callback = function()
        fireBridge("PET_EVENT", {Event = "UnequipAll"})
        rwStatus("Sent: UnequipAll")
    end})
end

if not IN_DG then
    -- islands from Workspace.__Extra.__Spawns + Indexer.MapInfo; Dropdown (with search box) + Teleport button
    local found = {}
    for _ = 1, 20 do -- the spawns may not be loaded yet right after joining
        found = scanIslands()
        if next(found) then break end
        task.wait(0.5)
    end
    local list = {}
    for d, part in pairs(found) do
        table.insert(list, { name = ESP.islandNames[d] or d.Name, raw = d.Name, world = ESP.islandWorld[d], order = ESP.islandOrder[d] or 99, part = part })
    end
    table.sort(list, function(a, b)
        local wa, wb = a.world or 9, b.world or 9
        if wa ~= wb then return wa < wb end
        if a.order ~= b.order then return a.order < b.order end
        return a.name < b.name
    end)
    local labels, byLabel = {}, {}
    for _, it in ipairs(list) do
        local label = string.format("[%s] %s", it.world and ("W" .. it.world) or "Event", it.name)
        if byLabel[label] then label = label .. " (" .. it.raw .. ")" end
        byLabel[label] = it
        table.insert(labels, label)
    end

    local page = tabOther:CreatePage("Islands")
    local s1 = page:CreateSection("🏝 Island Teleport", "Left")
    local s2 = page:CreateSection("👁 ESP", "Right")
    local chosen = labels[1]
    s1:Dropdown({Title = "Island", Options = labels, Multi = false, Value = labels[1], Callback = function(v) chosen = v end})
    s1:Button({Title = "Teleport to island", Callback = function()
        local it, root = byLabel[chosen], myRoot()
        if not (it and root and it.part.Parent) then return end
        root.CFrame = CFrame.new(it.part.Position + Vector3.new(0, 6, 0)) -- the island spawn point, slightly above ground
        root.AssemblyLinearVelocity = Vector3.zero
    end})
    s2:Toggle({Title = "Island ESP", Desc = "Labels every island (spawn point) with its name and distance", Id = "ARISE_ESP_ISLAND", Value = false, Callback = function(v)
        ESP.island = v
        if v then ESP.islandAt = 0 end
    end})
end

do
    local page = tabSetting:CreatePage("Performance")
    local s1 = page:CreateSection("⚡ VFX / Lag", "Left")
    local s2 = page:CreateSection("👁 ESP", "Right")

    s1:Toggle({Title = "Disable VFX", Desc = "Deletes particles/beams/trails/fire/smoke/highlights, removes post effects (bloom, blur...), low graphics", Id = "ARISE_DISABLEVFX", Value = false, Callback = function(v)
        VFX.destroy = v
        applyVFX(v)
        applyPost(v)
        applyLow(v)
    end})
    s1:Toggle({Title = "Remove accessories & clothes", Desc = "Deletes Accessory/Shirt/Pants/ShirtGraphic on every character (yours, players, enemies)", Id = "ARISE_NOACC", Value = false, Callback = function(v)
        applyAcc(v)
    end})
    s1:Toggle({Title = "Extreme cleanup", Desc = "Also deletes lights, decals, textures, surface appearances (map gets flat; rejoin to restore)", Id = "ARISE_EXTREME", Value = false, Callback = function(v)
        applyExtreme(v)
    end})

    s2:Toggle({Title = "Mob ESP", Desc = "Alive enemies: HP + distance (nearest 40)", Id = "ARISE_ESP_MOB", Value = false, Callback = function(v) ESP.mob = v end})
    s2:Toggle({Title = "Mob hitbox", Desc = "Draws an outline box around each ESP mob (needs Mob ESP on)", Id = "ARISE_ESP_BOX", Value = false, Callback = function(v) ESP.box = v end})
    s2:Toggle({Title = "Player ESP", Desc = "Other players: name, HP, distance", Id = "ARISE_ESP_PLAYER", Value = false, Callback = function(v) ESP.player = v end})
    s2:Slider({Title = "ESP Range (mob / player)", Min = 100, Max = 10000, Value = 2000, Callback = function(v) ESP.range = v end})
end

-- =================== CONFIG ===================
local MySaveManager = Library.SaveManager
if MySaveManager then
    pcall(function()
        MySaveManager:SetFolder("MarvenRiz_AriseCrossover")
        MySaveManager:BuildConfigTab(tabCfg)
    end)
end

-- =================== UNLOAD ===================
local function unload()
    if not alive then return end
    alive = false
    FARM.enabled = false
    FARM.arise = false
    FARM.destroy = false
    DG.enabled, RANK.on = false, false
    VFX.enabled, VFX.acc, VFX.extreme = false, false, false
    refreshStrip()
    ESP.mob, ESP.island, ESP.player = false, false, false
    espClear()
    if ESP.gui then pcall(function() ESP.gui:Destroy() end) end
    for b in pairs(petHook.hooked) do pcall(function() b.Fire = nil end) end
    applyPost(false)
    pcall(function() RunService:UnbindFromRenderStep("MR_PetTp") end)
    applyLow(false)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    local sg = Window.MainFrame and Window.MainFrame:FindFirstAncestorOfClass("ScreenGui")
    if sg then pcall(function() sg:Destroy() end) end
end
do
    local sg = Window.MainFrame and Window.MainFrame:FindFirstAncestorOfClass("ScreenGui")
    if sg then table.insert(conns, sg.Destroying:Connect(unload)) end
end
