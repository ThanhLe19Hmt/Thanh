local Players, ReplicatedStorage, HttpService, RunService, VirtualUser, GuiService, VirtualInputManager, LocalPlayer, FormatNumber, SafeRequire, Npc_Quest, Itemdrops, ModulesFolder, UseItems, CraftingTable, Quest_Module, AccessoryModule, PointItemM, PointItemMoon, Economy, Action, TypeTool, RandomChestValue, Quest_List, WeaponAll, MonsterDrop, ItemDrop, ItemToMob, ItemAll, X2List, Poitem, PoiteMoon, SellItems, Bosses, LastCraft, CraftDelay, LastInventory, MethodFarm, SpawnList, GetQuest_Level, GetQuestFrame, GetInventory, GetItemAmount, Teleport, MySaveManager, MOON_PLACE_ID, IS_MOON_MAP, IS_SEA2_MAP, IS_RAID_TOP_MAP, Window, LP, notify, BUFF_LIST, hpPercent, BuildRaidTOPPage
do
_G.SH_Config = _G.SH_Config or {
    PriorityMobs    = {"Bacon Thief"},
    TargetCount     = 1,
    MinMobCount     = 1,
    ScanLimit       = 100,
    JoinWaitTime    = 8,
    MaxAttempts     = 50,
    AutoMode        = false,
    CheckInterval   = 3,
    EmptyChecks     = 3,
    NotifyEnabled   = true,
}
_G.SH_Runtime = _G.SH_Runtime or {
    Running      = false,
    AutoRunning  = false,
    Attempted    = {},
    BestJob      = nil,
    BestCount    = 0,
    AttemptCount = 0,
    EmptyCount   = 0,
}
do
    local saved = (getgenv and getgenv().SH_SAVED_STATE) or _G.SH_SAVED_STATE
    if saved and type(saved) == "string" and saved ~= "" then
        local ok, data = pcall(function()
            return game:GetService("HttpService"):JSONDecode(saved)
        end)
        if ok and data then
            if data.BestJob and data.BestJob ~= "" then
                _G.SH_Runtime.BestJob = data.BestJob
            end
            if data.BestCount then _G.SH_Runtime.BestCount = data.BestCount end
            if data.AttemptCount then _G.SH_Runtime.AttemptCount = data.AttemptCount end
            if data.Attempted then
                for _, id in ipairs(data.Attempted) do
                    if type(id) == "string" then
                        _G.SH_Runtime.Attempted[id] = true
                    end
                end
            end
            if _G.SH_Config.AutoMode == true then
            end
        end
        if getgenv then getgenv().SH_SAVED_STATE = nil end
        _G.SH_SAVED_STATE = nil
    end
end
_G.SH_RecentlyDead = _G.SH_RecentlyDead or {}
_G.SH_AUTOLOAD_URL = _G.SH_AUTOLOAD_URL or "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/Script/MAINMENUBLACKHOLE.lua"
local SH_Teleport = game:GetService("TeleportService")
local SH_Http     = game:GetService("HttpService")
local SH_Players  = game:GetService("Players")
local SH_PlaceId  = game.PlaceId
local SH_JobId    = game.JobId
local function SH_Notify(title, desc, dur)
    if not _G.SH_Config.NotifyEnabled then return end
    pcall(function()
        if _G.SeaNotify then _G.SeaNotify(title, desc, dur)
        else  end
    end)
end
local function SH_HttpGet(url)
    local ok, res = pcall(function() return game:HttpGet(url, true) end)
    return ok and res or nil
end
function _G.SH_CountMobs(mobList)
    mobList = mobList or _G.SH_Config.PriorityMobs
    local folder = workspace:FindFirstChild("Mob") or workspace:FindFirstChild("Mobs")
    if not folder then return 0, {} end
    local count, found = 0, {}
    for _, v in ipairs(folder:GetChildren()) do
        if v:IsA("Model") then
            local hum = v:FindFirstChild("Humanoid")
            local hrp = v:FindFirstChild("HumanoidRootPart")
            local alive = false
            if hum and hrp and hrp.Parent then
                local hp = hum.Health or 0
                local maxHp = hum.MaxHealth or 1
                local deadState = hum:GetState() == Enum.HumanoidStateType.Dead
                if hp > 0 and not deadState and maxHp > 0 then
                    alive = true
                end
            end
            if alive then
                for _, name in ipairs(mobList) do
                    if v.Name == name then
                        count = count + 1
                        found[name] = (found[name] or 0) + 1
                        break
                    end
                end
            end
        end
    end
    return count, found
end
function _G.SH_TrackDeadMobs(mobList)
    mobList = mobList or _G.SH_Config.PriorityMobs
    local folder = workspace:FindFirstChild("Mob") or workspace:FindFirstChild("Mobs")
    if not folder then return end
    for _, v in ipairs(folder:GetChildren()) do
        if v:IsA("Model") then
            for _, name in ipairs(mobList) do
                if v.Name == name then
                    local hum = v:FindFirstChild("Humanoid")
                    local dead = not hum or hum.Health <= 0
                        or hum:GetState() == Enum.HumanoidStateType.Dead
                    if dead and not _G.SH_RecentlyDead[v] then
                        _G.SH_RecentlyDead[v] = tick()
                    end
                    break
                end
            end
        end
    end
    for mob, _ in pairs(_G.SH_RecentlyDead) do
        if not mob.Parent then _G.SH_RecentlyDead[mob] = nil end
    end
end
local function SH_GetServers()
    local cursor, all = "", {}
    while #all < _G.SH_Config.ScanLimit do
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&cursor=%s",
            SH_PlaceId, cursor or ""
        )
        local body = SH_HttpGet(url)
        if not body then break end
        local ok, data = pcall(function() return SH_Http:JSONDecode(body) end)
        if not ok or not data or not data.data then break end
        for _, s in ipairs(data.data) do
            if s.playing and s.maxPlayers and s.playing < s.maxPlayers
                and s.id ~= SH_JobId then
                table.insert(all, s)
            end
        end
        cursor = data.nextPageCursor
        if not cursor or cursor == "" then break end
    end
    return all
end
local function SH_QueueRejoin()
    if _G.SH_Config.AutoMode ~= true then
        return false
    end
    local url = _G.SH_AUTOLOAD_URL
    if not url or url == "" then
        warn("[SH] ⚠️ _G.SH_AUTOLOAD_URL rỗng — script sẽ KHÔNG tự chạy lại sau teleport")
        return false
    end
    local R = _G.SH_Runtime
    local saveData = {
        Attempted    = {},
        BestJob      = R.BestJob or "",
        BestCount    = R.BestCount or 0,
        AttemptCount = R.AttemptCount or 0,
    }
    local ids = {}
    for id, _ in pairs(R.Attempted or {}) do
        if type(id) == "string" then table.insert(ids, id) end
    end
    saveData.Attempted = ids
    local okEnc, json = pcall(function() return SH_Http:JSONEncode(saveData) end)
    if not okEnc then json = "{}" end
    local safeJson = json:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "")
    local safeUrl = url:gsub("\\", "\\\\"):gsub('"', '\\"')
    local payload = string.format([[
task.wait(2)
if getgenv and getgenv().SH_MANUAL_STOP == true then return end
pcall(function()
    if getgenv then getgenv().SH_SAVED_STATE = "%s" end
    _G.SH_SAVED_STATE = "%s"
end)
pcall(function()
    local src = game:HttpGet("%s")
    if src then loadstring(src)() end
end)
]], safeJson, safeJson, safeUrl)
    local ok = pcall(function()
        if queue_on_teleport then queue_on_teleport(payload)
        elseif syn and syn.queue_on_teleport then syn.queue_on_teleport(payload)
        elseif fluxus and fluxus.queue_on_teleport then fluxus.queue_on_teleport(payload)
        end
    end)
    return ok
end
local function SH_PickNextServer(state)
    local servers = SH_GetServers()
    if #servers == 0 then return nil end
    local candidates = {}
    for _, s in ipairs(servers) do
        if not state.Attempted[s.id] then
            table.insert(candidates, s)
        end
    end
    if #candidates == 0 then
        state.Attempted = {}
        for _, s in ipairs(servers) do table.insert(candidates, s) end
    end
    table.sort(candidates, function(a, b)
        local pa = a.playing or 0
        local pb = b.playing or 0
        if pa >= 3 and pb < 3 then return true end
        if pb >= 3 and pa < 3 then return false end
        return pa > pb
    end)
    local pick = candidates[1]
    return pick
end
function _G.SH_HopOnce()
    if _G.SH_Runtime.Running then
        SH_Notify("⚠️ Đang chạy", "Đang hop rồi", 2)
        return
    end
    if getgenv and getgenv().SH_MANUAL_STOP == true
        and _G.SH_Config.AutoMode ~= true then
        return
    end
    _G.SH_RecentlyDead = {}
    _G.SH_Runtime.Running = true
    task.spawn(function()
        local R = _G.SH_Runtime
        local C = _G.SH_Config
        local mobListStr = table.concat(C.PriorityMobs, ", ")
        SH_Notify("🎯 Đang tìm", mobListStr, 3)
        SH_Notify("🔎 Đang đếm mob", "Chờ " .. C.JoinWaitTime .. "s...", 2)
        task.wait(C.JoinWaitTime)
        local count, found = _G.SH_CountMobs()
        local list = {}
        for n, c in pairs(found) do table.insert(list, n .. " x" .. c) end
        if count > R.BestCount then
            R.BestCount = count
            R.BestJob = SH_JobId
            SH_Notify("🏆 Kỷ lục mới", string.format("%d mob — %s",
                count, table.concat(list, ", ")), 3)
        end
        if count >= C.TargetCount then
            SH_Notify("✅ Đã đủ mob", string.format("%d/%d — giữ server",
                count, C.TargetCount), 5)
            R.Running = false
            return
        end
        if R.AttemptCount >= C.MaxAttempts then
            if R.BestJob and R.BestJob ~= SH_JobId and R.BestCount > count then
                SH_Notify("↩️ Về server tốt nhất",
                    string.format("Kỷ lục %d mob", R.BestCount), 4)
                SH_QueueRejoin()
                task.wait(1)
                pcall(function()
                    SH_Teleport:TeleportToPlaceInstance(SH_PlaceId, R.BestJob, SH_Players.LocalPlayer)
                end)
            else
                SH_Notify("⏹️ Hết lượt", "Không tìm server tốt hơn", 4)
            end
            R.Running = false
            return
        end
        if SH_JobId and SH_JobId ~= "" then
            R.Attempted[SH_JobId] = true
        end
        local nextSrv = SH_PickNextServer(R)
        if not nextSrv then
            SH_Notify("❌ Không có server", "List rỗng", 3)
            R.Running = false
            return
        end
        R.Attempted[nextSrv.id] = true
        R.AttemptCount = R.AttemptCount + 1
        SH_Notify(
            string.format("🌀 Join server #%d", R.AttemptCount),
            string.format("Players: %d/%d | Tìm: %s | Kỷ lục: %d",
                nextSrv.playing, nextSrv.maxPlayers, mobListStr, R.BestCount),
            3
        )
        SH_QueueRejoin()
        task.wait(1)
        pcall(function()
            SH_Teleport:TeleportToPlaceInstance(SH_PlaceId, nextSrv.id, SH_Players.LocalPlayer)
        end)
        R.Running = false
    end)
end
function _G.SH_StartAuto()
    if _G.SH_Runtime.AutoRunning then return end
    if getgenv then getgenv().SH_MANUAL_STOP = false end
    _G.SH_MANUAL_STOP = false
    _G.SH_Config.AutoMode = true
    _G.SH_Runtime.AutoRunning = true
    _G.SH_Runtime.EmptyCount = 0
    SH_Notify("🤖 Auto Join BẬT", "Theo dõi mob mỗi " .. _G.SH_Config.CheckInterval .. "s", 3)
    task.spawn(function()
        while _G.SH_Runtime.AutoRunning do
            task.wait(_G.SH_Config.CheckInterval)
            if not _G.SH_Runtime.AutoRunning then break end
            if _G.SH_Runtime.Running then
                _G.SH_Runtime.EmptyCount = 0
            else
                _G.SH_TrackDeadMobs()
                local count = select(1, _G.SH_CountMobs())
                local mobStr = table.concat(_G.SH_Config.PriorityMobs, ", ")
                if count > 0 then
                    if _G.SH_Runtime.EmptyCount > 0 then
                    end
                    _G.SH_Runtime.EmptyCount = 0
                else
                    _G.SH_Runtime.EmptyCount = (_G.SH_Runtime.EmptyCount or 0) + 1
                    if _G.SH_Runtime.EmptyCount >= _G.SH_Config.EmptyChecks then
                        SH_Notify("🚨 " .. mobStr .. " đã hết",
                            "Chuyển server khác...", 4)
                        _G.SH_Runtime.EmptyCount = 0
                        _G.SH_HopOnce()
                        task.wait(20)
                    end
                end
            end
        end
    end)
end
function _G.SH_StopAuto()
    _G.SH_Runtime.AutoRunning = false
    _G.SH_Runtime.EmptyCount = 0
    _G.SH_Config.AutoMode = false
    if getgenv then getgenv().SH_MANUAL_STOP = true end
    _G.SH_MANUAL_STOP = true
    pcall(function()
        if queue_on_teleport then queue_on_teleport("") end
    end)
    SH_Notify("⏹️ Auto Join TẮT", "Đã dừng + hủy queue", 2)
end
function _G.SH_ResetRuntime()
    _G.SH_Runtime.Attempted = {}
    _G.SH_Runtime.BestJob = nil
    _G.SH_Runtime.BestCount = 0
    _G.SH_Runtime.AttemptCount = 0
    _G.SH_Runtime.EmptyCount = 0
    _G.SH_RecentlyDead = {}
    if getgenv then getgenv().SH_SAVED_STATE = nil end
    _G.SH_SAVED_STATE = nil
    SH_Notify("🔄 Reset", "Đã xóa lịch sử + tracking", 2)
end
task.spawn(function()
    task.wait(8)
    pcall(function() _G.SH_TrackDeadMobs() end)
    if _G.SH_Config.AutoMode == true and not _G.SH_Runtime.AutoRunning then
        _G.SH_StartAuto()
    else
    end
end)
task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if _G.SH_Runtime.AutoRunning then
                _G.SH_TrackDeadMobs()
            end
        end)
    end
end)
Players = game:GetService("Players")
ReplicatedStorage = game:GetService("ReplicatedStorage")
HttpService = game:GetService("HttpService")
RunService = game:GetService("RunService")
VirtualUser = game:GetService("VirtualUser")
GuiService = game:GetService("GuiService")
VirtualInputManager = game:GetService("VirtualInputManager")
LocalPlayer = Players.LocalPlayer
function FormatNumber(n)
    n = tonumber(n) or 0
    if n < 0 then return tostring(n) end
    if n < 1000 then return tostring(math.floor(n)) end
    if n < 1000000 then
        local k = math.floor(n / 100) / 10
        if k == math.floor(k) then return tostring(math.floor(k)) .. "K" end
        return string.format("%.1fK", k)
    end
    if n < 1000000000 then
        local m = math.floor(n / 100000) / 10
        if m == math.floor(m) then return tostring(math.floor(m)) .. "M" end
        return string.format("%.1fM", m)
    end
    local b = math.floor(n / 100000000) / 10
    if b == math.floor(b) then return tostring(math.floor(b)) .. "B" end
    return string.format("%.1fB", b)
end
local function SafeWait(parent, name, timeout)
    local ok, result = pcall(function() return parent:WaitForChild(name, timeout or 3) end)
    if ok and result then return result end
    return parent:FindFirstChild(name)
end
function SafeRequire(module)
    if not module then return nil end
    local ok, result = pcall(function() return require(module) end)
    if ok and result then return result end
    return nil
end
Npc_Quest = SafeWait(workspace, "NpcQuest", 3)
Itemdrops = SafeWait(workspace, "Itemdrops", 3)
ModulesFolder = SafeWait(ReplicatedStorage, "Modules", 3)
UseItems = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("UseItems"))
CraftingTable = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("CraftingTable"))
Quest_Module = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("QuestModule"))
end
do
local ItemList = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("Itemlist"))
local SpawnBossList = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("SpawnBossList"))
local Blacklist = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("BlacklistItemTrade"))
AccessoryModule = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("AccessoryModule"))
PointItemM = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("GaranteeRandomItem"))
PointItemMoon = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("GaranteeEventMoon"))
Economy = SafeRequire(ModulesFolder and ModulesFolder:FindFirstChild("Economy"))
Action = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Action")
local missingModules = {}
for name, mod in pairs({
    UseItems = UseItems,
    CraftingTable = CraftingTable,
    Quest_Module = Quest_Module,
    ItemList = ItemList,
    SpawnBossList = SpawnBossList,
    Blacklist = Blacklist,
    AccessoryModule = AccessoryModule,
    PointItemM = PointItemM,
    PointItemMoon = PointItemMoon,
    Economy = Economy
}) do
    if not mod then table.insert(missingModules, name) end
end
if #missingModules > 0 then
    warn("[Sea 1] ⚠️ Missing modules: " .. table.concat(missingModules, ", "))
end
TypeTool = {"Melee", "Sword", "Special", "DevilFruit"}
RandomChestValue = {"x5", "x10", "x15"}
Quest_List, WeaponAll, MonsterDrop = {}, {}, {}
ItemDrop, ItemToMob, ItemAll = {}, {}, {}
X2List, Poitem, PoiteMoon, SellItems, Bosses = {}, {}, {}, {}, {}
local CachedInventory = {}
LastCraft, CraftDelay, LastInventory = 0, 1, 0
local NotifyCraft = false
MethodFarm = CFrame.new(0, 5, 0) * CFrame.Angles(math.rad(-90), 0, 0)
SpawnList = {
    ["Thief"] = "Bacon Thief",
    ["Piccolo"] = "Piccolo",
    ["Duck"] = "Duck Monster",
    ["Devil Boat"] = "Devil Boat",
    ["Kraken"] = "Kraken"
}
_G.SmoothUpperBelow = true
_G.AutoCombat = false
_G.CanAutoSkill = false
_G.MainWeapon = "Melee"
_G.Select_EquipWeapon = {}
_G.Select_Method = "Upper"
_G.Distance_Farm = 5
_G.AutoSkillZ, _G.AutoSkillX = false, false
_G.AutoSkillC, _G.AutoSkillV = false, false
_G.AutoSkillF, _G.Auto_Haki = false, false
_G.Auto_Equip_Accessory = false
_G.Auto_Rebirth = false
_G.Select_Potion = ""
_G.PotionAmount = 1
_G.Auto_Use_Potion = false
_G.Auto_Farm_Level = false
_G.Select_Material = {}
_G.Auto_Farm_Material = false
_G.Select_Boss = nil
_G.Auto_FarmBoss = false
_G.Auto_FarmBoss_Automatically = false
_G.Auto_BaconThief = false
_G.Auto_Piccolo = false
_G.Auto_Duck = false
_G.Auto_DevilBoat = false
_G.Auto_DuckAutomatically = false
_G.Select_Item = nil
_G.Auto_CraftWeapon = false
_G.Auto_Farm_Set = false
_G.Auto_Raid = false
_G.Dungeon_UseValue = 1
_G.HealthPercent = 30
_G.Auto_Dungeon = false
_G.AutoMelee, _G.AutoDefense = false, false
_G.AutoSword, _G.AutoPower = false, false
_G.Select_Random = "x5"
_G.Auto_RandomChest = false
_G.Select_Random_Moon = "x5"
_G.Auto_RandomChest_Moon = false
_G.Select_Guarantee = nil
_G.Auto_Guarantee = false
_G.Select_Guarantee_Moon = nil
_G.Auto_Guarantee_Moon = false
_G.RaidBossOffsetY = 55
_G.RaidBallOffsetY = 25
_G.UseThanosF = true
_G.DragonAimHeight = 25
_G.LavaAimHeight = 25
_G.BaconBossHeight = 55
_G.DungeonHeight = 25
_G.VFXDisabled = false
_G.RaidAutoAttack = false
_G.RaidAutoSkill = false
_G.Auto_Kraken = false
_G.TimeMysteryAmount = 1
_G.AutoBossAll = false
_G.LAVA_UNDER_LAVA_Y = -100
_G.LAVA_AIM_HEIGHT = 25
_G.LAVA_SURFACE_DELAY = 1.5
if PointItemM then
    for Item, Price in pairs(PointItemM) do
        table.insert(Poitem, {Name = Item, Price = Price})
    end
    table.sort(Poitem, function(a, b) return a.Price < b.Price end)
    for i, Data in ipairs(Poitem) do
        Poitem[i] = Data.Name .. " / " .. Data.Price .. " Point"
    end
end
if PointItemMoon then
    for Item, Price in pairs(PointItemMoon) do
        table.insert(PoiteMoon, {Name = Item, Price = Price})
    end
    table.sort(PoiteMoon, function(a, b) return a.Price < b.Price end)
    for i, Data in ipairs(PoiteMoon) do
        PoiteMoon[i] = Data.Name .. " / " .. Data.Price .. " Point"
    end
end
if Quest_Module and Npc_Quest then
    pcall(function()
        table.sort(Quest_Module, function(a, b) return a.Level < b.Level end)
        for i, data in ipairs(Quest_Module) do
            local NPC = Npc_Quest:WaitForChild("NPC_Quest" .. i, 2)
            if NPC then
                Quest_List[i] = {Level = data.Level, Monster = NPC:GetAttribute("Name"), Quest = NPC}
            end
        end
    end)
end
if UseItems then
    for Weapon in pairs(UseItems) do table.insert(WeaponAll, Weapon) end
    table.sort(WeaponAll)
end
if Blacklist then
    for ItemName in pairs(Blacklist) do
        if ItemName:find("X2") then table.insert(X2List, ItemName) end
    end
end
if Itemdrops then
    pcall(function()
        for _, Mob in ipairs(Itemdrops:GetChildren()) do
            local ScrollingFrame = Mob:FindFirstChild("ScrollingFrame", true)
            if ScrollingFrame then
                MonsterDrop[Mob.Name] = {}
                for _, v in ipairs(ScrollingFrame:GetDescendants()) do
                    if v:IsA("TextLabel") and v.Text and v.Text ~= "" then
                        if not v.Text:find("%%") then
                            MonsterDrop[Mob.Name][v.Text] = true
                            ItemDrop[v.Text] = ItemDrop[v.Text] or {}
                            table.insert(ItemDrop[v.Text], Mob.Name)
                            ItemToMob[v.Text] = Mob.Name
                        end
                    end
                end
            end
        end
    end)
end
if ItemList then
    for ItemName in pairs(ItemToMob) do
        local Data = ItemList[ItemName]
        if not (Data and Data.Type == "Accessory") then table.insert(ItemAll, ItemName) end
    end
    table.sort(ItemAll)
end
if SpawnBossList then
    for BossName in pairs(SpawnBossList) do table.insert(Bosses, BossName) end
    table.sort(Bosses)
end
if #Bosses == 0 then Bosses = {"Bacon Thief", "Piccolo", "Duck Monster", "Devil Boat"} end
if #WeaponAll == 0 then WeaponAll = {"Melee", "Sword", "Special", "DevilFruit"} end
function GetQuest_Level(My_level)
    local Quest
    for _, v in ipairs(Quest_List) do
        if My_level >= v.Level then Quest = v else break end
    end
    return Quest
end
function GetQuestFrame()
    return LocalPlayer.PlayerGui.HUD.Main.Frame_Quest
end
function GetInventory()
    if tick() - LastInventory < 0.2 then return CachedInventory end
    LastInventory = tick()
    local Success, Inv = pcall(function()
        return HttpService:JSONDecode(LocalPlayer:GetAttribute("Inventory") or "{}")
    end)
    CachedInventory = Success and Inv or {}
    return CachedInventory
end
function GetItemAmount(ItemName)
    local Inv = GetInventory()
    return (Inv[ItemName] and Inv[ItemName].amount) or 0
end
function Teleport(Pos)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = Pos
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end
local Library = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/MarvenRizLib.lua"
))()
MySaveManager = Library.SaveManager
MOON_PLACE_ID = 82878101790702
local SEA2_PLACE_ID = 132854526011923
local RAID_TOP_PLACE_ID = 78848478384148
IS_MOON_MAP = (game.PlaceId == MOON_PLACE_ID)
IS_SEA2_MAP = (game.PlaceId == SEA2_PLACE_ID)
IS_RAID_TOP_MAP = (game.PlaceId == RAID_TOP_PLACE_ID)
Window = Library:CreateWindow({
    Title = "MarvenRiz Hub",
    Subtitle = "Map : Rock Fruit",
    Size = UDim2.fromOffset(500, 370),
    AccentColor = Color3.fromRGB(50, 150, 255),
    SideBarWidth = 120,
    Logo = "rbxassetid://87526284179554",
    LogoSize = 32,
    SphereText = false,
    SphereImage = "rbxassetid://87526284179554",
    SphereIconSize = 38,
    Map = "RockFruit"
})
function _G.SeaNotify(title, desc, duration)
    pcall(function()
        if Library and Library.Notify then
            Library:Notify({Title = title or "", Description = desc or "", Duration = duration or 4})
        end
    end)
end
if IS_MOON_MAP then
    -- ===== Anti AFK (Moon map): avoids the 20-minute idle kick =====
    do
        local function antiAfkPulse()
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new(0, 0))
            end)
        end
        pcall(function() LocalPlayer.Idled:Connect(antiAfkPulse) end)
        -- fallback: some executors do not fire Idled reliably, so pulse every 60s as well
        task.spawn(function()
            while task.wait(60) do antiAfkPulse() end
        end)
    end
    _G.MoonRunning = false
    _G.MoonHitPosition = "Upper"
    _G.MoonHitDistance = 12
    local MoonLastRunning = false
    local MoonCurrentTarget = nil
    local MoonAtCave = false
    local MoonLastEquip = 0
    local CAVE_POS = Vector3.new(-195, 14, 412)
    local function IsMoonRunning() return _G.MoonRunning == true end
    local function SetMoonRunning(v) _G.MoonRunning = v and true or false end
    local function AsString(v)
        if type(v) == "string" then return v end
        if type(v) == "table" then
            for _, item in pairs(v) do
                if type(item) == "string" then return item end
            end
        end
        return nil
    end
    local function AsStringList(v)
        local list = {}
        if type(v) == "string" then
            table.insert(list, v)
        elseif type(v) == "table" then
            for _, item in pairs(v) do
                if type(item) == "string" then table.insert(list, item) end
            end
        end
        return list
    end
    local function GetMobFolder()
        return workspace:FindFirstChild("Mob") or workspace:FindFirstChild("Mobs")
    end
    local function IsMobValid(mob)
        if not mob or not mob.Parent then return false end
        if not mob:IsA("Model") then return false end
        local hum = mob:FindFirstChild("Humanoid")
        local hrp = mob:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then return false end
        if hum.Health <= 0 or hum.MaxHealth <= 0 then return false end
        return true
    end
    local MOB_SPEED_THRESHOLD = 30
    local MOB_PRIORITY_NAMES = {
        ["Sonic"] = true, ["Sonic.exe"] = true, ["Flash"] = true, ["Sanic"] = true,
        ["Bacon Car"] = true, ["BaconCar"] = true, ["bacon car"] = true, ["baconcar"] = true,
        ["Bacon Motorcycle"] = true, ["BaconMotorcycle"] = true,
        ["bacon motorcycle"] = true, ["baconmotorcycle"] = true,
        ["Bacon Bicycle"] = true, ["BaconBicycle"] = true,
        ["bacon bicycle"] = true, ["baconbicycle"] = true,
    }
    local function IsPriorityMob(mob)
        if not mob then return false end
        if MOB_PRIORITY_NAMES[mob.Name] then return true end
        local hum = mob:FindFirstChild("Humanoid")
        if hum and hum.WalkSpeed >= MOB_SPEED_THRESHOLD then return true end
        return false
    end
    local function GetMoonTarget()
        local char = LocalPlayer.Character
        local myHrp = char and char:FindFirstChild("HumanoidRootPart")
        if not myHrp then return nil end
        local mobFolder = GetMobFolder()
        if not mobFolder then return nil end
        if MoonCurrentTarget and MoonCurrentTarget.Parent then
            local h = MoonCurrentTarget:FindFirstChild("Humanoid")
            if h and h.Health > 0 and h.MaxHealth > 0 then
                if IsPriorityMob(MoonCurrentTarget) then
                    return MoonCurrentTarget, "🔥 PRIORITY"
                end
            else
                MoonCurrentTarget = nil
            end
        end
        local priorityTarget = nil
        local priorityDist = math.huge
        local normalTarget = nil
        local normalDist = math.huge
        for _, mob in ipairs(mobFolder:GetChildren()) do
            if IsMobValid(mob) then
                local d = (myHrp.Position - mob.HumanoidRootPart.Position).Magnitude
                if IsPriorityMob(mob) then
                    if d < priorityDist then priorityDist = d priorityTarget = mob end
                else
                    if d < normalDist then normalDist = d normalTarget = mob end
                end
            end
        end
        if priorityTarget then
            if MoonCurrentTarget and MoonCurrentTarget ~= priorityTarget then
                local h = MoonCurrentTarget:FindFirstChild("Humanoid")
                if h and h.Health > 0 and not IsPriorityMob(MoonCurrentTarget) then end
            end
            return priorityTarget, "🔥 PRIORITY"
        end
        if MoonCurrentTarget and MoonCurrentTarget.Parent then
            local h = MoonCurrentTarget:FindFirstChild("Humanoid")
            if h and h.Health > 0 and h.MaxHealth > 0 then
                return MoonCurrentTarget, "🎯 ATTACKING"
            end
        end
        return normalTarget, normalTarget and "🎯 ATTACKING" or nil
    end
    local function Moon_GetMethodFarm(height)
        height = height or (_G.MoonHitDistance or 12)
        local mode = _G.MoonHitPosition or "Upper"
        if mode == "Below" then
            return CFrame.new(0, -height, 0) * CFrame.Angles(math.rad(90), 0, 0)
        elseif mode == "Behind" then
            return CFrame.new(0, 0, height)
        elseif mode == "Front" then
            return CFrame.new(0, 0, -height) * CFrame.Angles(0, math.rad(180), 0)
        else
            return CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-90), 0, 0)
        end
    end
    local function Moon_TeleportToMob(hrp, tHrp)
        if not hrp or not hrp.Parent or not tHrp or not tHrp.Parent then return end
        hrp.CFrame = tHrp.CFrame * Moon_GetMethodFarm()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    local function MoonEquipWeapon()
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local mainWeapon = AsString(_G.MainWeapon) or "Melee"
            local supportWeapons = AsStringList(_G.Select_EquipWeapon)
            local wantedTypes = {}
            wantedTypes[mainWeapon] = true
            for _, w in ipairs(supportWeapons) do
                if type(w) == "string" then wantedTypes[w] = true end
            end
            for _, v in ipairs(char:GetChildren()) do
                if v:IsA("Tool") then
                    local toolType = v:GetAttribute("Type")
                    if not wantedTypes[toolType] then v.Parent = LocalPlayer.Backpack end
                end
            end
            local bp = LocalPlayer:FindFirstChild("Backpack")
            if bp then
                for _, v in ipairs(bp:GetChildren()) do
                    if v:IsA("Tool") then
                        local toolType = v:GetAttribute("Type")
                        if wantedTypes[toolType] then v.Parent = char end
                    end
                end
            end
        end)
    end
    local function Moon_GetAction()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("Action")
    end
    local function IsSkillOnCooldown(toolName, skillKey)
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        local main = hud and hud:FindFirstChild("Main")
        if not main then return false end
        local skillList = main:FindFirstChild("Frame_SkillList_" .. toolName)
        if not skillList then return false end
        local border = skillList:FindFirstChild("Border")
        local mainFrame = border and border:FindFirstChild("Main")
        if not mainFrame then return false end
        local keyFrame = mainFrame:FindFirstChild(skillKey:upper())
        if not keyFrame then return false end
        local readyLabel = keyFrame:FindFirstChild("Ready")
        local cooldownFrame = keyFrame:FindFirstChild("CooldownFrame")
        local isUnready = readyLabel and readyLabel.Text == "UnReady"
        local isCooldownShow = cooldownFrame and cooldownFrame.Visible
        return isUnready or isCooldownShow
    end
    local function GetReadySkills(toolName)
        local ready = {}
        if _G.AutoSkillZ and not IsSkillOnCooldown(toolName, "z") then table.insert(ready, "z") end
        if _G.AutoSkillX and not IsSkillOnCooldown(toolName, "x") then table.insert(ready, "x") end
        if _G.AutoSkillC and not IsSkillOnCooldown(toolName, "c") then table.insert(ready, "c") end
        if _G.AutoSkillV and not IsSkillOnCooldown(toolName, "v") then table.insert(ready, "v") end
        if _G.AutoSkillF and not IsSkillOnCooldown(toolName, "f") then table.insert(ready, "f") end
        return ready
    end
    local function Moon_AutoSkill()
        local char = LocalPlayer.Character
        if not char then return false end
        local action = Moon_GetAction()
        if not action then return false end
        local tools = {}
        for _, Tool in ipairs(char:GetChildren()) do
            if Tool:IsA("Tool") then table.insert(tools, Tool) end
        end
        if #tools == 0 then return false end
        local fired = false
        for _, Tool in ipairs(tools) do
            local readySkills = GetReadySkills(Tool.Name)
            if #readySkills > 0 then
                local skill = readySkills[math.random(#readySkills)]
                pcall(function() action:FireServer(Tool.Name, skill) end)
                fired = true
                break
            end
        end
        return fired
    end
    local function Moon_Attack()
        local char = LocalPlayer.Character
        if not char then return end
        local action = Moon_GetAction()
        if not action then return end
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Tool") then
                pcall(function() action:FireServer(v.Name, "hit") end)
            end
        end
    end
	local BUFF_LIST = {"Kaioken", "SSJ", "SSJ2", "SSJ3", "SSJG", "SSJB"}
    local function FindBuffTool()
        local char = LocalPlayer.Character
        if not char then return nil, nil, nil end
        for _, buffName in ipairs(BUFF_LIST) do
            for _, tool in ipairs(char:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                    return tool, buffName, "equipped"
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, buffName in ipairs(BUFF_LIST) do
                for _, tool in ipairs(bp:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                        return tool, buffName, "backpack"
                    end
                end
            end
        end
        return nil, nil, nil
    end
    local function EnsureBuffEquipped()
        local char = LocalPlayer.Character
        if not char then return nil, nil end
        local hum = char:FindFirstChild("Humanoid")
        if not hum then return nil, nil end
        local tool, buffName, location = FindBuffTool()
        if not tool then return nil, nil end
        if location == "equipped" then return tool, buffName end
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.3)
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                return t, buffName
            end
        end
        return nil, nil
    end
    local function IsFBuffOnCooldown(buffName)
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        local main = hud and hud:FindFirstChild("Main")
        local skillList = main and main:FindFirstChild("Frame_SkillList_" .. buffName)
        if not skillList then return false end
        local border = skillList:FindFirstChild("Border")
        local mainFrame = border and border:FindFirstChild("Main")
        local fFrame = mainFrame and mainFrame:FindFirstChild("F")
        if not fFrame then return false end
        local readyLabel = fFrame:FindFirstChild("Ready")
        local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
        local isUnready = readyLabel and readyLabel.Text == "UnReady"
        local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
        return isUnready or isCooldownVisible
    end
    local function Moon_AutoBuffOnStart()
        task.spawn(function()
            local action = Moon_GetAction()
            if not action then return end
            local tool, buffName = EnsureBuffEquipped()
            if not tool then
                local char = LocalPlayer.Character
                if char and not char:FindFirstChild("HakiFolder") then
                    pcall(function() action:FireServer("Misc", "buso") end)
                end
                return
            end
            local startTime = tick()
            local fireCount = 0
            while tick() - startTime < 20 do
                local char = LocalPlayer.Character
                if not char then break end
                local stillEquipped = false
                for _, t in ipairs(char:GetChildren()) do
                    if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                        tool = t
                        stillEquipped = true
                        break
                    end
                end
                if not stillEquipped then
                    local t2, b2 = EnsureBuffEquipped()
                    if t2 then tool, buffName = t2, b2 else break end
                end
                if IsFBuffOnCooldown(buffName) and fireCount > 0 then break end
                pcall(function() action:FireServer(tool.Name, "f") end)
                fireCount = fireCount + 1
                task.wait(0.35)
            end
            task.wait(0.3)
            local char = LocalPlayer.Character
            if char and not char:FindFirstChild("HakiFolder") then
                pcall(function() action:FireServer("Misc", "buso") end)
            end
        end)
    end
    local VFX_CONNECTIONS = {}
    local VFX_KILL_CLASSES = {
        ["ParticleEmitter"] = true, ["Beam"] = true, ["Trail"] = true,
        ["Sparkles"] = true, ["Fire"] = true, ["Smoke"] = true,
        ["Highlight"] = true, ["PointLight"] = true,
        ["SpotLight"] = true, ["SurfaceLight"] = true,
    }
    local function TryKillVFX(obj)
        if not obj or not obj.Parent then return end
        local cls = obj.ClassName
        if not VFX_KILL_CLASSES[cls] then return end
        pcall(function()
            if cls == "ParticleEmitter" or cls == "Beam" or cls == "Trail"
                or cls == "Sparkles" or cls == "Fire" or cls == "Smoke"
                or cls == "Highlight" or cls == "PointLight"
                or cls == "SpotLight" or cls == "SurfaceLight" then
                if obj.Enabled then obj.Enabled = false end
            end
        end)
    end
    local function KillVFXIn(container)
        if not container then return end
        pcall(function()
            for _, v in ipairs(container:GetDescendants()) do TryKillVFX(v) end
        end)
    end
    local function HookContainer(container)
        if not container then return end
        local conn = container.DescendantAdded:Connect(function(obj)
            if _G.VFXDisabled then TryKillVFX(obj) end
        end)
        table.insert(VFX_CONNECTIONS, conn)
    end
    function Moon_NoVFX(state)
        _G.VFXDisabled = state
        for _, conn in ipairs(VFX_CONNECTIONS) do
            pcall(function() conn:Disconnect() end)
        end
        VFX_CONNECTIONS = {}
        if not state then return end
        KillVFXIn(workspace)
        local cam = workspace.CurrentCamera
        if cam then KillVFXIn(cam) end
        local char = LocalPlayer.Character
        if char then KillVFXIn(char) end
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then KillVFXIn(pg) end
        if char then
            local hum = char:FindFirstChild("Humanoid")
            if hum then
                if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
                if hum.JumpPower < 50 then hum.JumpPower = 50 end
            end
            for _, folderName in ipairs({"Stun", "StunS"}) do
                local folder = char:FindFirstChild(folderName)
                if folder and #folder:GetChildren() > 0 then
                    pcall(function() folder:ClearAllChildren() end)
                end
            end
        end
        HookContainer(workspace)
        if cam then HookContainer(cam) end
        if char then HookContainer(char) end
        if pg then HookContainer(pg) end
        local respawnConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
            if not _G.VFXDisabled then return end
            task.wait(0.5)
            KillVFXIn(newChar)
            HookContainer(newChar)
        end)
        table.insert(VFX_CONNECTIONS, respawnConn)
    end
    local MoonTab = Window:CreateTab("Auto Raid Moon", true, false)
    local MoonPage = MoonTab:CreatePage("Moon Raid")
    local MoonFarm = MoonPage:CreateSection("🌙 Auto Farm Moon", "Left")
    local MoonSkills = MoonPage:CreateSection("⚔️ Attack / Skill", "Right")
    local MoonWeapon = MoonPage:CreateSection("🗡️ Weapons", "Left")
    local MoonInfo = MoonPage:CreateSection("📊 Status", "Right")
    local MoonTravel = MoonPage:CreateSection("🌍 Travel", "Left")
    local MoonFX = MoonPage:CreateSection("✨ VFX", "Right")
    local MoonStatusPara = MoonInfo:Paragraph({ Title = "Status: Waiting", Content = "Enable left toggle to farm Moon" })
    MoonFarm:Toggle({
        Title = "🌙 Auto Farm Moon Mob",
        Id = "MOON_AUTO_FARM",
        Value = false,
        Callback = function(v)
            SetMoonRunning(v)
            MoonStatusPara:SetTitle(v and "Status: FARMING" or "Status: Disabled")
            MoonStatusPara:SetContent(v and "Searching mob..." or "Re-enable to continue")
        end
    })
    MoonFarm:Dropdown({
        Title = "🎯 Hit Position",
        Options = {"Upper", "Below", "Behind", "Front"},
        Multi = false,
        Value = "Upper",
        Callback = function(v)
            local val = AsString(v)
            if val then _G.MoonHitPosition = val end
        end
    })
    MoonFarm:Slider({
        Title = "📏 Hit Distance",
        Min = 5, Max = 40, Value = 12,
        Callback = function(v)
            if type(v) == "number" then _G.MoonHitDistance = v end
        end
    })
    MoonWeapon:Dropdown({
        Title = "🗡️ Main Weapon",
        Options = {"Melee", "Sword", "Special", "DevilFruit"},
        Multi = false,
        Value = "Melee",
        Callback = function(v)
            local val = AsString(v)
            if val then _G.MainWeapon = val end
        end
    })
    MoonWeapon:Dropdown({
        Title = "🗡️ Support Weapons",
        Options = {"Melee", "Sword", "Special", "DevilFruit"},
        Multi = true,
        Callback = function(v) _G.Select_EquipWeapon = AsStringList(v) end
    })
    MoonSkills:Toggle({Title = "Auto Skill Z", Id = "MOON_SKILL_Z", Value = false, Callback = function(v) _G.AutoSkillZ = v end})
    MoonSkills:Toggle({Title = "Auto Skill X", Id = "MOON_SKILL_X", Value = false, Callback = function(v) _G.AutoSkillX = v end})
    MoonSkills:Toggle({Title = "Auto Skill C", Id = "MOON_SKILL_C", Value = false, Callback = function(v) _G.AutoSkillC = v end})
    MoonSkills:Toggle({Title = "Auto Skill V", Id = "MOON_SKILL_V", Value = false, Callback = function(v) _G.AutoSkillV = v end})
    MoonSkills:Toggle({Title = "Auto Skill F", Id = "MOON_SKILL_F", Value = false, Callback = function(v) _G.AutoSkillF = v end})
    MoonFX:Toggle({
        Title = "🚫 Disable VFX",
        Id = "MOON_NO_VFX",
        Value = false,
        Callback = function(v)
            if Moon_NoVFX then Moon_NoVFX(v) end
        end
    })
    MoonTravel:Button({
        Title = "🌍 Back To Earth",
        Callback = function()
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then
                _G.SeaNotify("❌ No character", "Character not loaded", 3)
                return
            end
            local npcPrompt = workspace:FindFirstChild("NpcPrompt")
            local backEarth = npcPrompt and npcPrompt:FindFirstChild("BackEarth")
            if not backEarth then
                _G.SeaNotify("❌ NPC not found", "BackEarth doesn't exist", 3)
                return
            end
            local npcHrp = backEarth:FindFirstChild("HumanoidRootPart")
            if not npcHrp then return end
            hrp.CFrame = CFrame.new(npcHrp.Position + Vector3.new(0, 2, 0))
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            task.wait(0.4)
            local prompt = backEarth:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt then
                pcall(function() fireproximityprompt(prompt, prompt.HoldDuration + 0.1) end)
            end
            _G.SeaNotify("✅ Activated", "Waiting for map change...", 5)
        end
    })
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if not IsMoonRunning() then
                    if MoonLastRunning then
                        MoonLastRunning = false
                        MoonCurrentTarget = nil
                        MoonAtCave = false
                        _G.CanAutoSkill = false
                        local char = LocalPlayer.Character
                        local hrp = char and char:FindFirstChild("HumanoidRootPart")
                        if hrp then
                            hrp.Anchored = false
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                        end
                        local hum = char and char:FindFirstChild("Humanoid")
                        if hum then hum.PlatformStand = false end
                    end
                    return
                end
                if not MoonLastRunning then
                    MoonLastRunning = true
                    MoonCurrentTarget = nil
                    MoonAtCave = false
                end
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChild("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hum or not hrp or hum.Health <= 0 then return end
                local target, priorityText = GetMoonTarget()
                if not target then
                    _G.CanAutoSkill = false
                    MoonCurrentTarget = nil
                    if not MoonAtCave then
                        MoonStatusPara:SetTitle("⏳ Waiting for mob...")
                        MoonStatusPara:SetContent("Standing at cave waiting for mob")
                        hrp.CFrame = CFrame.new(CAVE_POS)
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        MoonAtCave = true
                    end
                    return
                end
                _G.CanAutoSkill = true
                MoonAtCave = false
                local shouldSwitch = false
                if target ~= MoonCurrentTarget then
                    local oldDead = true
                    if MoonCurrentTarget and MoonCurrentTarget.Parent then
                        local h = MoonCurrentTarget:FindFirstChild("Humanoid")
                        oldDead = not (h and h.Health > 0 and h.MaxHealth > 0)
                    end
                    if oldDead then
                        shouldSwitch = true
                    elseif priorityText == "🔥 PRIORITY" then
                        shouldSwitch = true
                    end
                end
                if shouldSwitch then MoonCurrentTarget = target end
                MoonStatusPara:SetTitle(priorityText .. ": " .. target.Name)
                local tHrp = target:FindFirstChild("HumanoidRootPart")
                local tHum = target:FindFirstChild("Humanoid")
                if not tHrp or not tHum then return end
                tHum.WalkSpeed = 0
                tHum.JumpPower = 0
                Moon_TeleportToMob(hrp, tHrp)
                local now = tick()
                if now - MoonLastEquip >= 0.5 then
                    MoonLastEquip = now
                    MoonEquipWeapon()
                end
                local hasSkillEnabled = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                local skillFired = false
                if hasSkillEnabled then skillFired = Moon_AutoSkill() end
                if not skillFired then Moon_Attack() end
                MoonStatusPara:SetContent(string.format(
                    "HP: %d / %d | Dist: %d | %s",
                    math.floor(tHum.Health),
                    math.floor(tHum.MaxHealth),
                    math.floor((hrp.Position - tHrp.Position).Magnitude),
                    skillFired and "⚔️ SKILL" or "👊 ATTACK"
                ))
            end)
        end
    end)
    task.spawn(function()
        while task.wait(1) do
            pcall(function()
                if not IsMoonRunning() then return end
                if not _G.CanAutoSkill then return end
                local char = LocalPlayer.Character
                if not char then return end
                if not char:FindFirstChild("HakiFolder") then
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    local action = remotes and remotes:FindFirstChild("Action")
                    if action then action:FireServer("Misc", "buso") end
                end
            end)
        end
    end)
    task.spawn(function()
        task.wait(2)
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            if not char:FindFirstChild("HakiFolder") then
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local action = remotes and remotes:FindFirstChild("Action")
                if action then action:FireServer("Misc", "buso") end
            end
        end)
    end)
    task.spawn(function()
        task.wait(3)
        local waited = 0
        while waited < 10 do
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChild("Humanoid")
            local bp = LocalPlayer:FindFirstChild("Backpack")
            if char and hum and bp and hum.Health > 0 then break end
            task.wait(0.5)
            waited = waited + 0.5
        end
        MoonLastRunning = true
        Moon_AutoBuffOnStart()
    end)
    if MySaveManager then
        pcall(function() MySaveManager:SetFolder("MarvenRiz_Moon") end)
        local okBuild, errBuild = pcall(function()
            local MoonSettingTab = Window:CreateTab("⚙️ Setting", false, false)
            MySaveManager:BuildConfigTab(MoonSettingTab)
        end)
        if not okBuild then
            warn("[Moon] BuildConfigTab failed:", errBuild)
            pcall(function() Window:CreateTab("⚙️ Setting", false, false) end)
        end
        task.spawn(function()
            task.wait(1.5)
            local okLoad, errLoad = pcall(function() return MySaveManager:LoadAutoloadConfig() end)
            if not okLoad then
                warn("[Moon] Autoload error:", errLoad)
                return
            end
            task.wait(0.2)
            if _G.MoonRunning == true then
                _G.MoonRunning = false
                SetMoonRunning(true)
                if MoonStatusPara then
                    MoonStatusPara:SetTitle("Status: FARMING")
                    MoonStatusPara:SetContent("Searching mob...")
                end
            else
            end
        end)
    else
        warn("[Moon] MySaveManager is nil — skip Setting tab")
        pcall(function() Window:CreateTab("⚙️ Setting", false, false) end)
    end
end
end
do
do
Players = game:GetService("Players")
ReplicatedStorage = game:GetService("ReplicatedStorage")
HttpService = game:GetService("HttpService")
RunService = game:GetService("RunService")
LP = Players.LocalPlayer
local SOURCE_PLACE = 119091355492870
local RAID_PLACE   = 78848478384148
local CONFIG = {
    DragonBalls = {
        "Dragon Ball 1", "Dragon Ball 2", "Dragon Ball 3",
        "Dragon Ball 4", "Dragon Ball 5", "Dragon Ball 6",
        "Dragon Ball 7",
    },
    PortalTimeout   = 45,
    AimHeight       = 25,
    SnapDistance    = 20,
    AutoRaid        = false,
    LowHealthPercent = 30,
    EmergencyFlyHeight = 5000,
    SkillInterval = 0.07,
}
local RUNTIME = {
    Running         = false,
    AutoRunning     = false,
    Phase           = "IDLE",
    LastEquip       = 0,
    LastAttack      = 0,
    LastTrack       = 0,
    BossDeadHandled = false,
    CurrentTarget   = nil,
    LookLocked      = false,
    LookSetCount    = 0,
    Align           = nil,
    AlignAttach     = nil,
    Orient          = nil,
    SummonAttempted = false,
    EnteredViaZone  = false,
	LowHealthMode = false,
    EmergencyHold = nil,
    EmergencyPosition = nil,
    LastChickenV = 0,
    LastChickenEquip = 0,
}
_G.MainWeapon = _G.MainWeapon or "Melee"
_G.AutoSkillZ = _G.AutoSkillZ or false
_G.AutoSkillX = _G.AutoSkillX or false
_G.AutoSkillC = _G.AutoSkillC or false
_G.AutoSkillV = _G.AutoSkillV or false
_G.AutoSkillF = _G.AutoSkillF or false
_G.Auto_Haki = _G.Auto_Haki or false
local LOOK_DOWN_CF = CFrame.Angles(math.rad(-90), 0, 0)
local function log(s)  end
function notify(title, desc, dur)
    pcall(function()
        if _G.SeaNotify then _G.SeaNotify(title, desc, dur)
        else log(title .. " — " .. (desc or "")) end
    end)
end
local function setupAlign(hrp)
    if RUNTIME.Align and RUNTIME.Align.Parent then return end
    local hum = hrp.Parent and hrp.Parent:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.AutoRotate = false
        hum.PlatformStand = false
        hum:ChangeState(Enum.HumanoidStateType.Running)
    end
    local attach = Instance.new("Attachment")
    attach.Name = "BossFollowAttach"
    attach.Parent = hrp
    RUNTIME.AlignAttach = attach
    local align = Instance.new("AlignPosition")
    align.Name = "BossFollowAlign"
    align.Attachment0 = attach
    align.Mode = Enum.PositionAlignmentMode.OneAttachment
    align.Position = hrp.Position
    align.Responsiveness = 50
    align.MaxForce = math.huge
    align.ApplyAtCenterOfMass = false
    align.RigidityEnabled = true
    align.Parent = hrp
    RUNTIME.Align = align
    local orient = Instance.new("AlignOrientation")
    orient.Name = "BossFollowOrient"
    orient.Attachment0 = attach
    orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
    orient.Responsiveness = 50
    orient.MaxTorque = math.huge
    orient.ReactionTorqueEnabled = false
    orient.RigidityEnabled = true
    orient.Parent = hrp
    RUNTIME.Orient = orient
end
local function teardownAlign(hrp)
    if RUNTIME.Align then RUNTIME.Align:Destroy(); RUNTIME.Align = nil end
    if RUNTIME.Orient then RUNTIME.Orient:Destroy(); RUNTIME.Orient = nil end
    if RUNTIME.AlignAttach then RUNTIME.AlignAttach:Destroy(); RUNTIME.AlignAttach = nil end
    if hrp then
        local hum = hrp.Parent and hrp.Parent:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
            hum.AutoRotate = true
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end
end
local function stopEmergencyFly()
    if RUNTIME.EmergencyHold then
        RUNTIME.EmergencyHold:Destroy()
        RUNTIME.EmergencyHold = nil
    end
    RUNTIME.EmergencyPosition = nil
    RUNTIME.LowHealthMode = false
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
        hum.AutoRotate = true
        hum:ChangeState(Enum.HumanoidStateType.Running)
    end
    log("✅ HP hồi phục — trở lại chiến đấu")
end
local function isSuperChickenTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    local normalizedName = string.lower((tool.Name or ""):gsub("[%s%p_]+", ""))
    return normalizedName == "superchicken"
end
local function findSuperChicken(char)
    char = char or LP.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if isSuperChickenTool(item) then
                return item, true
            end
        end
    end
    local backpack = LP:FindFirstChildOfClass("Backpack") or LP:FindFirstChild("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if isSuperChickenTool(item) then
                return item, false
            end
        end
    end
    return nil, false
end
local function trySuperChickenV(char)
    char = char or LP.Character
    if not char then return false end
    local chickenTool, equipped = findSuperChicken(char)
    if not chickenTool then return false end
    if not equipped or chickenTool.Parent ~= char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then return false end
        if tick() - RUNTIME.LastChickenEquip < 0.8 then return false end
        RUNTIME.LastChickenEquip = tick()
        local ok, err = pcall(function()
            hum:EquipTool(chickenTool)
        end)
        if not ok then
            log("⚠️ Super Chicken equip thất bại: " .. tostring(err))
        end
        return false
    end
    local playerGui = LP:FindFirstChildOfClass("PlayerGui") or LP:FindFirstChild("PlayerGui")
    local hud = playerGui and playerGui:FindFirstChild("HUD")
    local main = hud and hud:FindFirstChild("Main")
    local skillList = main and main:FindFirstChild("Frame_SkillList_" .. chickenTool.Name)
    local border = skillList and skillList:FindFirstChild("Border")
    local mainFrame = border and border:FindFirstChild("Main")
    local keyFrame = mainFrame and mainFrame:FindFirstChild("V")
    if not keyFrame then return false end
    local readyLabel = keyFrame:FindFirstChild("Ready")
    local cooldownFrame = keyFrame:FindFirstChild("CooldownFrame")
    if not readyLabel or readyLabel.Text == "UnReady" then return false end
    if cooldownFrame and cooldownFrame.Visible then return false end
    if tick() - RUNTIME.LastChickenV < 1.0 then return false end
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local action = remotes and remotes:FindFirstChild("Action")
    if not action then return false end
    local ok, err = pcall(function()
        action:FireServer(chickenTool.Name, "v")
    end)
    if ok then
        RUNTIME.LastChickenV = tick()
        log("🐔 Super Chicken V — đã gửi lệnh khi đang né boss")
        return true
    end
    log("⚠️ Gửi Super Chicken V thất bại: " .. tostring(err))
    return false
end
local function startEmergencyFly(hrp)
    if RUNTIME.LowHealthMode then return end
    RUNTIME.LowHealthMode = true
    teardownAlign(hrp)
    _G.CanAutoSkill = false
    _G.CurrentFarmTarget = nil
    RUNTIME.CurrentTarget = nil
    RUNTIME.LookLocked = false
    local char = LP.Character
    local targetPosition =
        hrp.Position + Vector3.new(0, CONFIG.EmergencyFlyHeight, 0)
    local targetCFrame = CFrame.new(targetPosition) *
        (hrp.CFrame - hrp.CFrame.Position)
    RUNTIME.EmergencyPosition = targetPosition
    if char then
        char:PivotTo(targetCFrame)
    else
        hrp.CFrame = targetCFrame
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local hold = Instance.new("BodyPosition")
    hold.Name = "RaidTOP_EmergencyHold"
    hold.Position = targetPosition
    hold.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    hold.P = 100000
    hold.D = 10000
    hold.Parent = hrp
    RUNTIME.EmergencyHold = hold
    log("🚨 LOW HP — TELEPORT LÊN CAO " ..
        CONFIG.EmergencyFlyHeight .. " STUDS!")
    notify("🚨 HP THẤP!", "Đã dịch chuyển lên vị trí né boss!", 5)
end
function Teleport(pos)
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.CFrame = pos end
end
local function snapToBoss(hrp, bossHrp)
    local targetPos = bossHrp.Position + Vector3.new(0, CONFIG.AimHeight, 0)
    hrp.CFrame = CFrame.new(targetPos) * LOOK_DOWN_CF
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    if RUNTIME.Align then RUNTIME.Align.Position = targetPos end
    log("⚡ SNAP tới boss")
end
local function standOnGround(hrp)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { LP.Character }
    local ray = workspace:Raycast(hrp.Position, Vector3.new(0, -100, 0), rayParams)
    if ray then
        hrp.CFrame = CFrame.new(ray.Position + Vector3.new(0, 3, 0), ray.Position + Vector3.new(0, 3, 0) + hrp.CFrame.LookVector)
    else
        hrp.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 1, 0)) * (hrp.CFrame - hrp.CFrame.Position)
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end
local function checkDragonBalls()
    local invStr = LP:GetAttribute("Inventory")
    if not invStr then return false, "No inventory" end
    local ok, inv = pcall(function() return HttpService:JSONDecode(invStr) end)
    if not ok or not inv then return false, "Decode fail" end
    local missing = {}
    for _, dbName in ipairs(CONFIG.DragonBalls) do
        local data = inv[dbName]
        local have = data and (data.amount or 0) or 0
        if have < 1 then table.insert(missing, dbName) end
    end
    if #missing > 0 then return false, "Thiếu: " .. table.concat(missing, ", ") end
    return true, "Đủ 7 loại"
end
local function findWhis()
    local npcPrompt = workspace:FindFirstChild("NpcPrompt")
    if not npcPrompt then return nil, nil end
    local whisper = npcPrompt:FindFirstChild("Whis")
    if not whisper then return nil, nil end
    local hrp = whisper:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil, nil end
    local prompt = nil
    for _, d in ipairs(hrp:GetChildren()) do
        if d:IsA("ProximityPrompt") then prompt = d; break end
    end
    return hrp, prompt
end
local function findTopZone()
    local zone = workspace:FindFirstChild("TeleportTOPZone")
    if not zone then return nil, nil end
    local hitbox = zone:FindFirstChild("Hitbox")
    local ring = zone:FindFirstChild("Ring")
    return hitbox, ring
end
local function isPortalActive()
    local hitbox = findTopZone()
    if not hitbox then return false end
    return hitbox.Parent and hitbox:IsDescendantOf(workspace)
end
local function getAllBosses()
    local bossFolder = workspace:FindFirstChild("Boss")
    if not bossFolder then return {} end
    local list = {}
    for _, b in ipairs(bossFolder:GetChildren()) do
        if b:IsA("Model") then
            local hum = b:FindFirstChild("Humanoid")
            local hrp = b:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local wave = b:GetAttribute("BW_Wave") or 999
                table.insert(list, {
                    Model = b, Humanoid = hum, Hrp = hrp,
                    Wave = wave, Hp = hum.Health, MaxHp = hum.MaxHealth,
                })
            end
        end
    end
    table.sort(list, function(a, b) return a.Wave < b.Wave end)
    return list
end
local function equipWeapon()
    pcall(function()
        local char = LP.Character
        if not char then return end
        local mainWeapon = _G.MainWeapon or "Melee"
        local bp = LP:FindFirstChild("Backpack")
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Tool") and v:GetAttribute("Type") ~= mainWeapon then
                v.Parent = bp
            end
        end
        if bp then
            for _, v in ipairs(bp:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("Type") == mainWeapon then
                    char.Humanoid:EquipTool(v)
                    break
                end
            end
        end
    end)
end
local function attack()
    pcall(function()
        local char = LP.Character
        if not char then return end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local action = remotes and remotes:FindFirstChild("Action")
        if not action then return end
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Tool") then action:FireServer(v.Name, "hit") end
        end
    end)
end
local function autoSkill()
    pcall(function()
        local char = LP.Character
        if not char then return end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local action = remotes and remotes:FindFirstChild("Action")
        if not action then return end
        local skills = {}
        if _G.AutoSkillZ then table.insert(skills, "z") end
        if _G.AutoSkillX then table.insert(skills, "x") end
        if _G.AutoSkillC then table.insert(skills, "c") end
        if _G.AutoSkillV then table.insert(skills, "v") end
        if _G.AutoSkillF then table.insert(skills, "f") end
        if #skills == 0 then return end
        local skill = skills[math.random(#skills)]
        for _, Tool in ipairs(char:GetChildren()) do
            if Tool:IsA("Tool") then
                action:FireServer(Tool.Name, skill)
            end
        end
    end)
end
BUFF_LIST = {"Kaioken", "SSJ", "SSJ2", "SSJ3", "SSJG", "SSJB"}
local function findBuffTool()
    local char = LP.Character
    if not char then return nil, nil end
    for _, buffName in ipairs(BUFF_LIST) do
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                return tool, buffName
            end
        end
    end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, buffName in ipairs(BUFF_LIST) do
            for _, tool in ipairs(bp:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                    return tool, buffName
                end
            end
        end
    end
    return nil, nil
end
local function isFBuffOnCooldown(buffName)
    local hud = LP.PlayerGui:FindFirstChild("HUD")
    local main = hud and hud:FindFirstChild("Main")
    local skillList = main and main:FindFirstChild("Frame_SkillList_" .. buffName)
    if not skillList then return false end
    local border = skillList:FindFirstChild("Border")
    local mainFrame = border and border:FindFirstChild("Main")
    local fFrame = mainFrame and mainFrame:FindFirstChild("F")
    if not fFrame then return false end
    local readyLabel = fFrame:FindFirstChild("Ready")
    local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
    local isUnready = readyLabel and readyLabel.Text == "UnReady"
    local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
    return isUnready or isCooldownVisible
end
if _G.RaidTOP_AutoNoVFX == nil then _G.RaidTOP_AutoNoVFX = true end
local NOVFX_CONNS = {}
local NOVFX_CLASSES = {
    ["ParticleEmitter"] = true, ["Beam"] = true, ["Trail"] = true,
    ["Sparkles"] = true, ["Fire"] = true, ["Smoke"] = true,
    ["Highlight"] = true, ["PointLight"] = true,
    ["SpotLight"] = true, ["SurfaceLight"] = true,
}
local function novfxKill(obj)
    if not obj or not obj.Parent then return end
    if not NOVFX_CLASSES[obj.ClassName] then return end
    pcall(function()
        if obj.Enabled then obj.Enabled = false end
    end)
end
local function novfxKillIn(container)
    if not container then return end
    pcall(function()
        for _, v in ipairs(container:GetDescendants()) do novfxKill(v) end
    end)
end
local function novfxHook(container)
    if not container then return end
    local conn = container.DescendantAdded:Connect(function(obj)
        if _G.VFXDisabled then novfxKill(obj) end
    end)
    table.insert(NOVFX_CONNS, conn)
end
local function enableNoVFX()
    if _G.RaidTOP_AutoNoVFX == false then return end
    if _G.VFXDisabled then return end
    if type(_G.MarvenNoVFX) == "function" then
        local ok = pcall(_G.MarvenNoVFX, true)
        if ok then
            log("✨ Auto Disable VFX (script gốc)")
            return
        end
    end
    _G.VFXDisabled = true
    for _, conn in ipairs(NOVFX_CONNS) do
        pcall(function() conn:Disconnect() end)
    end
    NOVFX_CONNS = {}
    novfxKillIn(workspace)
    local cam = workspace.CurrentCamera
    if cam then novfxKillIn(cam) end
    local char = LP.Character
    if char then novfxKillIn(char) end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then novfxKillIn(pg) end
    if char then
        local hum = char:FindFirstChild("Humanoid")
        if hum then
            if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
            if hum.JumpPower < 50 then hum.JumpPower = 50 end
        end
        for _, folderName in ipairs({ "Stun", "StunS" }) do
            local folder = char:FindFirstChild(folderName)
            if folder and #folder:GetChildren() > 0 then
                pcall(function() folder:ClearAllChildren() end)
            end
        end
    end
    novfxHook(workspace)
    if cam then novfxHook(cam) end
    if char then novfxHook(char) end
    if pg then novfxHook(pg) end
    local respawnConn = LP.CharacterAdded:Connect(function(newChar)
        if not _G.VFXDisabled then return end
        task.wait(0.5)
        novfxKillIn(newChar)
        novfxHook(newChar)
    end)
    table.insert(NOVFX_CONNS, respawnConn)
    log("✨ Auto Disable VFX")
end
local function autoBuffLoop()
    task.spawn(function()
        local char = LP.Character
        if not char then return end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local action = remotes and remotes:FindFirstChild("Action")
        if not action then return end
        if not char:FindFirstChild("HakiFolder") then
            pcall(function() action:FireServer("Misc", "buso") end)
            log("✅ Đã bật Haki")
        end
        local tool, buffName = findBuffTool()
        if not tool then
            log("⚠️ Không có SSJ tool — chỉ bật Haki")
            enableNoVFX()
            return
        end
        local hum = char:FindFirstChild("Humanoid")
        local isEquipped = false
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                isEquipped = true
                break
            end
        end
        if not isEquipped and hum then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.3)
        end
        local startTime = tick()
        local fireCount = 0
        while tick() - startTime < 20 do
            local c = LP.Character
            if not c then break end
            local currentTool = nil
            for _, t in ipairs(c:GetChildren()) do
                if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                    currentTool = t
                    break
                end
            end
            if not currentTool then break end
            if isFBuffOnCooldown(buffName) and fireCount > 0 then break end
            pcall(function() action:FireServer(currentTool.Name, "f") end)
            fireCount = fireCount + 1
            log("⚡ SSJ F #" .. fireCount .. " — " .. buffName)
            task.wait(0.35)
        end
        task.wait(0.3)
        local c2 = LP.Character
        if c2 and not c2:FindFirstChild("HakiFolder") then
            pcall(function() action:FireServer("Misc", "buso") end)
            log("✅ Đã bật Haki (lần 2)")
        end
        enableNoVFX()
    end)
end
local function enterRaid()
    log("════════ ENTER RAID ════════")
    if game.PlaceId == RAID_PLACE then
        log("✅ Đã ở map raid")
        return true
    end
    if game.PlaceId ~= SOURCE_PLACE then
        log("❌ Không phải map gốc Sea 1")
        return false
    end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local hitbox = findTopZone()
    if hitbox then
        log("🚪 Cổng đã mở — TP vào 1 lần rồi đứng chờ")
        RUNTIME.EnteredViaZone = true
        hrp.CFrame = CFrame.new(hitbox.Position)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        local startWait = tick()
        while tick() - startWait < CONFIG.PortalTimeout do
            task.wait(0.3)
            if game.PlaceId == RAID_PLACE then
                log("✅✅✅ ĐÃ VÀO RAID TỪ CỔNG CÓ SẴN SAU " .. math.floor(tick() - startWait) .. "s")
                notify("✅ Vào raid", "Từ cổng có sẵn", 3)
                return true
            end
            local c = LP.Character
            local h = c and c:FindFirstChild("HumanoidRootPart")
            if h then
                h.AssemblyLinearVelocity = Vector3.zero
                h.AssemblyAngularVelocity = Vector3.zero
            end
        end
        log("⚠️ Cổng có sẵn nhưng chưa vào — thử summon")
    end
    if RUNTIME.SummonAttempted then
        log("⚠️ Đã summon rồi — bỏ qua")
        return false
    end
    local hasBalls, msg = checkDragonBalls()
    if not hasBalls then
        notify("❌ Thiếu Dragon Ball", msg, 5)
        log("❌ " .. msg)
        return false
    end
    log("✅ Đủ 7 Dragon Ball")
    RUNTIME.SummonAttempted = true
    local whisperHrp, prompt = findWhis()
    if not whisperHrp or not prompt then
        notify("❌ Không tìm Whis", "", 4)
        return false
    end
    log("🚀 TP Whis")
    hrp.CFrame = CFrame.new(whisperHrp.Position + Vector3.new(0, 2, 0), whisperHrp.Position)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    task.wait(0.5)
    log("🖱️ Bấm Whis prompt (1 lần duy nhất)")
    pcall(function() fireproximityprompt(prompt, prompt.HoldDuration + 0.1) end)
    task.wait(1.5)
    local portalWait = tick()
    local portalTpDone = false
    while tick() - portalWait < CONFIG.PortalTimeout do
        task.wait(0.3)
        if game.PlaceId == RAID_PLACE then
            log("✅✅✅ ĐÃ VÀO RAID SAU SUMMON")
            notify("✅ Vào raid", "Sau summon", 3)
            return true
        end
        if not portalTpDone then
            local newHitbox = findTopZone()
            if newHitbox then
                log("🚪 Cổng vừa mở — TP vào (1 lần)")
                hrp.CFrame = CFrame.new(newHitbox.Position)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                portalTpDone = true
            end
        else
            local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if h then
                h.AssemblyLinearVelocity = Vector3.zero
                h.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
    notify("⏹️ Timeout", "Không teleport được", 5)
    log("❌ Timeout — vẫn ở map gốc")
    return false
end
local function fightBoss()
    if game.PlaceId ~= RAID_PLACE then return false end
    local bosses = getAllBosses()
    if #bosses == 0 then
        RUNTIME.Phase = "DONE"
        return false
    end
    local boss = bosses[1]
    local char = LP.Character
    local hum = char and char:FindFirstChild("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then
    return false
end
hpPercent = (hum.Health / hum.MaxHealth) * 100
if RUNTIME.LowHealthMode then
    if hpPercent <= 80 then
        trySuperChickenV(char)
        return true
    end
    stopEmergencyFly()
    RUNTIME.CurrentTarget = nil
    RUNTIME.LookLocked = false
    task.wait(0.2)
elseif hpPercent <= CONFIG.LowHealthPercent then
    startEmergencyFly(hrp)
    trySuperChickenV(char)
    return true
end
if not boss.Hrp or not boss.Humanoid then
    return false
end
    boss.Humanoid.WalkSpeed = 0
    boss.Humanoid.JumpPower = 0
    _G.CurrentFarmTarget = nil
    _G.CanAutoSkill = false
    if not RUNTIME.Align or not RUNTIME.Align.Parent then
        setupAlign(hrp)
    end
    local now = tick()
    if RUNTIME.CurrentTarget ~= boss or not RUNTIME.LookLocked then
        RUNTIME.CurrentTarget = boss
        RUNTIME.LookLocked = false
        if RUNTIME.Orient then RUNTIME.Orient.Enabled = false end
        local targetPos = boss.Hrp.Position + Vector3.new(0, CONFIG.AimHeight, 0)
        hrp.CFrame = CFrame.new(targetPos) * LOOK_DOWN_CF
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        if RUNTIME.Align then RUNTIME.Align.Position = targetPos end
        if RUNTIME.Orient then
            RUNTIME.Orient.CFrame = LOOK_DOWN_CF
            RUNTIME.Orient.Enabled = true
        end
        RUNTIME.LookLocked = true
        RUNTIME.LookSetCount = RUNTIME.LookSetCount + 1
        log("👁️ Lock look DOWN lần #" .. RUNTIME.LookSetCount)
    end
    if now - RUNTIME.LastTrack >= 0.03 then
        RUNTIME.LastTrack = now
        local targetPos = boss.Hrp.Position + Vector3.new(0, CONFIG.AimHeight, 0)
        if RUNTIME.Align then RUNTIME.Align.Position = targetPos end
        if (hrp.Position - targetPos).Magnitude > CONFIG.SnapDistance then
            hrp.CFrame = CFrame.new(targetPos) * LOOK_DOWN_CF
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            if RUNTIME.Align then RUNTIME.Align.Position = targetPos end
        end
    end
    if hum.PlatformStand then hum.PlatformStand = false end
    local state = hum:GetState()
    if state ~= Enum.HumanoidStateType.Running
       and state ~= Enum.HumanoidStateType.Freefall then
        hum:ChangeState(Enum.HumanoidStateType.Running)
    end
    if now - RUNTIME.LastEquip >= 0.5 then
        RUNTIME.LastEquip = now
        equipWeapon()
    end
    if now - RUNTIME.LastAttack >= CONFIG.SkillInterval then
        RUNTIME.LastAttack = now
        local hasSkill = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC
            or _G.AutoSkillV or _G.AutoSkillF
        if hasSkill then autoSkill() else attack() end
    end
    return true
end
function _G.RaidTOP_Once()
    if RUNTIME.Running then
        notify("⚠️ Đang chạy", "", 2)
        return
    end
    RUNTIME.Running = true
    RUNTIME.Phase = "ENTERING"
    RUNTIME.BossDeadHandled = false
    RUNTIME.SummonAttempted = false
    RUNTIME.LookLocked = false
    RUNTIME.LookSetCount = 0
    RUNTIME.CurrentTarget = nil
    task.spawn(function()
        local ok = enterRaid()
        if not ok then
            RUNTIME.Running = false
            RUNTIME.Phase = "IDLE"
            return
        end
        RUNTIME.Phase = "IN_RAID"
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            teardownAlign(hrp)
            task.wait(0.5)
            standOnGround(hrp)
            log("🌍 Đã đứng xuống đất trong raid")
        end
        autoBuffLoop()
        log("⏳ Đợi boss spawn đủ...")
        notify("⏳ Đợi boss", "Đang chờ 10 boss spawn", 3)
        local spawnWait = tick()
        local lastBossCount = -1
        while tick() - spawnWait < 60 do
            task.wait(1)
            if game.PlaceId ~= RAID_PLACE then
                log("❌ Đã về map gốc khi đang đợi boss")
                RUNTIME.Running = false
                return
            end
            local bosses = getAllBosses()
            if #bosses ~= lastBossCount then
                lastBossCount = #bosses
                log("📊 Boss đã spawn: " .. #bosses .. "/10")
            end
            if #bosses >= 10 then
                log("✅ Đủ 10 boss — bắt đầu đánh")
                break
            end
        end
        task.wait(2)
        log("⚔️ Bắt đầu đánh boss...")
        local lastBossList = 0
        local lastBossCount = 0
        local noBossTime = 0
        while RUNTIME.Running do
            task.wait(0.1)
            if game.PlaceId ~= RAID_PLACE then
                log("✅ Đã về map gốc — hoàn thành raid")
                notify("🏆 Hoàn thành", "Đã về map gốc", 5)
                RUNTIME.Running = false
                RUNTIME.Phase = "IDLE"
                local c = LP.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                teardownAlign(h)
                return
            end
            local ok2 = fightBoss()
            if not ok2 then
                noBossTime = noBossTime + 0.1
                if noBossTime > 5 and RUNTIME.Phase ~= "DONE" then
                    RUNTIME.Phase = "DONE"
                    log("🏆 Hết boss — chờ game tự về map gốc")
                    notify("🏆 Hết boss", "Đợi game teleport về...", 5)
                end
            else
                noBossTime = 0
            end
            local now = tick()
            if now - lastBossList > 3 then
                lastBossList = now
                local bosses = getAllBosses()
                if #bosses ~= lastBossCount then
                    lastBossCount = #bosses
                    log("📊 Boss còn sống: " .. #bosses)
                end
                for i, b in ipairs(bosses) do
                    log(string.format("   [%d] Wave %d: %s | HP: %d/%d",
                        i, b.Wave, b.Model.Name,
                        math.floor(b.Hp), math.floor(b.MaxHp)))
                end
            end
        end
    end)
end
function _G.RaidTOP_StartAuto()
    if RUNTIME.AutoRunning then return end
    RUNTIME.AutoRunning = true
    CONFIG.AutoRaid = true
    notify("🤖 Auto RAID BẬT", "Lặp lại đến khi hết DB", 3)
    task.spawn(function()
        while RUNTIME.AutoRunning do
            if game.PlaceId == RAID_PLACE then
                if not RUNTIME.Running then _G.RaidTOP_Once() end
                task.wait(5)
            else
                local hasBalls, msg = checkDragonBalls()
                if not hasBalls and not isPortalActive() then
                    notify("⏹️ Hết Dragon Ball", msg, 6)
                    RUNTIME.AutoRunning = false
                    CONFIG.AutoRaid = false
                    break
                end
                if not RUNTIME.Running then _G.RaidTOP_Once() end
                task.wait(5)
            end
        end
    end)
end
function _G.RaidTOP_StopAuto()
    RUNTIME.AutoRunning = false
    CONFIG.AutoRaid = false
    notify("⏹️ Auto TẮT", "", 2)
end
function _G.RaidTOP_Stop()
    RUNTIME.Running = false
    RUNTIME.AutoRunning = false
    CONFIG.AutoRaid = false
    RUNTIME.Phase = "IDLE"
    RUNTIME.SummonAttempted = false
    RUNTIME.LookLocked = false
    _G.CanAutoSkill = false
    _G.CurrentFarmTarget = nil
    if RUNTIME.LowHealthMode then stopEmergencyFly() end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    teardownAlign(hrp)
    notify("⏹️ Dừng", "", 2)
end
RunService.Stepped:Connect(function()
    pcall(function()
        if not RUNTIME.Running then return end
        if game.PlaceId ~= RAID_PLACE then return end
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
        end
    end)
end)
local function applyRaidTOPAimHeight()
    if not RUNTIME.Running or game.PlaceId ~= RAID_PLACE then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local target = RUNTIME.CurrentTarget
    local bossHrp = target and target.Hrp
    if not hrp or not bossHrp or not bossHrp.Parent then return end
    local targetPos = bossHrp.Position + Vector3.new(0, CONFIG.AimHeight, 0)
    if RUNTIME.Align and RUNTIME.Align.Parent then RUNTIME.Align.Position = targetPos end
    hrp.CFrame = CFrame.new(targetPos) * LOOK_DOWN_CF
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end
_G.RaidTOP_SetAimHeight = function(value)
    CONFIG.AimHeight = math.clamp(math.floor((tonumber(value) or 25) + 0.5), 5, 500)
    applyRaidTOPAimHeight()
end
_G.RaidTOP_SetLowHealthPercent = function(value)
    CONFIG.LowHealthPercent = math.clamp(math.floor((tonumber(value) or 30) + 0.5), 5, 95)
end
_G.RaidTOP_CheckDragonBalls = function()
    return checkDragonBalls()
end
_G.RaidTOP_GetStatus = function()
    local bossCount = (game.PlaceId == RAID_PLACE) and #getAllBosses() or 0
    local hasBalls, ballMessage = checkDragonBalls()
    return RUNTIME.Phase, RUNTIME.Running, RUNTIME.AutoRunning, bossCount, hasBalls, ballMessage
end
end
end
do
local function BuildShopTOPSection(Page)
    local LP = game:GetService("Players").LocalPlayer
    local RS = game:GetService("ReplicatedStorage")
    local BUY_KEY = "buy_topshop"
    local BUY_DELAY = 0.5
    local function notify(t, m, d)
        pcall(function()
            if _G.SeaNotify then _G.SeaNotify(t, m, d or 3) end
        end)
    end
    local function norm(s)
        return (tostring(s):lower():gsub("[^%w]", ""))
    end
    local function cleanText(s)
        return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    end
    local ST = {
        Items = {},
        ItemSet = {},
        Extras = {},
        Wanted = {},
        Sig = "",
        LastSec = nil,
        Frame = nil,
        LastDeepScan = 0,
    }
    _G.ShopTopAutoBuy = false
    _G.ShopTopBuyAll = false
    local STCard = Page:CreateSection("🏪 Shop T.O.P (Beerus)", "Left")
    local STInfoCard = Page:CreateSection("📊 Shop T.O.P Info", "Right")
    local STInfoPara = STInfoCard:Paragraph({
        Title = "🏪 Shop T.O.P: ( loading... )",
        Content = "Đang tìm GUI Shop T.O.P..."
    })
    local STItemsPara = STInfoCard:Paragraph({
        Title = "📦 Items: 0",
        Content = "Chưa có dữ liệu"
    })
    local STSelPara = STInfoCard:Paragraph({
        Title = "🎯 Auto Buy: OFF",
        Content = "Chưa chọn item"
    })
    local function isTopShopName(n)
        n = norm(n)
        if n == "" then return false end
        if n:find("raid", 1, true) or n:find("dungeon", 1, true) then return false end
        return n:find("shoptop", 1, true) ~= nil
            or n:find("topshop", 1, true) ~= nil
            or n:find("beerus", 1, true) ~= nil
    end
    local function findShopFrame()
        if ST.Frame and ST.Frame.Parent then return ST.Frame end
        ST.Frame = nil
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not pg then return nil end
        local hud = pg:FindFirstChild("HUD")
        local mainF = hud and hud:FindFirstChild("Main")
        if mainF then
            for _, c in ipairs(mainF:GetChildren()) do
                if c:IsA("GuiObject") and isTopShopName(c.Name) then
                    ST.Frame = c
                    return c
                end
            end
        end
        if os.clock() - ST.LastDeepScan < 5 then return nil end
        ST.LastDeepScan = os.clock()
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiObject") and isTopShopName(d.Name)
                and d:FindFirstChildWhichIsA("ScrollingFrame", true) then
                ST.Frame = d
                return d
            end
        end
        return nil
    end
    local NAME_KEYS = { "Label", "TitleLabel", "ItemName", "NameLabel", "Title" }
    local function isBadName(t)
        if t == "" or t == "Item" or t == "Buy" or t == "Purchase" or t == "Sold Out" then return true end
        if not t:find("%a") then return true end
        if t:match("^[xX]%d+$") then return true end
        return false
    end
    local function pickName(item)
        for _, k in ipairs(NAME_KEYS) do
            local l = item:FindFirstChild(k, true)
            if l and (l:IsA("TextLabel") or l:IsA("TextButton")) then
                local t = cleanText(l.Text)
                if not isBadName(t) then return t end
            end
        end
        for _, d in ipairs(item:GetDescendants()) do
            if d:IsA("TextLabel") then
                local t = cleanText(d.Text)
                if not isBadName(t) and #t <= 40 then return t end
            end
        end
        return nil
    end
    local function itemExtra(item, name)
        local parts = {}
        for _, d in ipairs(item:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                local t = cleanText(d.Text)
                if t ~= "" and t ~= name and t ~= "Item" then
                    parts[#parts + 1] = t
                end
            end
        end
        return table.concat(parts, " | ")
    end
    local function readShop()
        local frame = findShopFrame()
        if not frame then return nil end
        local names, extras, seen = {}, {}, {}
        for _, d in ipairs(frame:GetDescendants()) do
            if d:IsA("ScrollingFrame") then
                for _, item in ipairs(d:GetChildren()) do
                    if item:IsA("GuiObject") then
                        local nm = pickName(item)
                        if nm and not seen[nm] then
                            seen[nm] = true
                            names[#names + 1] = nm
                            extras[nm] = itemExtra(item, nm)
                        end
                    end
                end
            end
        end
        local head, resetText, timeCandidate = {}, nil, nil
        for _, d in ipairs(frame:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:FindFirstAncestorWhichIsA("ScrollingFrame") then
                local t = cleanText(d.Text)
                if t ~= "" then
                    local nn = norm(d.Name)
                    if nn:find("reset", 1, true) or nn:find("restock", 1, true)
                        or nn:find("timer", 1, true) or nn:find("refresh", 1, true) then
                        resetText = resetText or t
                    elseif t:find("%d+:%d+") then
                        timeCandidate = timeCandidate or t
                    end
                    if #head < 6 then head[#head + 1] = t end
                end
            end
        end
        return {
            frame = frame,
            names = names,
            extras = extras,
            head = head,
            resetText = resetText or timeCandidate,
        }
    end
    local function parseSeconds(t)
        if not t then return nil end
        local h, m, s = t:match("(%d+):(%d+):(%d+)")
        if h then return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s) end
        m, s = t:match("(%d+):(%d+)")
        if m then return tonumber(m) * 60 + tonumber(s) end
        local total, found = 0, false
        for num, unit in t:gmatch("(%d+)%s*([hmsHMS])") do
            found = true
            num = tonumber(num)
            unit = unit:lower()
            if unit == "h" then total = total + num * 3600
            elseif unit == "m" then total = total + num * 60
            else total = total + num end
        end
        if found then return total end
        return nil
    end
    local function getNetEvent()
        local m = RS:FindFirstChild("Modules")
        local nf = m and m:FindFirstChild("NetworkFramework")
        return nf and nf:FindFirstChild("NetworkEvent")
    end
    local function buyItem(item)
        local ev = getNetEvent()
        if not ev then return false end
        local key = (_G.ShopTopBuyKey and tostring(_G.ShopTopBuyKey) ~= "") and tostring(_G.ShopTopBuyKey) or BUY_KEY
        ev:FireServer("fire", nil, key, item)
        return true
    end
    local function effectiveList()
        local out = {}
        for _, n in ipairs(ST.Items) do
            if _G.ShopTopBuyAll or ST.Wanted[n] then out[#out + 1] = n end
        end
        return out
    end
    local lastSelText = ""
    local function refreshSelInfo()
        local list = effectiveList()
        local title = _G.ShopTopAutoBuy and "🎯 Auto Buy: ON" or "🎯 Auto Buy: OFF"
        local body
        if _G.ShopTopBuyAll then
            body = "Mua TẤT CẢ (" .. #ST.Items .. " item)"
        elseif #list == 0 then
            body = "Chưa chọn item nào (hoặc item đã chọn không còn trong shop)"
        else
            body = "Mua: " .. table.concat(list, ", ")
        end
        local key = title .. "\1" .. body
        if key == lastSelText then return end
        lastSelText = key
        STSelPara:SetTitle(title)
        STSelPara:SetContent(body)
    end
    local STDropdown = nil
    local refreshing = false
    local function onSelect(v)
        if refreshing then return end
        local sel = {}
        if type(v) == "table" then
            for k, val in pairs(v) do
                if type(val) == "string" then
                    sel[val] = true
                elseif val == true and type(k) == "string" then
                    sel[k] = true
                end
            end
        elseif type(v) == "string" and v ~= "" then
            sel[v] = true
        end
        ST.Wanted = sel
        refreshSelInfo()
    end
    local function makeDropdown(items)
        STDropdown = STCard:Dropdown({
            Title = "Select Items to Auto Buy",
            Options = items,
            Multi = true,
            Callback = onSelect,
        })
    end
    local function updateDropdown(items)
        if not STDropdown then
            makeDropdown(items)
            return
        end
        refreshing = true
        local updated = false
        for _, m in ipairs({ "UpdateOptions", "Refresh", "SetOptions", "SetValues", "Set" }) do
            local okIdx, fn = pcall(function() return STDropdown[m] end)
            if okIdx and type(fn) == "function" then
                local ok = pcall(fn, STDropdown, items)
                if ok then updated = true break end
            end
        end
        if not updated then
            pcall(function() STDropdown:Destroy() end)
            STDropdown = nil
            makeDropdown(items)
        end
        task.delay(0.6, function() refreshing = false end)
    end
    makeDropdown({ "(Đang tải danh sách Shop T.O.P...)" })
    STCard:Toggle({
        Title = "Auto Buy (selected items)",
        Value = false,
        Callback = function(Value)
            if Value and not _G.ShopTopBuyAll and next(ST.Wanted) == nil then
                notify("❌ No item selected", "Chọn item hoặc bật 'Buy ALL' trước!", 3)
                _G.ShopTopAutoBuy = false
                return
            end
            _G.ShopTopAutoBuy = Value
            notify(Value and "▶️ Enable Auto Buy T.O.P" or "⏹️ Disable Auto Buy T.O.P", "Shop T.O.P", 3)
            refreshSelInfo()
        end
    })
    STCard:Toggle({
        Title = "Buy ALL items in shop",
        Value = false,
        Callback = function(Value)
            _G.ShopTopBuyAll = Value
            refreshSelInfo()
        end
    })
    local lastItemsText, lastHeadTitle, lastHeadBody = "", "", ""
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                local data = readShop()
                if not data then
                    local t = "🏪 Shop T.O.P: chưa thấy GUI"
                    local b = "Hãy mở Shop T.O.P (Beerus) 1 lần để script đọc danh sách."
                    if t ~= lastHeadTitle or b ~= lastHeadBody then
                        lastHeadTitle, lastHeadBody = t, b
                        STInfoPara:SetTitle(t)
                        STInfoPara:SetContent(b)
                    end
                    refreshSelInfo()
                    return
                end
                local t = "🏪 " .. (data.resetText or "Shop T.O.P")
                local b = (#data.head > 0) and table.concat(data.head, "\n") or "(không có text)"
                if t ~= lastHeadTitle or b ~= lastHeadBody then
                    lastHeadTitle, lastHeadBody = t, b
                    STInfoPara:SetTitle(t)
                    STInfoPara:SetContent(b)
                end
                local names = data.names
                if #names == 0 then
                    local msg = "Đã thấy GUI: " .. data.frame:GetFullName()
                        .. "\nnhưng chưa đọc được item (có thể shop đang làm mới)."
                    if msg ~= lastItemsText then
                        lastItemsText = msg
                        STItemsPara:SetTitle("📦 Items: 0")
                        STItemsPara:SetContent(msg)
                    end
                    refreshSelInfo()
                    return
                end
                table.sort(names)
                local sig = table.concat(names, "\1")
                local sec = parseSeconds(data.resetText)
                local restocked = false
                if sec and ST.LastSec and sec > ST.LastSec + 2 then restocked = true end
                ST.LastSec = sec
                if sig ~= ST.Sig then
                    local oldSet = ST.ItemSet
                    local firstLoad = (ST.Sig == "")
                    local newAppeared = false
                    for _, n in ipairs(names) do
                        if not oldSet[n] then newAppeared = true break end
                    end
                    ST.Sig = sig
                    ST.Items = names
                    ST.ItemSet = {}
                    for _, n in ipairs(names) do ST.ItemSet[n] = true end
                    ST.Extras = data.extras
                    updateDropdown(names)
                    if firstLoad then
                        notify("🏪 Shop T.O.P", "Đã tải " .. #names .. " item", 3)
                    elseif newAppeared or restocked then
                        notify("🔄 Beerus đã Restock", "Danh sách mới: " .. #names .. " item", 4)
                    end
                end
                local lines = {}
                for i, n in ipairs(ST.Items) do
                    if i > 20 then lines[#lines + 1] = "..." break end
                    local ex = ST.Extras[n]
                    lines[#lines + 1] = "• " .. n .. ((ex and ex ~= "") and ("  —  " .. ex) or "")
                end
                local itemsText = table.concat(lines, "\n")
                if itemsText ~= lastItemsText then
                    lastItemsText = itemsText
                    STItemsPara:SetTitle("📦 Items: " .. #ST.Items)
                    STItemsPara:SetContent(itemsText)
                end
                refreshSelInfo()
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.2) do
            if _G.ShopTopAutoBuy then
                pcall(function()
                    for _, it in ipairs(effectiveList()) do
                        if not _G.ShopTopAutoBuy then break end
                        buyItem(it)
                        task.wait(BUY_DELAY)
                    end
                end)
            end
        end
    end)
end
function BuildRaidTOPPage(MainTab, withShop)
    local RaidTOPPage = MainTab:CreatePage(withShop and "Raid & Shop T.O.P" or "Raid T.O.P")
    local RaidTOPCard = RaidTOPPage:CreateSection("🐉 Raid T.O.P", "Left")
    local RaidTOPSettings = RaidTOPPage:CreateSection("⚙️ Raid Settings", "Right")
    local RaidTOPStatus = RaidTOPPage:CreateSection("📊 Status", "Right")
    RaidTOPCard:Toggle({
        Title = "🤖 Auto Raid T.O.P",
        Id = "RAIDTOP_AUTO",
        Value = false,
        Callback = function(v)
            if v then
                _G.RaidTOP_StartAuto()
            else
                _G.RaidTOP_StopAuto()
            end
        end
    })
    RaidTOPSettings:Toggle({
        Title = "✨ Auto Disable VFX (sau Haki + SSJ)",
        Id = "RAIDTOP_AUTO_NOVFX",
        Value = true,
        Callback = function(v) _G.RaidTOP_AutoNoVFX = v end
    })
    RaidTOPSettings:Slider({
        Title = "Emergency HP Threshold (%)",
        Min = 5, Max = 95, Value = 30,
        Callback = function(v) _G.RaidTOP_SetLowHealthPercent(v) end
    })
    RaidTOPSettings:Slider({
        Title = "Boss Follow Height (studs)",
        Min = 5, Max = 500, Value = 25,
        Callback = function(v) _G.RaidTOP_SetAimHeight(v) end
    })
    local RaidTOPStatusPara = RaidTOPStatus:Paragraph({
        Title = "Status: IDLE",
        Content = "Raid T.O.P ready. Dragon Ball information is shown here."
    })
    task.spawn(function()
        while task.wait(1) do
            pcall(function()
                local phase, running, autoRunning, bossCount, hasBalls, ballMessage = _G.RaidTOP_GetStatus()
                local placeLine = game.PlaceId == 119091355492870 and "Map: Sea 1 / Source"
                    or game.PlaceId == 78848478384148 and "Map: Raid T.O.P"
                    or ("Map PlaceId: " .. tostring(game.PlaceId))
                local detail = placeLine .. "\nRaid: " .. (running and "Running" or "Stopped")
                    .. " | Auto: " .. (autoRunning and "ON" or "OFF")
                if game.PlaceId == 78848478384148 then
                    detail = detail .. "\nBosses alive: " .. tostring(bossCount)
                else
                    detail = detail .. "\nDragon Balls: " .. (hasBalls and "7/7 ✅" or tostring(ballMessage))
                end
                RaidTOPStatusPara:SetTitle("Status: " .. tostring(phase))
                RaidTOPStatusPara:SetContent(detail)
            end)
        end
    end)
    if withShop then
        BuildShopTOPSection(RaidTOPPage)
    end
    return RaidTOPPage
end
end
do
if not IS_MOON_MAP and not IS_RAID_TOP_MAP then
    _G.LastSkillTime = 0
    _G.LastSkillKey = ""
    _G.DASH_SKILLS = {x = true}
    _G.DASH_NEGATE_TIME = 0.35
    local function AutoSkill()
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local Skills = {}
            if _G.AutoSkillZ then table.insert(Skills, "z") end
            if _G.AutoSkillX then table.insert(Skills, "x") end
            if _G.AutoSkillC then table.insert(Skills, "c") end
            if _G.AutoSkillV then table.insert(Skills, "v") end
            if _G.AutoSkillF then table.insert(Skills, "f") end
            if #Skills == 0 then return end
            local Skill = Skills[math.random(#Skills)]
            _G.LastSkillTime = tick()
            _G.LastSkillKey = Skill
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local action = remotes and remotes:FindFirstChild("Action")
            if not action then return end
            for _, Tool in ipairs(char:GetChildren()) do
                if Tool:IsA("Tool") then
                    action:FireServer(Tool.Name, Skill)
                end
            end
            if _G.ClearDashBodyMovers and hrp then
                _G.ClearDashBodyMovers(hrp, 0.8)
            end
        end)
    end
    function _G.ClearDashBodyMovers(hrp, duration)
        if not hrp or not hrp.Parent then return end
        duration = duration or 0.8
        task.spawn(function()
            local startTime = tick()
            while tick() - startTime < duration do
                task.wait(0.03)
                if not hrp or not hrp.Parent then break end
                for _, child in ipairs(hrp:GetChildren()) do
                    if child:IsA("BodyVelocity") then
                        if child.Name == "Fly" or child.Name == "BodyVelocity"
                            or child.Name == "DashVelocity" or child.Name == "AntiDashBV" then
                            pcall(function() child:Destroy() end)
                        end
                    elseif child:IsA("BodyGyro") then
                        if child.Name == "BodyGyro" or child.Name == "DashGyro" then
                            pcall(function() child:Destroy() end)
                        end
                    elseif child:IsA("AlignPosition") then
                        if child.Name == "AlignPosition" or child.Name == "DashAlign" then
                            pcall(function() child:Destroy() end)
                        end
                    end
                end
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end
        end)
    end
    local function EquipWeapon()
        if _G.RaidBuffSpamActive or _G.DragonBuffSpamActive or _G.LavaBuffSpamActive then return end
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, v in ipairs(char:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("Type") ~= _G.MainWeapon then
                    v.Parent = LocalPlayer.Backpack
                end
            end
            for _, v in ipairs(LocalPlayer.Backpack:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("Type") == _G.MainWeapon then
                    char.Humanoid:EquipTool(v)
                    break
                end
            end
            for _, v in ipairs(char:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("Type") ~= _G.MainWeapon
                    and not table.find(_G.Select_EquipWeapon or {}, v:GetAttribute("Type")) then
                    v.Parent = LocalPlayer.Backpack
                end
            end
            for _, v in ipairs(LocalPlayer.Backpack:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("Type") ~= _G.MainWeapon
                    and table.find(_G.Select_EquipWeapon or {}, v:GetAttribute("Type")) then
                    v.Parent = char
                end
            end
        end)
    end
    local function Attack()
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local action = remotes and remotes:FindFirstChild("Action")
            if not action then return end
            for _, v in ipairs(char:GetChildren()) do
                if v:IsA("Tool") then action:FireServer(v.Name, "hit") end
            end
        end)
    end
    local VFX_CONNECTIONS = {}
    local VFX_KILL_CLASSES = {
        ["ParticleEmitter"] = true, ["Beam"] = true, ["Trail"] = true,
        ["Sparkles"] = true, ["Fire"] = true, ["Smoke"] = true,
        ["Highlight"] = true, ["PointLight"] = true,
        ["SpotLight"] = true, ["SurfaceLight"] = true,
    }
    local function TryKillVFX(obj)
        if not obj or not obj.Parent then return end
        local cls = obj.ClassName
        if not VFX_KILL_CLASSES[cls] then return end
        pcall(function()
            if cls == "ParticleEmitter" or cls == "Beam" or cls == "Trail"
                or cls == "Sparkles" or cls == "Fire" or cls == "Smoke" then
                if obj.Enabled then obj.Enabled = false end
            elseif cls == "Highlight" then
                if obj.Enabled then obj.Enabled = false end
            elseif cls == "PointLight" or cls == "SpotLight" or cls == "SurfaceLight" then
                if obj.Enabled then obj.Enabled = false end
            end
        end)
    end
    local function KillVFXIn(container)
        if not container then return end
        pcall(function()
            for _, v in ipairs(container:GetDescendants()) do TryKillVFX(v) end
        end)
    end
    local function HookContainer(container)
        if not container then return end
        local conn = container.DescendantAdded:Connect(function(obj)
            if _G.VFXDisabled then TryKillVFX(obj) end
        end)
        table.insert(VFX_CONNECTIONS, conn)
    end
    local function NoVFX(State)
        _G.VFXDisabled = State
        for _, conn in ipairs(VFX_CONNECTIONS) do
            pcall(function() conn:Disconnect() end)
        end
        VFX_CONNECTIONS = {}
        if not State then return end
        KillVFXIn(workspace)
        local cam = workspace.CurrentCamera
        if cam then KillVFXIn(cam) end
        local char = LocalPlayer.Character
        if char then KillVFXIn(char) end
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then KillVFXIn(pg) end
        if char then
            local hum = char:FindFirstChild("Humanoid")
            if hum then
                if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
                if hum.JumpPower < 50 then hum.JumpPower = 50 end
            end
            for _, folderName in ipairs({"Stun", "StunS"}) do
                local folder = char:FindFirstChild(folderName)
                if folder and #folder:GetChildren() > 0 then
                    pcall(function() folder:ClearAllChildren() end)
                end
            end
        end
        HookContainer(workspace)
        if cam then HookContainer(cam) end
        if char then HookContainer(char) end
        if pg then HookContainer(pg) end
        local respawnConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
            if not _G.VFXDisabled then return end
            task.wait(0.5)
            KillVFXIn(newChar)
            HookContainer(newChar)
        end)
        table.insert(VFX_CONNECTIONS, respawnConn)
    end
    _G.MarvenNoVFX = NoVFX
    LocalPlayer.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
    local S2 = IS_SEA2_MAP
    local NullSec = setmetatable({}, {__index = function(t) return function() return t end end}) -- swallows calls for hidden sections
    local NullPage = {CreateSection = function() return NullSec end}
    local function Sec(page, title, side, show)
        if show == false then return NullSec end
        return page:CreateSection(title, side)
    end
    if S2 then -- Anti AFK fallback for Sea 2 (Idled hook above covers the normal case)
        local function antiAfkPulse()
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new(0, 0))
            end)
        end
        task.spawn(function()
            while task.wait(60) do antiAfkPulse() end
        end)
    end
    local Tab1 = Window:CreateTab(S2 and "Setting" or "Settings", true, false)
    local Tab_Page1 = Tab1:CreatePage(S2 and "Main Setting" or "Main Settings")
    local Weapon = Tab_Page1:CreateSection("🗡️ Select Weapon", "Left")
    local AutoSkills = Tab_Page1:CreateSection("⚔️ Auto Skills", "Left")
    local Method = Tab_Page1:CreateSection("🎯 Select Method Farm", "Right")
    local Haki = Tab_Page1:CreateSection("👁️ Haki", "Right")
    local VFX = Tab_Page1:CreateSection("✨ VFX", "Right")
    local Tab_Page2 = Tab1:CreatePage(S2 and "Other Setting" or "Other Settings")
    local Accessory = Tab_Page2:CreateSection("🎒 Accessory & Rebirth", "Right")
    local Potion = Tab_Page2:CreateSection("🧪 Auto Use X2 Potion", "Left")
    Weapon:Dropdown({
        Title = "Main Weapon (Attack)",
        Options = TypeTool, Multi = false, Value = "Melee",
        Callback = function(Value) _G.MainWeapon = Value end
    })
    Weapon:Dropdown({
        Title = "Select Support Weapon",
        Options = TypeTool, Multi = true,
        Callback = function(Value) _G.Select_EquipWeapon = Value end
    })
    AutoSkills:Toggle({Title = "Auto Skill Z", Id = "SKILLZ", Value = false, Callback = function(v) _G.AutoSkillZ = v end})
    AutoSkills:Toggle({Title = "Auto Skill X", Id = "SKILLX", Value = false, Callback = function(v) _G.AutoSkillX = v end})
    AutoSkills:Toggle({Title = "Auto Skill C", Id = "SKILLC", Value = false, Callback = function(v) _G.AutoSkillC = v end})
    AutoSkills:Toggle({Title = "Auto Skill V", Id = "SKILLV", Value = false, Callback = function(v) _G.AutoSkillV = v end})
    AutoSkills:Toggle({Title = "Auto Skill F", Id = "SKILLF", Value = false, Callback = function(v) _G.AutoSkillF = v end})
    Haki:Toggle({Title = "Auto Enable Haki", Id = "AENHAKI", Value = false, Callback = function(v) _G.Auto_Haki = v end})
    Method:Dropdown({
        Title = "Select Farm Method",
        Options = {"Behind", "Below", "Upper", "Front"},
        Id = "SELEMETHODFARM", Multi = false, Value = "Upper",
        Callback = function(v) _G.Select_Method = v end
    })
    Method:Slider({
        Title = "Farm Distance", Min = 0, Max = 30, Value = 5,
        Callback = function(v) _G.Distance_Farm = v end
    })
    VFX:Toggle({Title = "Disable VFX", Value = false, Callback = function(v) NoVFX(v) end})
    Accessory:Toggle({
        Title = "Auto Equip Best Accessory", Value = false,
        Callback = function(v) _G.Auto_Equip_Accessory = v end
    })
    Accessory:Toggle({
        Title = "Auto Rebirth (Max Level)", Value = false,
        Callback = function(v) _G.Auto_Rebirth = v end
    })
    Potion:Dropdown({
        Title = "🧪 Select X2 Potion",
        Options = X2List, Multi = true,
        Callback = function(v)
            local list = {}
            local seen = {}
            local function addItem(item)
                if type(item) == "string" and item ~= "" and not seen[item] then
                    seen[item] = true
                    table.insert(list, item)
                end
            end
            if type(v) == "table" then
                for _, item in ipairs(v) do addItem(item) end
                for key, val in pairs(v) do if val == true then addItem(key) end end
            elseif type(v) == "string" and v ~= "" then
                addItem(v)
            end
            _G.Select_Potion = list
            for _, p in ipairs(list) do  end
        end
    })
    Potion:Toggle({
        Title = "🤖 Auto Use Potion", Value = false,
        Callback = function(v)
            _G.Auto_Use_Potion = v
        end
    })
    local PotionInfoPara = Potion:Paragraph({ Title = "🍦 X2 Potions: ---", Content = "Select Potion to view" })
    local Tab2 = Window:CreateTab("Main", false, false)
    local Farm = Tab2:CreatePage("Farm")
    local AllBoss = Tab2:CreatePage("Boss")
    local RaidBossPage = S2 and NullPage or Tab2:CreatePage("Raid Boss & Shop")
    local RaidTOPPage = S2 and NullPage or BuildRaidTOPPage(Tab2, true)
    local RaidDun = Tab2:CreatePage(S2 and "Weapon" or "Dungeon, Shop / Weapon")
    local AutoFarmCard = Farm:CreateSection("🌾 Auto Farm", "Left")
    local MaterialCard = Farm:CreateSection("⛏️ Auto Farm Material", "Right")
    local Boss = Sec(AllBoss, "👹 Boss", "Left", not S2)
    local Thief = AllBoss:CreateSection("💸 Thief", "Left")
    local Piccolo = Sec(AllBoss, "🐉 Piccolo", "Left", not S2)
    local SpawnedT = Sec(AllBoss, "🔍 Spawned Check", "Right", not S2)
    local Duck = Sec(AllBoss, "🦆 Duck", "Right", not S2)
    local DevilBoat = Sec(AllBoss, "⛵ Devil Boat", "Right", not S2)
    local Kraken = Sec(AllBoss, "🐙 Kraken", "Left", not S2)
    local ALLBOSS = Sec(AllBoss, "🔴 All Boss", "Right", not S2)
    local DungeonCard = Sec(RaidDun, "🏰 Auto Dungeon", "Left", not S2)
    local ShopDunCard = Sec(RaidDun, "🏪 Shop Dungeon", "Left", not S2)
    local WeaponCraft = RaidDun:CreateSection("🔨 Weapon", "Left")
    local DungeonSettingsCard = Sec(RaidDun, "⚙️ Dungeon Settings", "Right", not S2)
    local ShopDunInfoCard = Sec(RaidDun, "📊 Shop Dungeon Info", "Right", not S2)
    local RaidCard = Sec(RaidDun, "🌋 Auto Raid Moon", "Right", not S2)
    local RaidBossCard = RaidBossPage:CreateSection("⚔️ Auto Raid Boss", "Left")
    local RaidBossInfoCard = RaidBossPage:CreateSection("📋 Raid Info", "Right")
    local ShopRaidCard = RaidBossPage:CreateSection("🏪 Shop Raid", "Left")
    local ShopRaidInfoCard = RaidBossPage:CreateSection("📊 Shop Info", "Right")
    local RaidSettingsCard = RaidBossPage:CreateSection("⚙️ Raid Settings", "Right")
    local TimeMysteryCard = RaidBossPage:CreateSection("🎁 Mystery Box", "Left")
    AutoFarmCard:Toggle({
        Title = "Auto Level Farm",
        Value = false,
        Callback = function(v)
            _G.Auto_Farm_Level = v
            if v then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
            end
        end
    })
    MaterialCard:Dropdown({
        Title = "Select Farm Material",
        Options = ItemAll, Multi = true,
        Callback = function(v)
            local list = {}
            if type(v) == "table" then
                for _, item in pairs(v) do
                    if type(item) == "string" then table.insert(list, item) end
                end
            elseif type(v) == "string" then
                table.insert(list, v)
            end
            _G.Select_Material = list
        end
    })
    MaterialCard:Toggle({
        Title = "Auto Farm Material",
        Value = false,
        Callback = function(v) _G.Auto_Farm_Material = v end
    })
    Boss:Dropdown({
        Title = "Select Boss",
        Options = Bosses, Multi = false,
        Callback = function(v) _G.Select_Boss = v end
    })
    Boss:Toggle({
        Title = "Auto Farm All Boss (Full)",
        Value = false,
        Callback = function(v) _G.Auto_FarmBoss = v end
    })
    Thief:Toggle({
        Title = S2 and "Auto Farm Thief" or "Auto Farm Thief Chest",
        Value = false,
        Callback = function(v) _G.Auto_BaconThief = v end
    })
    Piccolo:Toggle({
        Title = "Auto Farm Piccolo",
        Value = false,
        Callback = function(v) _G.Auto_Piccolo = v end
    })
    Duck:Toggle({
        Title = "Auto Farm Duck (Full)",
        Value = false,
        Callback = function(v)
            _G.Auto_DuckAutomatically = v
            if v then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
            end
        end
    })
    DevilBoat:Toggle({
        Title = "Auto Farm Devil Boat",
        Value = false,
        Callback = function(v) _G.Auto_DevilBoat = v end
    })
    Kraken:Toggle({
        Title = "Auto Farm Kraken",
        Value = false,
        Callback = function(v) _G.Auto_Kraken = v end
    })
    ALLBOSS:Toggle({
        Title = "👹 Auto Boss All",
        Desc = "Auto: Piccolo, Devil Boat, Thief, Kraken",
        Value = false,
        Callback = function(v)
            _G.AutoBossAll = v
            if v then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
            end
        end
    })
    local Spawn_Status = SpawnedT:Paragraph({Title = "Spawn Status", Content = "N/A"})
    local Item_Auto = WeaponCraft:Paragraph({Title = "Item Requirements ( None )", Content = "N/A"})
    WeaponCraft:Dropdown({
        Title = "Select Weapon Craft",
        Options = WeaponAll, Multi = false,
        Callback = function(v) _G.Select_Item = v end
    })
    WeaponCraft:Button({
        Title = "Craft Weapon",
        Callback = function()
            local Data = UseItems and UseItems[_G.Select_Item]
            if Data then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                    "fire", nil, "Craft", _G.Select_Item, Data.Type
                )
            end
        end
    })
    local NotifyClass = false
    WeaponCraft:Toggle({
        Title = "Auto Craft Weapon (Full)",
        Value = false,
        Callback = function(v)
            _G.Auto_CraftWeapon = v
            if not v then NotifyClass = false end
        end
    })
    WeaponCraft:Toggle({
        Title = "Auto Farm Set Weapon",
        Value = false,
        Callback = function(v) _G.Auto_Farm_Set = v end
    })
    RaidCard:Toggle({
        Title = "Auto Raid Moon (Full)",
        Value = false,
        Callback = function(v)
            _G.Auto_Raid = v
            if v then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
            end
        end
    })
    DungeonCard:Textbox({
        Title = "Dungeon Orb to Use",
        Id = "DUNOTOUSE",
        Placeholder = "...",
        Callback = function(v) _G.Dungeon_UseValue = tonumber(v) or 1 end
    })
    DungeonSettingsCard:Slider({
        Title = "Health Return %",
        Min = 5, Max = 100, Value = 30,
        Callback = function(v) _G.HealthPercent = v end
    })
    DungeonSettingsCard:Slider({
        Title = "Dungeon Height",
        Min = 5, Max = 100, Value = 25,
        Callback = function(v) _G.DungeonHeight = v end
    })
    DungeonCard:Toggle({
        Title = "🏰 Auto Dungeon (Full)",
        Value = false,
        Callback = function(v)
            _G.Auto_Dungeon = v
            if v then
                pcall(function()
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
                end)
            end
        end
    })
    local RaidBossData = {
        ["Bacon of Grudge"] = {
            Name = "Bacon of Grudge",
            Reward = "Time Mystery Box x5, 7500 Diamond, Beli 50M, x3 Potion",
            PortalCost = 1, Valid = true
        },
        ["Dragon"] = {
            Name = "Dragon",
            Reward = "Thunder Mystery Box x5, 15k Diamond, Beli 100M, x3 Potion",
            PortalCost = 1, Valid = true
        },
        ["Lava Titan"] = {
            Name = "Lava Titan",
            Reward = "Lava Mystery Box x5, 20k Diamond, Beli 200M, x3 Potion",
            PortalCost = 1, Valid = true, OffsetY = 25,
        },
    }
    local RaidBossInfoPara = RaidBossInfoCard:Paragraph({
        Title = "Name: ( not selected )",
        Content = "Please choose a Boss Raid!!",
        TitleSize = 18, ContentSize = 16, TextSize = 16,
    })
	local PortalGunPara = RaidBossInfoCard:Paragraph({
    Title = "🔫 Portal Gun: ---",
    Content = "Loading...",
    TitleSize = 18, ContentSize = 16, TextSize = 16,
    })
    RaidBossCard:Dropdown({
    Title = "Choose a boss to raid",
    Options = {"Bacon of Grudge", "Dragon", "Lava Titan"},
    Multi = false,
    Callback = function(Value)
        _G.AutoRaidWho = Value
        local Data = RaidBossData[Value]
        if Data then
            RaidBossInfoPara:SetTitle("Name: " .. Data.Name)
            RaidBossInfoPara:SetContent("Reward: " .. Data.Reward .. "\n- " .. Data.PortalCost .. " Portal Gun")
            local Inv = GetInventory()
            local portalGun = (Inv["Portal Gun"] and Inv["Portal Gun"].amount) or 0
            local cost = Data.PortalCost or 1
            local canRun = math.floor(portalGun / cost)
            PortalGunPara:SetTitle("🔫 Portal Gun: " .. FormatNumber(portalGun))
            PortalGunPara:SetContent(string.format(
                "🎯 %s — %d/raid session\n✅ Can be raided: %d time",
                Value, cost, canRun
            ))
        end
    end
})
    RaidBossCard:Button({
        Title = "Start Raid Now!!",
        Callback = function()
            local Data = RaidBossData[_G.AutoRaidWho]
            if not Data then
                _G.SeaNotify("❌ Raid not selected", "Please choose a Boss Raid!", 3)
                return
            end
            if not Data.Valid then
                _G.SeaNotify("❌ Invalid Raid", "NO RAID!!!", 3)
                return
            end
            if _G.AutoRaidWho == "Dragon" then
                if _G.AutoRaidRunning then _G.AutoRaidRunning = false end
                if _G.AutoRaidLava then _G.AutoRaidLava = false end
                _G.AutoRaidDragon = not _G.AutoRaidDragon
                _G.SeaNotify(
                    _G.AutoRaidDragon and "▶️ Start Dragon Raid" or "⏹️ Stop Dragon Raid",
                    "Dragon", 3
                )
                return
            end
            if _G.AutoRaidWho == "Lava Titan" then
                if _G.AutoRaidRunning then _G.AutoRaidRunning = false end
                if _G.AutoRaidDragon then _G.AutoRaidDragon = false end
                _G.AutoRaidLava = not _G.AutoRaidLava
                _G.SeaNotify(
                    _G.AutoRaidLava and "▶️ Start Lava Raid" or "⏹️ Stop Lava Raid",
                    "Lava Titan", 3
                )
                return
            end
            if _G.AutoRaidDragon then _G.AutoRaidDragon = false end
            if _G.AutoRaidLava then _G.AutoRaidLava = false end
            _G.AutoRaidRunning = not _G.AutoRaidRunning
            _G.SeaNotify(_G.AutoRaidRunning and "▶️ Start Raid" or "⏹️ Stop Raid", Data.Name, 3)
        end
    })
    RaidSettingsCard:Slider({
    Title = "Bacon Boss Height",
    Min = 0, Max = 150, Value = 55,
    Callback = function(v)
        _G.BaconBossHeight = v
        _G.BACON_BOSS_HEIGHT = v
    end
    })
    RaidSettingsCard:Slider({
        Title = "Golden Ball Height",
        Min = 0, Max = 150, Value = 25,
        Callback = function(v) _G.RaidBallOffsetY = v end
    })
	RaidSettingsCard:Slider({
    Title = "Dragon Height",
    Min = 0, Max = 100, Value = 25,
    Callback = function(v)
        _G.DragonAimHeight = v
        _G.DRAGON_AIM_HEIGHT = v
    end
    })
	RaidSettingsCard:Slider({
    Title = "Lava Height",
    Min = 0, Max = 100, Value = 25,
    Callback = function(v)
        _G.LavaAimHeight = v
        _G.LAVA_AIM_HEIGHT = v
    end
    })
    RaidSettingsCard:Toggle({
        Title = "Clear Boss Mobs When Immune",
        Desc = "If the Bacon boss takes no damage for a while, kill the mobs it spams first, then hit the boss again.",
        Value = true,
        Callback = function(v) _G.BaconMinionClear = v end
    })
    RaidSettingsCard:Slider({
        Title = "Immune Detect Time (s)",
        Min = 4, Max = 40, Value = 10,
        Callback = function(v) _G.BACON_STUCK_TIME = v end
    })
    RaidSettingsCard:Toggle({
    Title = "I Am Thanos",
    Desc = "When \"I Am Thanos\" is enabled, it will Auto-use the F skill of the Thanos equipment when fighting any Raid Boss below 50% HP.",
    Value = true,
    Callback = function(v)
        _G.UseThanosF = v
    end
    })
    local ShopInfoPara = ShopRaidInfoCard:Paragraph({
        Title = "RaidPoint: ( loading... )",
        Content = "Restock In: ( loading... )"
    })
    local ShopItemInfo = ShopRaidInfoCard:Paragraph({
        Title = "Item: ( not selected )",
        Content = "Select item from dropdown"
    })
    _G.SelectedShopItem = nil
    local ShopItemDropdown = nil
    local LastShopItemsStr = ""
    local ShopDropdownInitialized = false
    local function UpdateShopDropdown(items)
        if #items == 0 then return end
        local itemsStr = table.concat(items, ",")
        if itemsStr == LastShopItemsStr and ShopItemDropdown then return end
        LastShopItemsStr = itemsStr
        if not ShopItemDropdown then
            ShopItemDropdown = ShopRaidCard:Dropdown({
                Title = "Select Items to Purchase",
                Options = items,
                Multi = false,
                Callback = function(Value)
                    _G.SelectedShopItem = Value
                    ShopItemInfo:SetTitle("Item: " .. Value)
                    ShopItemInfo:SetContent("Selected — press BUY to purchase")
                end
            })
            ShopDropdownInitialized = true
        else
            local updated = false
            pcall(function()
                if ShopItemDropdown.Set then
                    ShopItemDropdown:Set(items); updated = true
                elseif ShopItemDropdown.UpdateOptions then
                    ShopItemDropdown:UpdateOptions(items); updated = true
                end
            end)
            if not updated then
                pcall(function() ShopItemDropdown:Destroy() end)
                ShopItemDropdown = ShopRaidCard:Dropdown({
                    Title = "Select Items to Purchase",
                    Options = items,
                    Multi = false,
                    Callback = function(Value)
                        _G.SelectedShopItem = Value
                        ShopItemInfo:SetTitle("Item: " .. Value)
                        ShopItemInfo:SetContent("Selected — press BUY to purchase")
                    end
                })
            end
        end
    end
    ShopRaidCard:Button({
        Title = "BUY!!",
        Callback = function()
            if not _G.SelectedShopItem then
                _G.SeaNotify("❌ No item selected", "Please choose an item first!", 3)
                return
            end
            ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                "fire", nil, "buy_raidshop", _G.SelectedShopItem
            )
            _G.SeaNotify("✅ Purchased", _G.SelectedShopItem, 3)
        end
    })
    _G.MysteryBoxSelected = "Time Mystery Box"
    _G.MysteryBoxAmount = 1
    _G.MysteryBoxAuto = false
    _G.MysteryBoxAutoDelay = 0.5
    _G.MysteryBoxLastOpen = 0
    _G.MysteryBoxLastInfo = 0
    _G.MysteryBoxOutNotified = false
    local MYSTERY_REWARD_FRAMES = {
        "Frame_CompactRandom",
        "Frame_RandomItem",
    }
    _G.MysteryBoxCloseAt = _G.MysteryBoxCloseAt or {}
    _G.MysteryBoxHookedFrames = _G.MysteryBoxHookedFrames or {}
    _G.MysteryBoxFrameConns = _G.MysteryBoxFrameConns or {}
    local MysteryBoxList = {"Time Mystery Box", "Thunder Mystery Box", "Lava Mystery Box"}
    local MysteryBoxInfo = TimeMysteryCard:Paragraph({
        Title = "🎁 Mystery Box: ---",
        Content = "Select the box below"
    })
    TimeMysteryCard:Dropdown({
        Title = "🎁 Select Mystery Box",
        Options = MysteryBoxList, Multi = false, Value = "Time Mystery Box",
        Callback = function(v)
            local val = type(v) == "table" and (next(v) or "Time Mystery Box") or v
            if type(val) ~= "string" then val = "Time Mystery Box" end
            if not table.find(MysteryBoxList, val) then val = "Time Mystery Box" end
            _G.MysteryBoxSelected = val
            _G.MysteryBoxOutNotified = false
        end
    })
    TimeMysteryCard:Textbox({
        Title = "Open Amount (1-100)",
        Placeholder = "1", Value = "1",
        Callback = function(v)
            local n = tonumber(v) or 1
            if n < 1 then n = 1 end
            if n > 100 then n = 100 end
            _G.MysteryBoxAmount = n
        end
    })
    TimeMysteryCard:Button({
        Title = "🎁 OPEN (once)",
        Callback = function()
            local boxName = _G.MysteryBoxSelected or "Time Mystery Box"
            local amount = tonumber(_G.MysteryBoxAmount) or 1
            if amount < 1 then amount = 1 end
            if amount > 100 then amount = 100 end
            _G.MysteryBoxAmount = amount
            local Inv = GetInventory()
            local have = (Inv[boxName] and Inv[boxName].amount) or 0
            if have <= 0 then
                _G.SeaNotify("❌ No Box", boxName .. " (0)", 3)
                return
            end
            local useCount = math.min(amount, have)
            local NetworkEvent = ReplicatedStorage
                :FindFirstChild("Modules") and ReplicatedStorage.Modules
                :FindFirstChild("NetworkFramework") and ReplicatedStorage.Modules.NetworkFramework
                :FindFirstChild("NetworkEvent")
            if not NetworkEvent then
                _G.SeaNotify("❌ Remote not found", "NetworkEvent", 3)
                return
            end
            local ok = pcall(function()
                NetworkEvent:FireServer("fire", nil, boxName, useCount)
            end)
            if ok then
                _G.SeaNotify("🎁 Opening", boxName .. " x" .. useCount .. " (have " .. have .. ")", 3)
            else
                _G.SeaNotify("❌ Fire error", "Cannot open box", 3)
            end
        end
    })
    TimeMysteryCard:Toggle({
        Title = "🤖 Auto Open Box",
        Value = false,
        Callback = function(v)
            _G.MysteryBoxAuto = v
            _G.MysteryBoxLastOpen = 0
            _G.MysteryBoxOutNotified = false
            if v then else end
        end
    })
    local ShopDunInfoPara = ShopDunInfoCard:Paragraph({
        Title = "DungeonPoint: ( loading... )",
        Content = "Select Auto Buy item on the left"
    })
    local ShopDunItemInfo = ShopDunInfoCard:Paragraph({
        Title = "Item: ( not selected )",
        Content = "Select item from dropdown"
    })
    _G.AutoBuyDunItem = nil
    _G.AutoBuyDunRunning = false
    local AutoBuyDunDropdown = nil
    local LastAutoBuyDunStr = ""
    local function GetAllShopDunItems()
        local items, seen = {}, {}
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        if hud and hud:FindFirstChild("Main") then
            local shop = hud.Main:FindFirstChild("Frame_ShopDungeon")
            if shop then
                local sf = shop:FindFirstChild("ShopScrollingFrame")
                if sf then
                    for _, item in pairs(sf:GetChildren()) do
                        if item:IsA("Frame") then
                            local main = item:FindFirstChild("Main")
                            if main then
                                local titleLbl = main:FindFirstChild("TitleLabel")
                                if titleLbl and titleLbl.Text and titleLbl.Text ~= "" then
                                    if not seen[titleLbl.Text] then
                                        seen[titleLbl.Text] = true
                                        table.insert(items, titleLbl.Text)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        table.sort(items)
        return items
    end
    local function UpdateDunDropdown(items)
        if #items == 0 then return end
        local itemsStr = table.concat(items, ",")
        if itemsStr == LastAutoBuyDunStr and AutoBuyDunDropdown then return end
        LastAutoBuyDunStr = itemsStr
        if not AutoBuyDunDropdown then
            AutoBuyDunDropdown = ShopDunCard:Dropdown({
                Title = "Auto Buy Items",
                Options = items,
                Multi = false,
                Callback = function(Value)
                    _G.AutoBuyDunItem = Value
                    ShopDunItemInfo:SetTitle("Item: " .. Value)
                    ShopDunItemInfo:SetContent("Selected — enable Auto Buy Toggle")
                end
            })
        else
            local updated = false
            pcall(function()
                if AutoBuyDunDropdown.Set then
                    AutoBuyDunDropdown:Set(items); updated = true
                elseif AutoBuyDunDropdown.UpdateOptions then
                    AutoBuyDunDropdown:UpdateOptions(items); updated = true
                end
            end)
            if not updated then
                pcall(function() AutoBuyDunDropdown:Destroy() end)
                AutoBuyDunDropdown = ShopDunCard:Dropdown({
                    Title = "Auto Buy Items",
                    Options = items,
                    Multi = false,
                    Callback = function(Value)
                        _G.AutoBuyDunItem = Value
                        ShopDunItemInfo:SetTitle("Item: " .. Value)
                        ShopDunItemInfo:SetContent("Selected — enable Auto Buy Toggle")
                    end
                })
            end
        end
    end
    ShopDunCard:Toggle({
        Title = "Auto Buy",
        Value = false,
        Callback = function(Value)
            if Value and not _G.AutoBuyDunItem then
                _G.SeaNotify("❌ No item selected", "Choose Auto Buy item first!", 3)
                _G.AutoBuyDunRunning = false
                return
            end
            _G.AutoBuyDunRunning = Value
            _G.SeaNotify(Value and "▶️ Enable Auto Buy" or "⏹️ Disable Auto Buy", _G.AutoBuyDunItem or "N/A", 3)
        end
    })
    local Tab3 = Window:CreateTab("Other", false, false)
    local RandomM = Tab3:CreatePage("Random Chest")
    local CraftTablePage = Tab3:CreatePage("Craft Table")
    local GokuPage = S2 and NullPage or Tab3:CreatePage("Npc Goku Gods")
    local SH_Page = S2 and NullPage or Tab3:CreatePage("Server Hop")
    local SH_Section = SH_Page:CreateSection("🌀 Server Hop", "Left")
    local SH_StatusSec = SH_Page:CreateSection("📊 Status", "Right")
    local SH_MobOptions = {"Bacon Thief", "DevilBoat", "Kraken", "Piccolo", "Duck Monster"}
    local SH_StatusPara = SH_StatusSec:Paragraph({
        Title = "🎯 Đang chờ",
        Content = "Chọn mob và bật Auto Join"
    })
    SH_Section:Dropdown({
        Title = "🎯 Chọn Mob ưu tiên",
        Options = SH_MobOptions,
        Multi = true,
        Callback = function(v)
            local list = {}
            if type(v) == "table" then
                for _, item in pairs(v) do
                    if type(item) == "string" then table.insert(list, item) end
                end
            elseif type(v) == "string" then
                table.insert(list, v)
            end
            if #list == 0 then list = {"Bacon Thief"} end
            _G.SH_Config.PriorityMobs = list
            local str = table.concat(list, ", ")
            SH_StatusPara:SetContent("Đã chọn: " .. str)
        end
    })
    SH_Section:Toggle({
        Title = "🤖 Auto Join khi hết mob",
        Value = _G.SH_Config.AutoMode,
        Callback = function(v)
            _G.SH_Config.AutoMode = v
            if v then
                _G.SH_StartAuto()
            else
                _G.SH_StopAuto()
            end
        end
    })
    task.spawn(function()
        while task.wait(2) do
            pcall(function()
                if not SH_StatusPara then return end
                local count, found = _G.SH_CountMobs()
                local names = {}
                for n, c in pairs(found) do table.insert(names, n .. " x" .. c) end
                local deadCount = 0
                for mob, _ in pairs(_G.SH_RecentlyDead or {}) do
                    if mob and mob.Parent then deadCount = deadCount + 1 end
                end
                local status = ""
                if _G.SH_Runtime.AutoRunning then status = " [AUTO]"
                elseif _G.SH_Runtime.Running then status = " [HOPPING]" end
                SH_StatusPara:SetTitle(string.format("📊 Sống: %d | Chết: %d%s",
                    count, deadCount, status))
                SH_StatusPara:SetContent(
                    ((#names > 0) and table.concat(names, ", ") or "Không có mob sống")
                    .. "\nĐếm trống: " .. (_G.SH_Runtime.EmptyCount or 0)
                    .. "/" .. _G.SH_Config.EmptyChecks
                    .. " | Kỷ lục: " .. _G.SH_Runtime.BestCount
                    .. " | Đã thử: " .. _G.SH_Runtime.AttemptCount
                )
            end)
        end
    end)
    local DiamondChest = RandomM:CreateSection("💎 Diamond Chest", S2 and "Left" or "Right")
    local MoonChest = Sec(RandomM, "🌙 Moon Chest", "Left", not S2)
    local GuaranteeDiamond = RandomM:CreateSection("🎖️ Guarantee Gem Point", "Right")
    local GuaranteeMoon = Sec(RandomM, "☄️ Guarantee Moon Point", "Left", not S2)
    local DiamondChestInfo = DiamondChest:Paragraph({
        Title = "💎 Diamond: ---",
        Content = "📊 PointItem: ---"
    })
    DiamondChest:Dropdown({
        Title = "Select Random Diamond Chest",
        Options = RandomChestValue, Multi = false, Value = "x5",
        Callback = function(v)
            local val = type(v) == "table" and (next(v) or "x5") or v
            if type(val) ~= "string" then val = "x5" end
            _G.Select_Random = val
        end
    })
    DiamondChest:Button({
        Title = "🎲 Open once (Random Item)",
        Callback = function()
            local val = _G.Select_Random or "x5"
            ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "RandomItem", val)
            _G.SeaNotify("🎲 Opened", "RandomItem: " .. val, 2)
        end
    })
    DiamondChest:Toggle({
        Title = "Auto Random Diamond Chest",
        Value = false,
        Callback = function(v) _G.Auto_RandomChest = v end
    })
    local MoonChestInfo = MoonChest:Paragraph({
        Title = "🌙 MoonStone: ---",
        Content = "📊 MoonPoint: ---"
    })
    MoonChest:Dropdown({
        Title = "Select Random Moon Chest",
        Options = RandomChestValue, Multi = false, Value = "x5",
        Callback = function(v)
            local val = type(v) == "table" and (next(v) or "x5") or v
            if type(val) ~= "string" then val = "x5" end
            _G.Select_Random_Moon = val
        end
    })
    MoonChest:Button({
        Title = "🌙 Open once (Event Moon)",
        Callback = function()
            local val = _G.Select_Random_Moon or "x5"
            local moonStone = tonumber(LocalPlayer:GetAttribute("MoonStone")) or 0
            local costMap = {["x5"] = 25, ["x10"] = 50, ["x15"] = 75}
            local cost = costMap[val] or 25
            if moonStone < cost then
                _G.SeaNotify("❌ Not enough MoonStone",
                    "Need " .. cost .. ", have " .. FormatNumber(moonStone), 3)
                return
            end
            ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "EventMoon", val)
            _G.SeaNotify("🌙 Opened", "EventMoon: " .. val .. " (-" .. cost .. " MoonStone)", 2)
        end
    })
    MoonChest:Toggle({
        Title = "Auto Random Moon Chest",
        Value = false,
        Callback = function(v) _G.Auto_RandomChest_Moon = v end
    })
    local GuaranteeDiamondInfo = GuaranteeDiamond:Paragraph({
        Title = "💎 Diamond: ---",
        Content = "📊 PointItem: ---"
    })
    local GuaranteeDiamondSelectInfo = GuaranteeDiamond:Paragraph({
        Title = "Item: (not selected)",
        Content = "Price: ---"
    })
    GuaranteeDiamond:Dropdown({
        Title = "Select Guarantee Diamond Point",
        Options = Poitem, Multi = false,
        Callback = function(v)
            local val = type(v) == "table" and (next(v) or "") or v
            if type(val) ~= "string" then val = "" end
            _G.Select_Guarantee = val:match("^(.-) /") or val
        end
    })
    GuaranteeDiamond:Button({
        Title = "💎 BUY once",
        Callback = function()
            local itemName = _G.Select_Guarantee
            if not itemName or itemName == "" then
                _G.SeaNotify("❌ No item selected", "Please choose an item first!", 3)
                return
            end
            if type(itemName) == "table" then
                for _, v in pairs(itemName) do
                    if type(v) == "string" then itemName = v; break end
                end
            end
            itemName = tostring(itemName):match("^(.-) /") or tostring(itemName)
            itemName = itemName:gsub("^%s+", ""):gsub("%s+$", "")
            local pointItem = tonumber(LocalPlayer:GetAttribute("PointItem")) or 0
            local price = (PointItemM and PointItemM[itemName]) or 0
            if price <= 0 then
                _G.SeaNotify("❌ Not found", "Item: " .. itemName, 3)
                return
            end
            if pointItem < price then
                _G.SeaNotify("❌ Not enough PointItem",
                    "Need " .. FormatNumber(price) .. ", have " .. FormatNumber(pointItem), 3)
                return
            end
            ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                "fire", nil, "BuyGaranteeRandomItem", itemName
            )
            _G.SeaNotify("✅ Purchased", itemName .. " (-" .. FormatNumber(price) .. " Point)", 3)
        end
    })
    GuaranteeDiamond:Toggle({
        Title = "Auto Buy Guarantee Diamond",
        Value = false,
        Callback = function(v) _G.Auto_Guarantee = v end
    })
    local GuaranteeMoonInfo = GuaranteeMoon:Paragraph({
        Title = "🌙 MoonPoint: ---",
        Content = "💠 MoonStone: ---"
    })
    local GuaranteeMoonSelectInfo = GuaranteeMoon:Paragraph({
        Title = "🌙 Item: (not selected)",
        Content = "Price: ---"
    })
    GuaranteeMoon:Dropdown({
        Title = "Select Guarantee Moon Point",
        Options = PoiteMoon, Multi = false,
        Callback = function(v)
            local val = type(v) == "table" and (next(v) or "") or v
            if type(val) ~= "string" then val = "" end
            _G.Select_Guarantee_Moon = val:match("^(.-) /") or val
        end
    })
    GuaranteeMoon:Button({
        Title = "🌙 BUY once",
        Callback = function()
            local itemName = _G.Select_Guarantee_Moon
            if not itemName or itemName == "" then
                _G.SeaNotify("❌ No item selected", "Please choose an item first!", 3)
                return
            end
            if type(itemName) == "table" then
                for _, v in pairs(itemName) do
                    if type(v) == "string" then itemName = v; break end
                end
            end
            itemName = tostring(itemName):match("^(.-) /") or tostring(itemName)
            itemName = itemName:gsub("^%s+", ""):gsub("%s+$", "")
            local moonPoint = tonumber(LocalPlayer:GetAttribute("MoonPoint")) or 0
            local price = (PointItemMoon and PointItemMoon[itemName]) or 0
            if price <= 0 then
                _G.SeaNotify("❌ Not found", "Item: " .. itemName, 3)
                return
            end
            if moonPoint < price then
                _G.SeaNotify("❌ Not enough MoonPoint",
                    "Need " .. FormatNumber(price) .. ", have " .. FormatNumber(moonPoint), 3)
                return
            end
            ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                "fire", nil, "BuyGaranteeEventMoon", itemName
            )
            _G.SeaNotify("✅ Purchased", itemName .. " (-" .. FormatNumber(price) .. " MoonPoint)", 3)
        end
    })
    GuaranteeMoon:Toggle({
        Title = "Auto Buy Guarantee Moon",
        Value = false,
        Callback = function(v) _G.Auto_Guarantee_Moon = v end
    })
    task.spawn(function()
        while task.wait(1) do
            pcall(function()
                local diamond = tonumber(LocalPlayer:GetAttribute("Diamond")) or 0
                local pointItem = tonumber(LocalPlayer:GetAttribute("PointItem")) or 0
                local moonStone = tonumber(LocalPlayer:GetAttribute("MoonStone")) or 0
                local moonPoint = tonumber(LocalPlayer:GetAttribute("MoonPoint")) or 0
                DiamondChestInfo:SetTitle("💎 Diamond: " .. FormatNumber(diamond))
                DiamondChestInfo:SetContent("📊 PointItem: " .. FormatNumber(pointItem))
                MoonChestInfo:SetTitle("🌙 MoonStone: " .. FormatNumber(moonStone))
                MoonChestInfo:SetContent("📊 MoonPoint: " .. FormatNumber(moonPoint))
                GuaranteeDiamondInfo:SetTitle("💎 Diamond: " .. FormatNumber(diamond))
                GuaranteeDiamondInfo:SetContent("📊 PointItem: " .. FormatNumber(pointItem))
                GuaranteeMoonInfo:SetTitle("🌙 MoonPoint: " .. FormatNumber(moonPoint))
                GuaranteeMoonInfo:SetContent("💠 MoonStone: " .. FormatNumber(moonStone))
                if _G.Select_Guarantee and _G.Select_Guarantee ~= "" then
                    local itemName = tostring(_G.Select_Guarantee):match("^(.-) /") or tostring(_G.Select_Guarantee)
                    itemName = itemName:gsub("^%s+", ""):gsub("%s+$", "")
                    local price = (PointItemM and PointItemM[itemName]) or 0
                    local status = pointItem >= price and "✅ Can buy" or ("❌ Missing " .. FormatNumber(price - pointItem))
                    GuaranteeDiamondSelectInfo:SetTitle("🎯 " .. itemName)
                    GuaranteeDiamondSelectInfo:SetContent("Price: " .. FormatNumber(price) .. " | " .. status)
                end
                if _G.Select_Guarantee_Moon and _G.Select_Guarantee_Moon ~= "" then
                    local itemName = tostring(_G.Select_Guarantee_Moon):match("^(.-) /") or tostring(_G.Select_Guarantee_Moon)
                    itemName = itemName:gsub("^%s+", ""):gsub("%s+$", "")
                    local price = (PointItemMoon and PointItemMoon[itemName]) or 0
                    local status = moonPoint >= price and "✅ Can buy" or ("❌ Missing " .. FormatNumber(price - moonPoint))
                    GuaranteeMoonSelectInfo:SetTitle("🌙 " .. itemName)
                    GuaranteeMoonSelectInfo:SetContent("Price: " .. FormatNumber(price) .. " | " .. status)
                end
            end)
        end
    end)
    local function MysteryBox_CloseFrame(frame)
        if not frame or not frame.Parent then return false end
        local closeBtn = frame:FindFirstChild("Close_") or frame:FindFirstChild("Close")
            or frame:FindFirstChild("CloseButton") or frame:FindFirstChild("Exit")
        if closeBtn then
            pcall(function()
                if firesignal then firesignal(closeBtn.MouseButton1Click)
                elseif fireclickdetector then fireclickdetector(closeBtn)
                else closeBtn:Activate() end
            end)
        end
        task.wait(0.15)
        if frame.Parent and frame.Visible then
            pcall(function() frame.Visible = false end)
        end
        return true
    end
    local function MysteryBox_AttachAllHooks()
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        local main = hud and hud:FindFirstChild("Main")
        if not main then return end
        for _, name in ipairs(MYSTERY_REWARD_FRAMES) do
            local frame = main:FindFirstChild(name)
            if frame and not _G.MysteryBoxHookedFrames[frame] then
                _G.MysteryBoxHookedFrames[frame] = true
                local conn = frame:GetPropertyChangedSignal("Visible"):Connect(function()
                    if frame.Visible then
                        _G.MysteryBoxCloseAt[frame] = tick() + 5
                    else
                        _G.MysteryBoxCloseAt[frame] = 0
                    end
                end)
                table.insert(_G.MysteryBoxFrameConns, conn)
                if frame.Visible then _G.MysteryBoxCloseAt[frame] = tick() + 5 end
            end
        end
    end
    MysteryBox_AttachAllHooks()
    task.spawn(function()
        while task.wait(0.1) do
            pcall(function()
                local now = tick()
                MysteryBox_AttachAllHooks()
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                if main then
                    for _, name in ipairs(MYSTERY_REWARD_FRAMES) do
                        local frame = main:FindFirstChild(name)
                        if frame and frame.Visible then
                            if not _G.MysteryBoxCloseAt[frame] or _G.MysteryBoxCloseAt[frame] == 0 then
                                _G.MysteryBoxCloseAt[frame] = now + 5
                            end
                            if now >= _G.MysteryBoxCloseAt[frame] then
                                MysteryBox_CloseFrame(frame)
                                _G.MysteryBoxCloseAt[frame] = 0
                            end
                        else
                            if _G.MysteryBoxCloseAt[frame] and _G.MysteryBoxCloseAt[frame] > 0 then
                                _G.MysteryBoxCloseAt[frame] = 0
                            end
                        end
                    end
                end
                if now - _G.MysteryBoxLastInfo >= 0.5 then
                    _G.MysteryBoxLastInfo = now
                    local boxName = _G.MysteryBoxSelected or "Time Mystery Box"
                    local Inv = GetInventory()
                    local have = (Inv[boxName] and Inv[boxName].amount) or 0
                    local function Fmt(n)
                        n = tonumber(n) or 0
                        if n < 1000 then return tostring(math.floor(n)) end
                        if n < 1000000 then return string.format("%.1fK", n / 1000) end
                        return string.format("%.1fM", n / 1000000)
                    end
                    if MysteryBoxInfo then
                        local status = "OFF"
                        if _G.MysteryBoxAuto then
                            if have <= 0 then
                                status = "ON (⏸️ paused — out of stock)"
                            else
                                status = "ON (▶️ running)"
                            end
                        end
                        MysteryBoxInfo:SetTitle("🎁 " .. boxName .. ": " .. Fmt(have))
                        MysteryBoxInfo:SetContent(
                            "Selected: " .. boxName ..
                            "\nAmount: " .. tostring(_G.MysteryBoxAmount or 1) ..
                            " | Auto: " .. status
                        )
                    end
                end
                if not _G.MysteryBoxAuto then return end
                local boxName = _G.MysteryBoxSelected or "Time Mystery Box"
                local amount = tonumber(_G.MysteryBoxAmount) or 1
                if amount < 1 then amount = 1 end
                if amount > 100 then amount = 100 end
                local delay = tonumber(_G.MysteryBoxAutoDelay) or 0.5
                if delay < 0.1 then delay = 0.1 end
                if now - (_G.MysteryBoxLastOpen or 0) < delay then return end
                local Inv = GetInventory()
                local have = (Inv[boxName] and Inv[boxName].amount) or 0
                if have <= 0 then
                    if not _G.MysteryBoxOutNotified then
                        _G.MysteryBoxOutNotified = true
                        _G.SeaNotify("⏸️ Auto paused",
                            boxName .. " Out of stock — waiting for more boxes to arrive", 4)
                    end
                    return
                end
                if _G.MysteryBoxOutNotified then _G.MysteryBoxOutNotified = false end
                local useCount = math.min(amount, have)
                local NetworkEvent = ReplicatedStorage
                    :FindFirstChild("Modules") and ReplicatedStorage.Modules
                    :FindFirstChild("NetworkFramework") and ReplicatedStorage.Modules.NetworkFramework
                    :FindFirstChild("NetworkEvent")
                if not NetworkEvent then return end
                _G.MysteryBoxLastOpen = now
                pcall(function()
                    NetworkEvent:FireServer("fire", nil, boxName, useCount)
                end)
            end)
        end
    end)
    local CraftCard = CraftTablePage:CreateSection("🔨 Craft Table", "Left")
    local CraftStatusCard = CraftTablePage:CreateSection("📊 Status", "Right")
    local CraftInfoCard = CraftTablePage:CreateSection("📋 Craft Info", "Right")
    local CraftMainPara = CraftInfoCard:Paragraph({
        Title = "🔨 No Item selected",
        Content = "Choose item to start"
    })
    local CraftCanMakePara = CraftStatusCard:Paragraph({
        Title = "📊 Craftable count: ---",
        Content = "Waiting for item"
    })
    local CraftGuaranteePara = CraftStatusCard:Paragraph({
        Title = "🎁 Guarantee: ---/---",
        Content = "Waiting for item"
    })
    _G.SelectedCraftItem = nil
    _G.CraftDelay = 1.0
    local CraftCountSinceClaim = 0
    local LastCraftTimeSync = 0
    local function GetAllCraftItems()
        local items = {}
        if not CraftingTable then return items end
        pcall(function()
            for name, data in pairs(CraftingTable) do
                if data.need then table.insert(items, name) end
            end
        end)
        table.sort(items)
        return items
    end
    local function GetMaxCraftTimes(itemName)
        if not itemName or itemName == "" then return 0 end
        if not CraftingTable then return 0 end
        local Data = CraftingTable[itemName]
        if not Data or not Data.need then return 0 end
        local minCraft = math.huge
        for Item, Need in pairs(Data.need) do
            if Need > 0 then
                local have = GetItemAmount(Item)
                local can = math.floor(have / Need)
                if can < minCraft then minCraft = can end
            end
        end
        if minCraft == math.huge then return 0 end
        return minCraft
    end
    local function GetGuaranteeCount(itemName)
        if not itemName or itemName == "" then return 0, 0 end
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        if not hud or not hud:FindFirstChild("Main") then return 0, 0 end
        local guar = hud.Main:FindFirstChild("Frame_Guarantee")
        if not guar then return 0, 0 end
        local sf = guar:FindFirstChild("ScrollingFrame")
        if not sf then return 0, 0 end
        local itemFrame = sf:FindFirstChild(itemName)
        if not itemFrame then return 0, 0 end
        local main = itemFrame:FindFirstChild("Main")
        if not main then return 0, 0 end
        local amtLbl = main:FindFirstChild("AmountLabel")
        if not amtLbl then return 0, 0 end
        local txt = amtLbl.Text or ""
        local cur = tonumber(txt:match("^(%d+)")) or 0
        local max = tonumber(txt:match("/(%d+)")) or 0
        return cur, max
    end
    local function HasGuaranteeItemReady(itemName)
        local cur, max = GetGuaranteeCount(itemName)
        if max > 0 and cur >= max then return true end
        return false
    end
    local function ClaimGuaranteeItem(itemName)
        if not itemName or itemName == "" then return false end
        ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
            "fire", nil, "CraftTable", itemName, "Guarantee"
        )
        return true
    end
    local function BuildCraftInfo(itemName)
        if not itemName or itemName == "" then
            return "🔨 No Item selected", "Choose item to start"
        end
        if not CraftingTable or not CraftingTable[itemName] then
            return "❌ Item not found", itemName
        end
        local Data = CraftingTable[itemName]
        if not Data or not Data.need then return "❌ No recipe", itemName end
        local text = "📋 Recipe:\n"
        local maxCraft = math.huge
        for Item, Need in pairs(Data.need) do
            local have = GetItemAmount(Item)
            local can = Need > 0 and math.floor(have / Need) or 0
            if Need > 0 and can < maxCraft then maxCraft = can end
            local status = have >= Need and "✅" or "❌"
            text = text .. string.format(" %s %s: %d/%d\n", status, Item, have, Need)
        end
        if maxCraft == math.huge then maxCraft = 0 end
        text = text .. "\n🔨 Can craft: " .. maxCraft .. " times"
        return "🔨 " .. itemName, text
    end
    CraftCard:Dropdown({
        Title = "Select Items to Craft",
        Options = GetAllCraftItems(),
        Multi = false,
        Callback = function(Value) _G.SelectedCraftItem = Value end
    })
    CraftCard:Toggle({
        Title = "🔨 Auto Craft",
        Value = false,
        Callback = function(v) _G.AutoCraftRunning = v end
    })
    CraftCard:Toggle({
        Title = "✅ Auto Claim Guarantee",
        Value = true,
        Callback = function(v) _G.AutoClaimGuarantee = v end
    })
    task.spawn(function()
        local lastGuaranteeFire = 0
        local GUARANTEE_FIRE_DELAY = 0.3
        while task.wait(0.05) do
            if not _G.AutoClaimGuarantee then continue end
            if not _G.AutoCraftRunning then continue end
            if not _G.SelectedCraftItem or _G.SelectedCraftItem == "" then continue end
            local now = tick()
            local cur, max = GetGuaranteeCount(_G.SelectedCraftItem)
            if max > 0 and cur >= max then
                if now - lastGuaranteeFire >= GUARANTEE_FIRE_DELAY then
                    lastGuaranteeFire = now
                    ClaimGuaranteeItem(_G.SelectedCraftItem)
                end
            end
        end
    end)
    task.spawn(function()
        local lastCraftTime = 0
        local lastUICheck = 0
        local phase = "waiting"
        local UI_UPDATE_DELAY = 0.3
        local GUARANTEE_CLEAR_WAIT = 0.5
        while task.wait(0.05) do
            local now = tick()
            if now - lastUICheck >= UI_UPDATE_DELAY then
                lastUICheck = now
                if _G.SelectedCraftItem and _G.SelectedCraftItem ~= "" then
                    local title, content = BuildCraftInfo(_G.SelectedCraftItem)
                    CraftMainPara:SetTitle(title)
                    CraftMainPara:SetContent(content)
                    local canMake = GetMaxCraftTimes(_G.SelectedCraftItem)
                    local cur, max = GetGuaranteeCount(_G.SelectedCraftItem)
                    local statusIcon = "⏸️"
                    if phase == "crafting" then statusIcon = "🔨"
                    elseif phase == "waiting_guarantee" then statusIcon = "🛑"
                    elseif phase == "syncing" then statusIcon = "🔄"
                    elseif phase == "waiting" then statusIcon = "⏸️" end
                    CraftCanMakePara:SetTitle(statusIcon .. " Can craft: " .. canMake .. " times")
                    if phase == "crafting" then
                        local timeLeft = math.max(0, (_G.CraftDelay or 1.0) - (now - lastCraftTime))
                        CraftCanMakePara:SetContent("▶️ CRAFTING — " .. CraftCountSinceClaim ..
                            " | Wait: " .. string.format("%.1fs", timeLeft))
                    elseif phase == "waiting_guarantee" then
                        CraftCanMakePara:SetContent("🛑 WAITING FOR CLAIM GUARANTEE")
                    elseif phase == "syncing" then
                        CraftCanMakePara:SetContent("🔄 Waiting for server...")
                    elseif phase == "waiting" then
                        CraftCanMakePara:SetContent("⏸️ Waiting")
                    end
                    if max > 0 then
                        local gIcon = cur >= max and "🛑" or "🎁"
                        CraftGuaranteePara:SetTitle(gIcon .. " Guarantee: " .. cur .. "/" .. max)
                        if cur >= max then
                            CraftGuaranteePara:SetContent("⛔ FULL — Claiming...")
                        else
                            CraftGuaranteePara:SetContent("✅ Remaining " .. (max - cur) .. " empty slots")
                        end
                    else
                        CraftGuaranteePara:SetTitle("🎁 Guarantee: ---/---")
                        CraftGuaranteePara:SetContent("No item yet")
                    end
                else
                    CraftMainPara:SetTitle("🔨 No Item selected")
                    CraftMainPara:SetContent("Choose item to start")
                    CraftCanMakePara:SetTitle("📊 Craftable count: ---")
                    CraftCanMakePara:SetContent("Waiting for item")
                    CraftGuaranteePara:SetTitle("🎁 Guarantee: ---/---")
                    CraftGuaranteePara:SetContent("Waiting for item")
                end
            end
            if not _G.AutoCraftRunning then
                if phase ~= "waiting" then
                    phase = "waiting"
                    CraftCountSinceClaim = 0
                end
                continue
            end
            if not _G.SelectedCraftItem or _G.SelectedCraftItem == "" then continue end
            local Data = CraftingTable and CraftingTable[_G.SelectedCraftItem]
            if not Data or not Data.need then continue end
            local cur, max = GetGuaranteeCount(_G.SelectedCraftItem)
            if max > 0 and cur >= max then
                if phase ~= "waiting_guarantee" then phase = "waiting_guarantee" end
                continue
            end
            if phase == "waiting_guarantee" and (max == 0 or cur < max) then
                phase = "syncing"
                _G.LastSyncTime = now
                CraftCountSinceClaim = 0
                lastCraftTime = now
                continue
            end
            if phase == "syncing" then
                if now - (_G.LastSyncTime or 0) >= GUARANTEE_CLEAR_WAIT then
                    phase = "waiting"
                    lastCraftTime = now
                end
                continue
            end
            local CanCraft = true
            for Item, Need in pairs(Data.need) do
                if GetItemAmount(Item) < Need then CanCraft = false break end
            end
            if not CanCraft then
                if phase ~= "waiting" then phase = "waiting" end
                task.wait(0.5)
                continue
            end
            local craftDelay = tonumber(_G.CraftDelay) or 1.0
            if craftDelay < 0.1 then craftDelay = 0.1 end
            local timeSinceLastCraft = now - lastCraftTime
            if timeSinceLastCraft >= craftDelay then
                lastCraftTime = now
                phase = "crafting"
                CraftCountSinceClaim = CraftCountSinceClaim + 1
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                    "fire", nil, "CraftTable", _G.SelectedCraftItem, "Craft"
                )
            end
        end
    end)
    local GokuCurrentCard = GokuPage:CreateSection("📍 Available NPCs", "Left")
    local GokuActionCard = GokuPage:CreateSection("⚙️ Actions", "Right")
    local GokuCurrentPara = GokuCurrentCard:Paragraph({
        Title = "Npc Count: 0 / 5",
        Content = "Searching NPC..."
    })
    local GOKU_NPC_KEYWORDS = {"goku", "vegeta", "gohan", "goten", "trunk", "bardock"}
    local MAX_NPC_PER_SESSION = 5
    local MISS_THRESHOLD = 5
    _G.AutoGokuFind = false
    _G.AutoGokuTP = false
    local GokuSpawnData = {}
    local SessionSpawnedCount = 0
    local SessionNPCSpawned = {}
    local IgnoreNPCSpawned = {}
    local function FormatDuration(sec)
        sec = math.max(0, math.floor(sec))
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        if h > 0 then return string.format("%02d:%02d:%02d", h, m, s) end
        return string.format("%02d:%02d", m, s)
    end
    local function FormatClock(t)
        local d = os.date("*t", t)
        return string.format("%02d:%02d:%02d", d.hour, d.min, d.sec)
    end
    local function ResetGokuSession(reason)
        for npcName in pairs(SessionNPCSpawned) do
            IgnoreNPCSpawned[npcName] = true
        end
        GokuSpawnData = {}
        SessionSpawnedCount = 0
        SessionNPCSpawned = {}
        _G.SeaNotify("🔄 Reset NPC session", reason or "5 NPCs reached", 5)
    end
    local function ScanGokuNPCs()
        local results = {}
        local powerGod = workspace:FindFirstChild("Power God")
        if not powerGod then return results end
        local char = LocalPlayer.Character
        local myHrp = char and char:FindFirstChild("HumanoidRootPart")
        local now = tick()
        if SessionSpawnedCount >= MAX_NPC_PER_SESSION then
            ResetGokuSession("5 NPCs reached — reset session")
            return results
        end
        for _, obj in ipairs(powerGod:GetChildren()) do
            if obj:IsA("Model") then
                local lower = obj.Name:lower()
                local matched = false
                for _, kw in ipairs(GOKU_NPC_KEYWORDS) do
                    if lower:find(kw) then matched = true; break end
                end
                if matched then
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    local hum = obj:FindFirstChild("Humanoid")
                    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local dist = (myHrp and hrp) and (myHrp.Position - hrp.Position).Magnitude or -1
                    local data = GokuSpawnData[obj.Name]
                    if not data then
                        local isNewNPC = not IgnoreNPCSpawned[obj.Name] and not SessionNPCSpawned[obj.Name]
                        data = {firstSeenAt = now, spawnClock = os.time(), lastSeen = now, isAlive = true}
                        GokuSpawnData[obj.Name] = data
                        if isNewNPC then
                            SessionNPCSpawned[obj.Name] = true
                            SessionSpawnedCount = SessionSpawnedCount + 1
                            _G.SeaNotify("🎯 NPC Spawn!",
                                obj.Name .. " (" .. SessionSpawnedCount .. "/" .. MAX_NPC_PER_SESSION .. ")", 5)
                        end
                    else
                        data.lastSeen = now
                        if not data.isAlive then
                            data.isAlive = true
                            data.firstSeenAt = now
                            data.spawnClock = os.time()
                            if IgnoreNPCSpawned[obj.Name] then IgnoreNPCSpawned[obj.Name] = nil end
                            if not SessionNPCSpawned[obj.Name] and SessionSpawnedCount < MAX_NPC_PER_SESSION then
                                SessionNPCSpawned[obj.Name] = true
                                SessionSpawnedCount = SessionSpawnedCount + 1
                                _G.SeaNotify("🎯 NPC Respawn!",
                                    obj.Name .. " (" .. SessionSpawnedCount .. "/" .. MAX_NPC_PER_SESSION .. ")", 5)
                            else
                                _G.SeaNotify("🎯 NPC Respawn!", obj.Name .. " returned!", 5)
                            end
                        end
                    end
                    table.insert(results, {
                        Name = obj.Name,
                        Model = obj,
                        Position = hrp and hrp.Position or Vector3.zero,
                        Health = hum and hum.Health or 0,
                        HasPrompt = prompt ~= nil,
                        PromptText = prompt and prompt.ActionText or "N/A",
                        Distance = dist,
                        Prompt = prompt,
                        SpawnClock = data.spawnClock,
                        Elapsed = now - data.firstSeenAt
                    })
                end
            end
        end
        for name, data in pairs(GokuSpawnData) do
            if now - data.lastSeen > MISS_THRESHOLD and data.isAlive then
                data.isAlive = false
            end
        end
        table.sort(results, function(a, b)
            if a.Distance < 0 then return false end
            if b.Distance < 0 then return true end
            return a.Distance < b.Distance
        end)
        return results
    end
    local function RenderGokuCurrent(npcs)
        local text = {}
        table.insert(text, "Session: " .. SessionSpawnedCount .. "/" .. MAX_NPC_PER_SESSION)
        table.insert(text, "Present: " .. #npcs)
        table.insert(text, "─────────────────")
        if #npcs == 0 then
            table.insert(text, "❌ No NPCs")
        else
            for i, npc in ipairs(npcs) do
                local distText = npc.Distance >= 0 and string.format("%.0f studs", npc.Distance) or "?"
                table.insert(text, string.format(
                    "%d. %s\n ⏰ %s (for %s)\n 📏 %s | ❤️ %d\n 🖱️ %s (%s)",
                    i, npc.Name,
                    FormatClock(npc.SpawnClock), FormatDuration(npc.Elapsed),
                    distText, npc.Health,
                    npc.HasPrompt and "✅" or "❌", npc.PromptText
                ))
            end
        end
        GokuCurrentPara:SetTitle("Npc Count: " .. SessionSpawnedCount .. " / " .. MAX_NPC_PER_SESSION)
        GokuCurrentPara:SetContent(table.concat(text, "\n"))
    end
    local function ClickGokuNPC(npcData)
        if not npcData or not npcData.Model or not npcData.Model.Parent then return false end
        local prompt = npcData.Prompt
        if not prompt or not prompt.Parent then return false end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        hrp.CFrame = CFrame.new(npcData.Position + Vector3.new(0, 5, 0))
        task.wait(0.2)
        pcall(function() fireproximityprompt(prompt) end)
        return true
    end
    GokuActionCard:Toggle({
        Title = "🎯 Auto Find & Click NPC",
        Value = false,
        Callback = function(Value)
            _G.AutoGokuFind = Value
            _G.SeaNotify(Value and "▶️ Enable Auto Goku" or "⏹️ Disable Auto Goku",
                "Auto find + click", 3)
        end
    })
    GokuActionCard:Toggle({
        Title = "✈️ Auto TP Nearest NPC",
        Value = false,
        Callback = function(Value)
            _G.AutoGokuTP = Value
            _G.SeaNotify(Value and "▶️ Enable Auto TP" or "⏹️ Disable Auto TP",
                "TP to nearest NPC", 3)
        end
    })
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                local npcs = ScanGokuNPCs()
                RenderGokuCurrent(npcs)
                if _G.AutoGokuTP and #npcs > 0 then
                    local npc = npcs[1]
                    if npc.Model and npc.Model.Parent then
                        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                        if hrp then
                            hrp.CFrame = CFrame.new(npc.Position + Vector3.new(0, 5, 0))
                        end
                    end
                end
                if _G.AutoGokuFind and #npcs > 0 then
                    for _, npc in ipairs(npcs) do
                        if npc.HasPrompt then
                            ClickGokuNPC(npc)
                            task.wait(1)
                            break
                        end
                    end
                end
            end)
        end
    end)
    local TabTP = S2 and Tab3 or Window:CreateTab("Teleport", false, false)
    local TPPage = TabTP:CreatePage(S2 and "Teleport" or "Teleport Sea 1")
    local IslandCard = TPPage:CreateSection(S2 and "🏝️ Sea 2 Islands" or "🏝️ Sea 1 Islands", "Left")
    local SeaCard = Sec(TPPage, "🌊 Sea Travel", "Right", not S2)
    local TPInfoCard = TPPage:CreateSection("📊 Information", "Right")
    local IslandCache = {}
    local IslandList = {}
    local SelectedIsland = nil
    local TPInfoPara = TPInfoCard:Paragraph({Title = S2 and "Sea 2" or "Sea 1", Content = "Loading..."})
    local SeaInfoPara = SeaCard:Paragraph({Title = "Sea", Content = "Loading..."})
    local function ScanIslands()
        IslandCache = {}
        IslandList = {}
        local islandFolder = workspace:FindFirstChild("island")
        if not islandFolder then return end
        local orderMap = {}
        local gates = workspace:FindFirstChild("Gates")
        local tpPart = gates and gates:FindFirstChild("TeleportPart")
        if tpPart then
            for i, part in ipairs(tpPart:GetChildren()) do
                if part:IsA("BasePart") then orderMap[part.Name] = i end
            end
        end
        local tempList = {}
        for _, obj in ipairs(islandFolder:GetChildren()) do
            if obj:IsA("Model") then
                local hrp = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart
                    or obj:FindFirstChildWhichIsA("BasePart")
                IslandCache[obj.Name] = {
                    model = obj,
                    pos = hrp and hrp.Position or Vector3.zero
                }
                table.insert(tempList, obj.Name)
            end
        end
        table.sort(tempList, function(a, b)
            local ia, ib = orderMap[a], orderMap[b]
            if ia and ib then return ia < ib end
            if ia and not ib then return true end
            if not ia and ib then return false end
            return a < b
        end)
        IslandList = tempList
    end
    ScanIslands()
    IslandCard:Dropdown({
        Title = S2 and "🏝️ Select Sea 2 Island" or "🏝️ Select Sea 1 Island",
        Options = IslandList,
        Multi = false,
        Callback = function(Value)
            SelectedIsland = Value
            local data = IslandCache[Value]
            if data then
                local char = LocalPlayer.Character
                local myHrp = char and char:FindFirstChild("HumanoidRootPart")
                local dist = myHrp and string.format("%.0f studs", (myHrp.Position - data.pos).Magnitude) or "?"
                TPInfoPara:SetTitle("Island: " .. Value)
                TPInfoPara:SetContent(string.format("📌 %.0f, %.0f, %.0f\n📏 %s",
                    data.pos.X, data.pos.Y, data.pos.Z, dist))
            end
        end
    })
    IslandCard:Button({
        Title = "✈️ Teleport To Island",
        Callback = function()
            if not SelectedIsland then
                _G.SeaNotify("❌ No island selected", "Choose an island first!", 3)
                return
            end
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then
                _G.SeaNotify("❌ No character", "Character not loaded", 3)
                return
            end
            local gates = workspace:FindFirstChild("Gates")
            local tpPart = gates and gates:FindFirstChild("TeleportPart")
            local target = tpPart and tpPart:FindFirstChild(SelectedIsland)
            if target then
                hrp.CFrame = CFrame.new(target.Position + Vector3.new(0, 5, 0))
                _G.SeaNotify("✈️ Activated", SelectedIsland .. " (TeleportPart)", 3)
            else
                local data = IslandCache[SelectedIsland]
                if data and data.pos then
                    hrp.CFrame = CFrame.new(data.pos + Vector3.new(0, 5, 0))
                    _G.SeaNotify("✈️ Activated", SelectedIsland .. " (Model pos)", 3)
                else
                    _G.SeaNotify("❌ Not found", SelectedIsland, 3)
                end
            end
        end
    })
    SeaCard:Button({
        Title = "🌊 Go To Sea 2 (2SeaSoon)",
        Callback = function()
            local seaNPC = workspace:FindFirstChild("2SeaSoon")
            if not seaNPC then
                _G.SeaNotify("❌ NPC Sea 2 not found", "workspace.2SeaSoon missing", 3)
                return
            end
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local npcHrp = seaNPC:FindFirstChild("HumanoidRootPart")
                or seaNPC:FindFirstChildWhichIsA("BasePart")
            if npcHrp then
                hrp.CFrame = CFrame.new(npcHrp.Position + Vector3.new(0, 5, 0))
                _G.SeaNotify("🌊 Arrived at NPC Sea 2", "Waiting for Sea change...", 5)
                task.wait(0.5)
                local prompt = seaNPC:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then
                    pcall(function() fireproximityprompt(prompt) end)
                end
            end
        end
    })
    local ConfigTab = Window:CreateTab("Config", false, false)
    MySaveManager:BuildConfigTab(ConfigTab)
    task.spawn(function()
        task.wait(1)
        MySaveManager:LoadAutoloadConfig()
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                local Text = {}
                for Name, MobName in pairs(SpawnList) do
                    local Spawned = false
                    local Names = {MobName}
                    if MobName == "Devil Boat" then table.insert(Names, "DevilBoat") end
                    for _, n in ipairs(Names) do
                        if workspace.Mob and workspace.Mob:FindFirstChild(n) then
                            Spawned = true; break
                        end
                    end
                    table.insert(Text, Name .. ": " .. (Spawned and "✅" or "❌"))
                end
                Spawn_Status:SetContent(table.concat(Text, "\n"))
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if _G.Select_Method == "Behind" then
                    MethodFarm = CFrame.new(0, 0, _G.Distance_Farm)
                elseif _G.Select_Method == "Front" then
                    MethodFarm = CFrame.new(0, 0, -_G.Distance_Farm) * CFrame.Angles(0, math.rad(180), 0)
                elseif _G.Select_Method == "Below" then
                    MethodFarm = CFrame.new(0, -_G.Distance_Farm, 0) * CFrame.Angles(math.rad(90), 0, 0)
                else
                    MethodFarm = CFrame.new(0, _G.Distance_Farm, 0) * CFrame.Angles(math.rad(-90), 0, 0)
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                if not _G.Auto_RandomChest_Moon then return end
                local moonStone = tonumber(LocalPlayer:GetAttribute("MoonStone")) or 0
                local selectVal = _G.Select_Random_Moon or "x5"
                local costMap = {["x5"] = 25, ["x10"] = 50, ["x15"] = 75}
                local cost = costMap[selectVal] or 25
                if moonStone >= cost then
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "EventMoon", selectVal)
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                if not _G.Auto_RandomChest then return end
                local selectVal = _G.Select_Random or "x5"
                local event = ReplicatedStorage.Modules.NetworkFramework.NetworkEvent
                event:FireServer("fire", nil, "RandomItem", selectVal)
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            xpcall(function()
                if _G.Auto_SellItem and type(_G.Select_SellItem) == "table" then
                    for ItemName, Selected in pairs(_G.Select_SellItem) do
                        local Data = Economy and Economy[ItemName]
                        if Selected and Data and GetItemAmount(ItemName) >= Data.amount then
                            ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                                "fire", nil, "Economy", ItemName
                            )
                        end
                    end
                end
            end, function() end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if _G.Auto_Haki then
                    if LocalPlayer.Character and not LocalPlayer.Character:FindFirstChild("HakiFolder") then
                        ReplicatedStorage.Remotes.Action:FireServer("Misc", "buso")
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.1) do
            local hasAuto = _G.Auto_Farm_Level or _G.Auto_Farm_Material or _G.Auto_FarmBoss
                or _G.Auto_FarmBoss_Automatically or _G.Auto_Duck or _G.Auto_DuckAutomatically
                or _G.Auto_Piccolo or _G.Auto_DevilBoat or _G.Auto_CraftWeapon or _G.Auto_Farm_Set
                or _G.Auto_Raid or _G.Auto_BaconThief or _G.Auto_Dungeon or _G.AutoRaidRunning
                or _G.Auto_Kraken or _G.AutoRaidDragon or _G.AutoRaidLava
            if hasAuto and _G.CanAutoSkill == true then
                pcall(function() AutoSkill() end)
            end
        end
    end)
    local function AntiLaunchFix(hrp)
        if not hrp or not hrp.Parent then return end
        local target = _G.CurrentFarmTarget
        if not target or not target.Parent then return end
        if not target:FindFirstChild("HumanoidRootPart") then return end
        local tHrp = target.HumanoidRootPart
        if not tHrp or not tHrp.Parent then return end
        local dist = (hrp.Position - tHrp.Position).Magnitude
        if dist > 80 then
            local height = _G.BACON_AIM_HEIGHT or _G.LAVA_AIM_HEIGHT or 25
            local mF = CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-90), 0, 0)
            hrp.CFrame = tHrp.CFrame * mF
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            tHrp.CFrame = CFrame.new(tHrp.Position.X, tHrp.Position.Y - 50, tHrp.Position.Z)
            tHrp.AssemblyLinearVelocity = Vector3.new(
                tHrp.AssemblyLinearVelocity.X, 0, tHrp.AssemblyLinearVelocity.Z
            )
            tHrp.AssemblyAngularVelocity = Vector3.zero
        else
            tHrp.AssemblyLinearVelocity = Vector3.new(
                tHrp.AssemblyLinearVelocity.X, 0, tHrp.AssemblyLinearVelocity.Z
            )
        end
    end

    task.spawn(function()
    local QTE_KEY_MAP = {
        A=Enum.KeyCode.A, B=Enum.KeyCode.B, C=Enum.KeyCode.C, D=Enum.KeyCode.D,
        E=Enum.KeyCode.E, F=Enum.KeyCode.F, G=Enum.KeyCode.G, H=Enum.KeyCode.H,
        I=Enum.KeyCode.I, J=Enum.KeyCode.J, K=Enum.KeyCode.K, L=Enum.KeyCode.L,
        M=Enum.KeyCode.M, N=Enum.KeyCode.N, O=Enum.KeyCode.O, P=Enum.KeyCode.P,
        Q=Enum.KeyCode.Q, R=Enum.KeyCode.R, S=Enum.KeyCode.S, T=Enum.KeyCode.T,
        U=Enum.KeyCode.U, V=Enum.KeyCode.V, W=Enum.KeyCode.W, X=Enum.KeyCode.X,
        Y=Enum.KeyCode.Y, Z=Enum.KeyCode.Z,
        ["1"]=Enum.KeyCode.One, ["2"]=Enum.KeyCode.Two, ["3"]=Enum.KeyCode.Three,
        ["4"]=Enum.KeyCode.Four, ["5"]=Enum.KeyCode.Five,
        Space=Enum.KeyCode.Space,
    }
    local QTE_STUCK_TIMEOUT = 0.55
    local QTE_LastKey = nil
    local QTE_LastKeyTime = 0
    local QTE_WasOpen = false
    local function QTE_PressKey(keyCode, btn)
        pcall(function()
            if VirtualInputManager then
                VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
                task.wait(0.02)
                VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
            end
            if btn and btn:IsA("GuiButton") then
                if firesignal then
                    firesignal(btn.MouseButton1Click)
                elseif firetouchinterest then
                    local vp = btn.AbsolutePosition
                    local vs = btn.AbsoluteSize
                    local center = vp + vs / 2
                    firetouchinterest(btn, center, 0)
                    task.wait(0.05)
                    firetouchinterest(btn, center, 1)
                else
                    btn:Activate()
                end
            end
        end)
    end
        while task.wait(0.02) do
            pcall(function()
                local battle = LocalPlayer.PlayerGui:FindFirstChild("Battle")
                local isOpen = battle and battle:IsA("ScreenGui") and battle.Enabled
                if isOpen then
                    if not QTE_WasOpen then
                        QTE_WasOpen = true
                        QTE_LastKey = nil
                    end
                    local btn = battle:FindFirstChild("Button")
                    local tl = btn and btn:FindFirstChild("TextLabel")
                    local txt = tl and tl.Text
                    if txt and txt ~= "" then
                        local keyCode = QTE_KEY_MAP[txt] or QTE_KEY_MAP[txt:upper()]
                        if keyCode then
                            local now = os.clock()
                            if txt ~= QTE_LastKey then
                                QTE_PressKey(keyCode, btn)
                                QTE_LastKey = txt
                                QTE_LastKeyTime = now
                            elseif now - QTE_LastKeyTime >= QTE_STUCK_TIMEOUT then
                                QTE_PressKey(keyCode, btn)
                                QTE_LastKeyTime = now
                            end
                        else
                            QTE_LastKey = txt
                        end
                    else
                        QTE_LastKey = nil
                    end
                else
                    if QTE_WasOpen then QTE_WasOpen = false end
                    QTE_LastKey = nil
                end
            end)
        end
    end)
    task.spawn(function()
        local lastUseTime = {}
        local lastInfoUpdate = 0
        local POTION_TIME_MAP = {
            ["X2 EXP 15min."] = "x2ExpTime",
            ["X2 Diamond 15min."] = "x2DiamondTime",
            ["X2 Lucky 15min."] = "x2LuckTime",
            ["X2 Rebirth 15min."] = "x2RebirthTime",
            ["X2 Item 15min."] = "x2ItemTime",
        }
        while task.wait(0.3) do
            pcall(function()
                local now = tick()
                if now - lastInfoUpdate >= 0.5 then
                    lastInfoUpdate = now
                    local Inv = GetInventory()
                    local lines = {}
                    for _, potionName in ipairs(X2List) do
                        local have = (Inv[potionName] and Inv[potionName].amount) or 0
                        local attrName = POTION_TIME_MAP[potionName]
                        local timeLeft = 0
                        if attrName then
                            timeLeft = tonumber(LocalPlayer:GetAttribute(attrName)) or 0
                        end
                        local statusText = ""
                        if timeLeft > 0 then
                            local m = math.floor(timeLeft / 60)
                            local s = timeLeft % 60
                            statusText = string.format(" [%02d:%02d]", m, s)
                        else
                            statusText = " [Hết]"
                        end
                        local icon = have > 0 and "✅" or "❌"
                        local selectedMark = ""
                        if _G.Select_Potion and table.find(_G.Select_Potion, potionName) then
                            selectedMark = " ⭐"
                        end
                        table.insert(lines, string.format("%s %s: %d%s%s",
                            icon, potionName, have, statusText, selectedMark))
                    end
                    if PotionInfoPara then
                        PotionInfoPara:SetTitle("🍦 X2 Potions (⭐ = selected)")
                        PotionInfoPara:SetContent(table.concat(lines, "\n"))
                    end
                end
                if not _G.Auto_Use_Potion then return end
                if type(_G.Select_Potion) ~= "table" or #_G.Select_Potion == 0 then return end
                local remote = ReplicatedStorage:FindFirstChild("Remotes")
                remote = remote and remote:FindFirstChild("Inventory")
                if not remote then return end
                local Inv = GetInventory()
                for _, potionName in ipairs(_G.Select_Potion) do
                    local attrName = POTION_TIME_MAP[potionName]
                    if attrName then
                        local timeLeft = tonumber(LocalPlayer:GetAttribute(attrName)) or 0
                        if timeLeft <= 0 then
                            local last = lastUseTime[potionName] or 0
                            if tick() - last >= 2 then
                                local have = (Inv[potionName] and Inv[potionName].amount) or 0
                                if have > 0 then
                                    lastUseTime[potionName] = tick()
                                    pcall(function() remote:FireServer(potionName) end)
                                end
                            end
                        end
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(1) do
            pcall(function()
                if not _G.Auto_Equip_Accessory or not AccessoryModule then return end
                local Inventory = HttpService:JSONDecode(LocalPlayer:GetAttribute("Inventory") or "{}")
                local Equipped = HttpService:JSONDecode(LocalPlayer:GetAttribute("UseAccessory") or "{}")
                local Best = {}
                for Name in pairs(Inventory) do
                    local Info = AccessoryModule[Name]
                    if Info then
                        local Score = 0
                        for _, Value in pairs(Info) do
                            if type(Value) == "number" then Score = Score + Value end
                        end
                        if not Best[Info.Type] or Score > Best[Info.Type].Score then
                            Best[Info.Type] = {Name = Name, Score = Score}
                        end
                    end
                end
                for Type, Data in pairs(Best) do
                    local EquippedName
                    for Name, Info in pairs(Equipped) do
                        if Info.Type == Type then EquippedName = Name; break end
                    end
                    if EquippedName ~= Data.Name then
                        ReplicatedStorage.Remotes.Inventory:FireServer(Data.Name)
                        task.wait(0.5)
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if _G.Auto_Rebirth then
                    if LocalPlayer.PlayerGui.HUD.Main.Frame_Display.LevelText.Text:lower():find("max") then
                        ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Rebirth")
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            if _G.Auto_Guarantee_Moon and PointItemMoon then
                local Point = tonumber(LocalPlayer:GetAttribute("MoonPoint")) or 0
                local Price = PointItemMoon[_G.Select_Guarantee_Moon] or 0
                if _G.Select_Guarantee_Moon and Point >= Price then
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                        "fire", nil, "BuyGaranteeEventMoon", _G.Select_Guarantee_Moon
                    )
                end
            end
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                if not _G.Auto_Guarantee then return end
                if not _G.Select_Guarantee or _G.Select_Guarantee == "" then return end
                local pointItem = tonumber(LocalPlayer:GetAttribute("PointItem")) or 0
                local itemName = _G.Select_Guarantee
                if type(itemName) == "table" then
                    for _, v in pairs(itemName) do
                        if type(v) == "string" then itemName = v break end
                    end
                end
                if type(itemName) ~= "string" then return end
                itemName = itemName:match("^(.-) /") or itemName
                itemName = itemName:gsub("^%s+", ""):gsub("%s+$", "")
                local price = PointItemM[itemName] or 0
                if price > 0 and pointItem >= price then
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                        "fire", nil, "BuyGaranteeRandomItem", itemName
                    )
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                local ptAttr = LocalPlayer:GetAttribute("DungeonPoint") or 0
                ShopDunInfoPara:SetTitle("DungeonPoint: " .. tostring(ptAttr))
                local items = GetAllShopDunItems()
                if #items > 0 then
                    UpdateDunDropdown(items)
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.3) do
            if _G.AutoBuyDunRunning and _G.AutoBuyDunItem then
                pcall(function()
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                        "fire", nil, "BuyDungeonShop", _G.AutoBuyDunItem
                    )
                    task.wait(0.2)
                end)
            end
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                if not hud or not hud:FindFirstChild("Main") then return end
                local shop = hud.Main:FindFirstChild("Frame_ShopRaid")
                if not shop then return end
                local rpLbl = shop:FindFirstChild("RaidPoint")
                local resetLbl = shop:FindFirstChild("Reset")
                if rpLbl and resetLbl then
                    ShopInfoPara:SetTitle(rpLbl.Text)
                    ShopInfoPara:SetContent(resetLbl.Text)
                end
                local sf = shop:FindFirstChild("ScrollingFrame")
                if sf then
                    local items = {}
                    for _, item in pairs(sf:GetChildren()) do
                        if item:IsA("Frame") then
                            local label = item:FindFirstChild("Label")
                            if label and label.Text and label.Text ~= "" and label.Text ~= "Item" then
                                table.insert(items, label.Text)
                            end
                        end
                    end
                    if #items > 0 then
                        table.sort(items)
                        UpdateShopDropdown(items)
                    end
                end
            end)
        end
    end)
    task.spawn(function()
    while task.wait(0.5) do
        pcall(function()
            local Inv = GetInventory()
            local portalGun = (Inv["Portal Gun"] and Inv["Portal Gun"].amount) or 0
            local selectedBoss = _G.AutoRaidWho
            local needPerRaid = 1
            if selectedBoss and RaidBossData[selectedBoss] then
                needPerRaid = RaidBossData[selectedBoss].PortalCost or 1
            end
            local canRun = math.floor(portalGun / needPerRaid)
            PortalGunPara:SetTitle("🔫 Portal Gun: " .. FormatNumber(portalGun))
            if selectedBoss then
                PortalGunPara:SetContent(string.format(
                    "🎯 %s — %d/raid session\n✅ Can raid: %d times",
                    selectedBoss, needPerRaid, canRun
                ))
            else
                PortalGunPara:SetContent(string.format(
                    "No boss selected\n✅ Raids available: %d times (1 per raid)",
                    portalGun
                ))
            end
        end)
    end
end)
task.spawn(function()
_G.LVL_NoDmgTime    = 4
_G.LVL_NoMobTimeout = 5
_G.LVL_NoSkillTimeout = 15
_G.LVL_MaxY         = 300
_G.LVL_MinY         = -80
_G.LVL_MaxDist      = 2000
_G.LVL_Skip         = {}
local function LVL_Valid(mob, myHrp)
    if not mob or not mob.Parent then return false end
    local hrp, hum = mob:FindFirstChild("HumanoidRootPart"), mob:FindFirstChild("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false end
    local y = hrp.Position.Y
    if y > _G.LVL_MaxY or y < _G.LVL_MinY then return false end
    if myHrp and (myHrp.Position - hrp.Position).Magnitude > _G.LVL_MaxDist then return false end
    return true
end
local function LVL_PickMob(monster, myHrp)
    local best, bestD = nil, math.huge
    for _, v in pairs(workspace.Mob:GetChildren()) do
        if v:IsA("Model") and v.Name == monster
            and not _G.LVL_Skip[v] and LVL_Valid(v, myHrp) then
            local d = (myHrp.Position - v.HumanoidRootPart.Position).Magnitude
            if d < bestD then bestD = d; best = v end
        end
    end
    return best
end
local function LVL_GotoNPC(npcModel, myHrp)
    local npc = npcModel and npcModel:FindFirstChild("HumanoidRootPart")
    if not npc or not myHrp then return end
    myHrp.CFrame = CFrame.new(npc.Position + Vector3.new(0, 3, 0))
    myHrp.AssemblyLinearVelocity = Vector3.zero
    myHrp.AssemblyAngularVelocity = Vector3.zero
    task.wait(0.4)
    local p = npc:FindFirstChildOfClass("ProximityPrompt")
    if p then
        pcall(function() fireproximityprompt(p, p.HoldDuration + 0.1) end)
        task.wait(0.2)
        pcall(function() fireproximityprompt(p, p.HoldDuration + 0.1) end)
    end
end
    local target, hpMark, hpTime, lastQuest = nil, 0, 0, nil
    local lastMobSeen = tick()
    local lastSkillTick = 0
    while task.wait() do
        xpcall(function()
            if not _G.Auto_Farm_Level then
                _G.CanAutoSkill = false
                target = nil
                _G.LVL_Skip = {}
                lastMobSeen = tick()
                lastSkillTick = 0
                return
            end
            local level = tonumber(LocalPlayer:GetAttribute("Level")) or 1
            local quest = GetQuest_Level(level)
            if not quest then return end
            if lastQuest ~= quest.Monster then
                lastQuest = quest.Monster
                _G.LVL_Skip = {}
                target = nil
                lastMobSeen = tick()
                lastSkillTick = 0
            end
            local Frame = GetQuestFrame()
            local Text = Frame.Title.Text or ""
            local char = LocalPlayer.Character
            local myHrp = char and char:FindFirstChild("HumanoidRootPart")
            if not myHrp then return end
            local showingQuest = Frame.Visible and string.find(Text, quest.Monster) ~= nil
            local hasNewerQuest = false
            for _, q in ipairs(Quest_List) do
                if q.Level > quest.Level and level >= q.Level then
                    hasNewerQuest = true
                    break
                end
            end
            if not showingQuest or hasNewerQuest then
                if Frame.Visible and not showingQuest then
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
                    task.wait(0.3)
                end
                _G.CanAutoSkill = false
                target = nil
                lastMobSeen = tick()
                lastSkillTick = 0
                if not Frame.Visible then
                    LVL_GotoNPC(quest.Quest, myHrp)
                end
                return
            end
            local curSkill = _G.LastSkillTime or 0
            if lastSkillTick == 0 then lastSkillTick = curSkill end
            if curSkill > lastSkillTick then
                lastSkillTick = curSkill
            elseif lastSkillTick > 0 and curSkill - lastSkillTick >= _G.LVL_NoSkillTimeout then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
                _G.CanAutoSkill = false
                target = nil
                _G.LVL_Skip = {}
                lastMobSeen = tick()
                lastSkillTick = 0
                task.wait(0.5)
                return
            end
            local anyMobExists = false
            for _, v in pairs(workspace.Mob:GetChildren()) do
                if v:IsA("Model") and v.Name == quest.Monster then
                    local hum = v:FindFirstChild("Humanoid")
                    if hum and hum.Health > 0 then
                        anyMobExists = true
                        break
                    end
                end
            end
            if anyMobExists then
                lastMobSeen = tick()
            elseif tick() - lastMobSeen >= _G.LVL_NoMobTimeout then
                ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
                _G.CanAutoSkill = false
                target = nil
                _G.LVL_Skip = {}
                lastMobSeen = tick()
                lastSkillTick = 0
                task.wait(0.5)
                return
            end
            if target and not LVL_Valid(target, myHrp) then target = nil end
            if not target then
                target = LVL_PickMob(quest.Monster, myHrp)
                if target then
                    hpMark = target.Humanoid.Health
                    hpTime = tick()
                else
                    _G.CanAutoSkill = false
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
            end
            local hum, tHrp = target.Humanoid, target.HumanoidRootPart
            if hum.Health < hpMark then
                hpMark = hum.Health
                hpTime = tick()
            elseif tick() - hpTime >= _G.LVL_NoDmgTime then
                _G.LVL_Skip[target] = true
                target = nil
                _G.CanAutoSkill = false
                return
            end
            hum.WalkSpeed = 0
            hum.JumpPower = 0
            _G.CurrentFarmTarget = target
            _G.CanAutoSkill = true
            EquipWeapon()
            AutoSkill()
            Attack()
            Teleport(tHrp.CFrame * MethodFarm)
            local afterSkill = _G.LastSkillTime or 0
            if afterSkill > lastSkillTick then lastSkillTick = afterSkill end
        end, function() end)
    end
end)
    task.spawn(function()
        local lastMaterialLog = 0
        local lastTargetLog = 0
        local lastSpawnTPTime = 0
        local SPAWN_TP_COOLDOWN = 2
        local lastSpawnTPName = nil
        while task.wait() do
            xpcall(function()
                if not _G.Auto_Farm_Material then
                    lastTargetKey = nil
                    _G.CanAutoSkill = false
                    return
                end
                if type(_G.Select_Material) ~= "table" or #_G.Select_Material == 0 then
                    if tick() - lastMaterialLog > 5 then lastMaterialLog = tick() end
                    return
                end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChild("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then return end
                local mobFolder = workspace:FindFirstChild("Mob") or workspace:FindFirstChild("Mobs")
                if not mobFolder then
                    if tick() - lastTargetLog > 5 then lastTargetLog = tick() end
                    return
                end
                local Target = nil
                local TargetName = nil
                local minDist = math.huge
                for _, Material in ipairs(_G.Select_Material) do
                    local MobNames = ItemDrop[Material]
                    if MobNames then
                        for _, MobName in ipairs(MobNames) do
                            for _, Mob in ipairs(mobFolder:GetChildren()) do
                                if Mob:IsA("Model") and Mob.Name == MobName
                                    and Mob:FindFirstChild("Humanoid")
                                    and Mob:FindFirstChild("HumanoidRootPart")
                                    and Mob.Humanoid.Health > 0 then
                                    local dist = (hrp.Position - Mob.HumanoidRootPart.Position).Magnitude
                                    if dist < minDist then
                                        minDist = dist
                                        Target = Mob
                                        TargetName = MobName
                                    end
                                end
                            end
                        end
                    end
                end
                if not Target then
                    _G.CanAutoSkill = false
                    if tick() - lastSpawnTPTime >= SPAWN_TP_COOLDOWN then
                        local firstMaterial = _G.Select_Material[1]
                        local MobNames = ItemDrop[firstMaterial]
                        if MobNames and #MobNames > 0 then
                            local spawnName = MobNames[1]
                            local itemdrops = workspace:FindFirstChild("Itemdrops")
                            local spawnPart = itemdrops and itemdrops:FindFirstChild(spawnName)
                            if spawnPart then
                                local spawnPos = spawnPart:GetPivot().Position
                                hrp.CFrame = CFrame.new(spawnPos + Vector3.new(0, 10, 0))
                                hrp.AssemblyLinearVelocity = Vector3.zero
                                hrp.AssemblyAngularVelocity = Vector3.zero
                                lastSpawnTPTime = tick()
                                if lastSpawnTPName ~= spawnName then lastSpawnTPName = spawnName end
                                task.wait(0.5)
                            end
                        end
                    end
                    if tick() - lastTargetLog > 5 then lastTargetLog = tick() end
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
                local tHrp = Target.HumanoidRootPart
                if not tHrp then return end
                _G.CurrentFarmTarget = Target
                lastSpawnTPName = nil
                Target.Humanoid.WalkSpeed = 0
                Target.Humanoid.JumpPower = 0
                _G.CanAutoSkill = true
                EquipWeapon()
                AutoSkill()
                Attack()
                Teleport(tHrp.CFrame * MethodFarm)
            end, function(err)
                warn("[AutoFarm] Error:", err)
            end)
        end
    end)
    task.spawn(function()
        local lastSummonTime = 0
        local summonCooldown = 1.5
        while task.wait() do
            xpcall(function()
                if not _G.Auto_FarmBoss then return end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChild("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then
                    _G.CanAutoSkill = false
                    return
                end
                local Boss = nil
                for _, v in pairs(workspace.Boss:GetChildren()) do
                    if table.find(Bosses, v.Name)
                        and v:FindFirstChild("Humanoid")
                        and v:FindFirstChild("HumanoidRootPart")
                        and v.Humanoid.Health > 0 then
                        Boss = v
                        break
                    end
                end
                if Boss then
                    _G.CurrentFarmTarget = Boss
                    _G.CanAutoSkill = true
                    lastSummonTime = 0
                    Boss.Humanoid.WalkSpeed = 0
                    Boss.Humanoid.JumpPower = 0
                    local tHrp = Boss.HumanoidRootPart
                    EquipWeapon()
                    AutoSkill()
                    Attack()
                    Teleport(tHrp.CFrame * MethodFarm)
                    return
                end
                _G.CanAutoSkill = false
                lastBossKey = nil
                local now = tick()
                if now - lastSummonTime < summonCooldown then return end
                local orbBoss = GetItemAmount("Orb Boss")
                if orbBoss >= 1 and _G.Select_Boss then
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                        "fire", nil, "SummonBoss", _G.Select_Boss
                    )
                    lastSummonTime = now
                    return
                end
                _G.Auto_FarmBoss = false
                _G.SeaNotify("❌ Out of Orb Boss", "Auto Farm Boss (Full) disabled!", 5)
            end, function(err)
                warn("[AutoFarmBoss] Error:", err)
            end)
        end
    end)
    task.spawn(function()
        local lastTargetKey = nil
        local lastSummonTime = 0
        local SUMMON_COOLDOWN = 2
        while task.wait() do
            xpcall(function()
                if not _G.AutoBossAll then
                    _G.CanAutoSkill = false
                    lastTargetKey = nil
                    return
                end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChild("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then
                    _G.CanAutoSkill = false
                    return
                end
                local mobFolder = workspace:FindFirstChild("Mob") or workspace:FindFirstChild("Mobs")
                if not mobFolder then return end
                local BossNames = {"Piccolo", "Kraken", "Devil Boat", "DevilBoat", "Bacon Thief"}
                local Target = nil
                local TargetName = nil
                for _, bossName in ipairs(BossNames) do
                    for _, mob in ipairs(mobFolder:GetChildren()) do
                        if mob:IsA("Model") and mob.Name == bossName
                            and mob:FindFirstChild("Humanoid")
                            and mob:FindFirstChild("HumanoidRootPart")
                            and mob.Humanoid.Health > 0 then
                            Target = mob
                            TargetName = bossName
                            break
                        end
                    end
                    if Target then break end
                end
                if not Target then
                    _G.CanAutoSkill = false
                    lastTargetKey = nil
                    return
                end
                local tHrp = Target:FindFirstChild("HumanoidRootPart")
                if not tHrp then return end
                _G.CurrentFarmTarget = Target
                local targetKey = TargetName .. "|" .. tostring(Target)
                if targetKey ~= lastTargetKey then
                    lastTargetKey = targetKey
                end
                Target.Humanoid.WalkSpeed = 0
                Target.Humanoid.JumpPower = 0
                _G.CanAutoSkill = true
                EquipWeapon()
                AutoSkill()
                Attack()
                Teleport(tHrp.CFrame * MethodFarm)
                if TargetName == "Bacon Thief" then
                    task.spawn(function()
                        local startTime = tick()
                        while tick() - startTime < 10 do
                            task.wait(0.5)
                            if not Target.Parent or not Target:FindFirstChild("Humanoid")
                                or Target.Humanoid.Health <= 0 then
                                break
                            end
                        end
                        task.wait(1)
                        local mobSpawnGroup = workspace:FindFirstChild("MobSpawnGroup")
                        if mobSpawnGroup then
                            local char = LocalPlayer.Character
                            local hrp = char and char:FindFirstChild("HumanoidRootPart")
                            if hrp then
                                local nearestChest = nil
                                local minDist = math.huge
                                for _, spawn in ipairs(mobSpawnGroup:GetChildren()) do
                                    local chestRef = spawn:FindFirstChild("ChestRef", true)
                                    if chestRef then
                                        local dist = (hrp.Position - chestRef.Position).Magnitude
                                        if dist < minDist then
                                            minDist = dist
                                            nearestChest = chestRef
                                        end
                                    end
                                end
                                if nearestChest then
                                    local prompt = nearestChest:FindFirstChildWhichIsA("ProximityPrompt", true)
                                    if prompt and prompt.ActionText == "Open" then
                                        hrp.CFrame = CFrame.new(nearestChest.Position + Vector3.new(0, 3, 0))
                                        hrp.AssemblyLinearVelocity = Vector3.zero
                                        hrp.AssemblyAngularVelocity = Vector3.zero
                                        task.wait(0.3)
                                        pcall(function() fireproximityprompt(prompt) end)
                                        task.wait(0.5)
                                    end
                                end
                            end
                        end
                    end)
                end
            end, function(err)
                warn("[BossAll] Error:", err)
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            if _G.Auto_Piccolo then
                pcall(function()
                    if workspace.Mob:FindFirstChild("Piccolo") then
                        for _, v in pairs(workspace.Mob:GetChildren()) do
                            if v:IsA("Model") and v.Name == "Piccolo"
                                and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                                v.Humanoid.WalkSpeed = 0
                                v.Humanoid.JumpPower = 0
                                _G.CurrentFarmTarget = v
                                _G.CanAutoSkill = true
                                repeat
                                    task.wait()
                                    EquipWeapon()
                                    AutoSkill()
                                    Attack()
                                    Teleport(v.HumanoidRootPart.CFrame * MethodFarm)
                                until not _G.Auto_Piccolo or not v.Parent or v.Humanoid.Health <= 0
                                _G.CanAutoSkill = false
                            end
                        end
                    else
                        _G.CanAutoSkill = false
                    end
                end)
            end
        end
    end)
    task.spawn(function()
        local lastSummonTime = 0
        local summonCooldown = 2.5
        while task.wait() do
            xpcall(function()
                if not _G.Auto_DuckAutomatically then return end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChild("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then
                    _G.CanAutoSkill = false
                    return
                end
                local Duck = nil
                for _, v in pairs(workspace.Mob:GetChildren()) do
                    if v:IsA("Model") and v.Name == "Duck Monster"
                        and v:FindFirstChild("Humanoid")
                        and v:FindFirstChild("HumanoidRootPart")
                        and v.Humanoid.Health > 0 then
                        Duck = v
                        break
                    end
                end
                if Duck then
                    _G.CurrentFarmTarget = Duck
                    _G.CanAutoSkill = true
                    lastSummonTime = 0
                    Duck.Humanoid.WalkSpeed = 0
                    Duck.Humanoid.JumpPower = 0
                    local tHrp = Duck.HumanoidRootPart
                    EquipWeapon()
                    AutoSkill()
                    Attack()
                    Teleport(tHrp.CFrame * MethodFarm)
                    return
                end
                _G.CanAutoSkill = false
                lastDuckKey = nil
                local now = tick()
                if now - lastSummonTime < summonCooldown then return end
                local DuckItems = {"Duck","Duck2","Duck3","Duck4","Duck5","Duck6","Duck7"}
                local missingItems = {}
                local HaveAll = true
                for _, Item in ipairs(DuckItems) do
                    if GetItemAmount(Item) <= 0 then
                        HaveAll = false
                        table.insert(missingItems, Item)
                    end
                end
                if HaveAll then
                    local npcPrompt = workspace:FindFirstChild("NpcPrompt")
                    local duckNPC = npcPrompt and npcPrompt:FindFirstChild("DuckMonster")
                    if duckNPC then
                        local npcHrp = duckNPC:FindFirstChild("HumanoidRootPart")
                            or duckNPC:FindFirstChildWhichIsA("BasePart")
                        if npcHrp then
                            hrp.CFrame = npcHrp.CFrame * CFrame.new(0, 5, 0)
                            task.wait(0.3)
                            local prompt = npcHrp:FindFirstChildOfClass("ProximityPrompt")
                            if prompt then
                                pcall(function() fireproximityprompt(prompt) end)
                                lastSummonTime = now
                            end
                        end
                    end
                    return
                end
                _G.Auto_DuckAutomatically = false
                _G.SeaNotify("❌ Missing Duck Items", table.concat(missingItems, ", "), 6)
            end, function(err)
                warn("[AutoDuckFull] Error:", err)
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            if _G.Auto_DevilBoat then
                pcall(function()
                    _G.CanAutoSkill = false
                    for _, v in pairs(workspace.Mob:GetChildren()) do
                        if v:IsA("Model")
                            and (v.Name == "Devil Boat" or v.Name == "DevilBoat")
                            and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                            _G.CurrentFarmTarget = v
                            v.Humanoid.WalkSpeed = 0
                            v.Humanoid.JumpPower = 0
                            _G.CanAutoSkill = true
                            repeat
                                task.wait()
                                EquipWeapon()
                                AutoSkill()
                                Attack()
                                Teleport(v.HumanoidRootPart.CFrame * MethodFarm)
                            until not _G.Auto_DevilBoat or not v.Parent or v.Humanoid.Health <= 0
                            _G.CanAutoSkill = false
                            break
                        end
                    end
                end)
            end
        end
    end)
    task.spawn(function()
        local lastTargetKey = nil
        local jitterSeed = 0
        local KRAKEN_HEIGHT = 25
        while task.wait() do
            xpcall(function()
                if not _G.Auto_Kraken then
                    _G.CanAutoSkill = false
                    lastTargetKey = nil
                    return
                end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChild("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then
                    _G.CanAutoSkill = false
                    return
                end
                local Kraken = nil
                local mobFolder = workspace:FindFirstChild("Mob")
                if mobFolder then
                    for _, v in ipairs(mobFolder:GetChildren()) do
                        if v:IsA("Model") and v.Name == "Kraken"
                            and v:FindFirstChild("Humanoid")
                            and v:FindFirstChild("HumanoidRootPart")
                            and v.Humanoid.Health > 0 then
                            Kraken = v
                            break
                        end
                    end
                end
                if not Kraken then
                    _G.CanAutoSkill = false
                    lastTargetKey = nil
                    return
                end
                _G.CanAutoSkill = true
                _G.CurrentFarmTarget = Kraken
                Kraken.Humanoid.WalkSpeed = 0
                Kraken.Humanoid.JumpPower = 0
                local tHrp = Kraken.HumanoidRootPart
                EquipWeapon()
                AutoSkill()
                Attack()
                Teleport(tHrp.CFrame * MethodFarm)
            end, function(err)
                warn("[AutoKraken] Error:", err)
            end)
        end
    end)
    task.spawn(function()
        local lastNotifyTime = 0
        local lastCraftTime = 0
        local CRAFT_INTERVAL = 0.5
        local NOTIFY_INTERVAL = 5
        local lastMissingKey = nil
        local lastMissingNotify = 0
        while task.wait(0.1) do
            xpcall(function()
                if not _G.Auto_CraftWeapon then return end
                if not _G.Select_Item or _G.Select_Item == "" then
                    if tick() - lastNotifyTime > NOTIFY_INTERVAL then
                        lastNotifyTime = tick()
                        _G.SeaNotify("❌ No Weapon selected", "Choose weapon in dropdown first!", 3)
                    end
                    return
                end
                local Data = UseItems and UseItems[_G.Select_Item]
                if not Data then return end
                if Data.NeedClass then
                    local PlayerClass = LocalPlayer:GetAttribute("UseClass")
                    if PlayerClass ~= Data.NeedClass then
                        if tick() - lastNotifyTime > NOTIFY_INTERVAL then
                            lastNotifyTime = tick()
                            _G.SeaNotify("⚠️ Missing Class: " .. Data.NeedClass,
                                "You need this class to craft", 4)
                        end
                        return
                    end
                end
                local needBeli = (Data.PlayerData and Data.PlayerData.Beli) or 0
                local currentBeli = LocalPlayer:GetAttribute("Beli") or 0
                if needBeli > 0 and currentBeli < needBeli then
                    if tick() - lastNotifyTime > NOTIFY_INTERVAL then
                        lastNotifyTime = tick()
                        _G.SeaNotify("❌ Missing Beli",
                            "Need " .. needBeli .. ", have " .. currentBeli, 4)
                    end
                    return
                end
                local Inv = GetInventory()
                local missingItems = {}
                local haveAll = true
                for Item, Need in pairs(Data.Inventory) do
                    local Have = Inv[Item] and Inv[Item].amount or 0
                    if Have < Need then
                        haveAll = false
                        table.insert(missingItems, Item .. " (" .. Have .. "/" .. Need .. ")")
                    end
                end
                if not haveAll then
                    local missingKey = table.concat(missingItems, ",")
                    if missingKey ~= lastMissingKey or tick() - lastMissingNotify > NOTIFY_INTERVAL then
                        lastMissingKey = missingKey
                        lastMissingNotify = tick()
                        _G.SeaNotify("❌ Missing Materials", table.concat(missingItems, ", "), 4)
                    end
                    return
                end
                lastMissingKey = nil
                if tick() - lastCraftTime >= CRAFT_INTERVAL then
                    lastCraftTime = tick()
                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                        "fire", nil, "Craft", _G.Select_Item, Data.Type
                    )
                end
            end, function() end)
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                if not UseItems then return end
                if not _G.Select_Item or _G.Select_Item == "" then
                    Item_Auto:SetTitle("Item Requirements ( Not selected )")
                    Item_Auto:SetContent("📖 Guide:\n 1. Select Weapon from dropdown\n 2. TP to Material NPC\n 3. Enable Auto Craft")
                    return
                end
                local Data = UseItems[_G.Select_Item]
                if not Data then
                    Item_Auto:SetTitle("Item Requirements ( No data )")
                    Item_Auto:SetContent("❌ Weapon: " .. _G.Select_Item .. "\n Not found in UseItems")
                    return
                end
                local Inv = GetInventory()
                local HaveWeapon = Inv[_G.Select_Item] and (Inv[_G.Select_Item].amount or 0) > 0
                local Text = {}
                table.insert(Text, "📦 Weapon: " .. _G.Select_Item)
                table.insert(Text, "━━━━━━━━━━━━━━━━━━━━")
                table.insert(Text, "🎓 Need Class: " .. (Data.NeedClass or "None"))
                table.insert(Text, "💰 Need Beli: " .. tostring((Data.PlayerData and Data.PlayerData.Beli) or 0))
                local LowestSet = math.huge
                local MaterialsText = {}
                local missingCount = 0
                for Item, Need in pairs(Data.Inventory) do
                    local Have = Inv[Item] and Inv[Item].amount or 0
                    local Set = math.floor(Have / Need)
                    if Set < LowestSet then LowestSet = Set end
                    if Have < Need then missingCount = missingCount + 1 end
                end
                if LowestSet == math.huge then LowestSet = 0 end
                table.insert(Text, "🎯 Have Set: " .. LowestSet)
                table.insert(Text, "━━━━━━━━━━━━━━━━━━━━")
                table.insert(Text, "📋 Materials:")
                for Item, Need in pairs(Data.Inventory) do
                    local Have = Inv[Item] and Inv[Item].amount or 0
                    local Set = math.floor(Have / Need)
                    local status = Have >= Need and "✅" or "❌"
                    table.insert(Text, string.format(" %s %s: %d/%d (Set: %d)", status, Item, Have, Need, Set))
                end
                local statusIcon = "❌"
                if HaveWeapon then
                    statusIcon = "✅ (Already have)"
                elseif missingCount == 0 then
                    statusIcon = "✅ (Enough)"
                end
                Item_Auto:SetTitle("Item Requirements \n( " .. _G.Select_Item .. " " .. statusIcon .. " )")
                Item_Auto:SetContent(table.concat(Text, "\n"))
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            if _G.Auto_Farm_Set then
                pcall(function()
                    local Data = UseItems and UseItems[_G.Select_Item]
                    if not Data then return end
                    local Inv = GetInventory()
                    local NeedFarmItem = nil
                    local LowestSet = math.huge
                    for Item, Need in pairs(Data.Inventory) do
                        if not (UseItems[Item]) then
                            local Have = Inv[Item] and Inv[Item].amount or 0
                            local Set = math.floor(Have / Need)
                            if Set < LowestSet then
                                LowestSet = Set
                                NeedFarmItem = Item
                            end
                        end
                    end
                    if not NeedFarmItem then return end
                    local NeedAmount = Data.Inventory[NeedFarmItem]
                    local Have = Inv[NeedFarmItem] and Inv[NeedFarmItem].amount or 0
                    if Have >= (LowestSet + 1) * NeedAmount then return end
                    local MobNames = ItemDrop[NeedFarmItem]
                    if not MobNames then return end
                    for _, MobName in ipairs(MobNames) do
                        local Target
                        for _, Mob in ipairs(workspace.Mob:GetChildren()) do
                            if Mob:IsA("Model") and Mob.Name == MobName
                                and Mob:FindFirstChild("Humanoid") and Mob.Humanoid.Health > 0 then
                                Target = Mob
                                break
                            end
                        end
                        if Target then
                            local HRP = Target.HumanoidRootPart
                            Target.Humanoid.WalkSpeed = 0
                            Target.Humanoid.JumpPower = 0
                            _G.CanAutoSkill = true
                            repeat
                                task.wait()
                                EquipWeapon()
                                AutoSkill()
                                Attack()
                                Teleport(HRP.CFrame * MethodFarm)
                                Inv = GetInventory()
                                Have = Inv[NeedFarmItem] and Inv[NeedFarmItem].amount or 0
                            until not _G.Auto_Farm_Set or not Target.Parent
                                or Target.Humanoid.Health <= 0
                                or Have >= ((LowestSet + 1) * NeedAmount)
                            _G.CanAutoSkill = false
                            break
                        else
                            local Spawn = workspace.Itemdrops:FindFirstChild(MobName)
                            if Spawn then
                                Teleport(Spawn:GetPivot())
                                task.wait(1.5)
                                break
                            end
                        end
                    end
                end)
            end
        end
    end)
    _G.RaidBossRemoteNames = {
        Bacon = "Bacon of Grudge",
        Dragon = "Dragon",
        Lava = "LavaTitan",
    }
    function _G.SummonRaidBoss(bossKey)
        local rs = game:GetService("ReplicatedStorage")
        local modules = rs:FindFirstChild("Modules")
        local nf = modules and modules:FindFirstChild("NetworkFramework")
        local netEvent = nf and nf:FindFirstChild("NetworkEvent")
        if not netEvent then return false, "no_network_event" end
        local remoteName = _G.RaidBossRemoteNames[bossKey] or bossKey
        local ok, err = pcall(function()
            netEvent:FireServer("fire", nil, "SpawnBossFight", remoteName)
        end)
        if not ok then return false, "fire_fail:" .. tostring(err) end
        return true, remoteName
    end
    _G.AutoRaidRunning = false
    _G.RaidLastFireTime = 0
    _G.RaidLastAttack = 0
    _G.RaidLastEquip = 0
    _G.RaidEnterTime = 0
    _G.RaidPortalPhase = "IDLE"
    _G.RaidPortalStartTime = 0
    _G.RaidPortalFireLock = 0
    _G.RaidBossDeadHandled = false
    _G.RaidThanosFSuccessCount = 0
    _G.RaidThanosSpamStartTime = 0
    _G.RaidThanosFlyPos = nil
    _G.RaidThanosUsed = false
    _G.RaidLastThanosTime = 0
    _G.RaidBuffUsed = false
    _G.RaidBuffFinishTime = 0
    _G.RaidBuffSpamStartTime = 0
    _G.RaidBuffSpamActive = false
    _G.RaidThanosHPPercent = 50
    _G.RaidCurrentTargetType = nil
    _G.RaidThanosPhase = "IDLE"
    _G.RaidThanosWaitPos = nil
    _G.RaidThanosHoverFixedPos = nil
    _G.RaidThanosHoverStart = 0
    _G.RaidOriginalPos = nil
    _G.BaconFbBossName = nil
    _G.BaconFbType = nil
    _G.BaconFbDragonSafeActive = false
    _G.BaconFbDragonSafePart = nil
    _G.BaconFbDragonWaiting = false
    _G.BaconFbDragonSafePos = nil
    _G.BaconFbDragonThanosStart = 0
    _G.BaconFbDragonThanosCount = 0
    _G.BaconFbLavaOriginPos = nil
    _G.BaconFbLavaWaiting = false
    _G.BaconFbLavaSafePos = nil
    _G.BaconFbLavaThanosStart = 0
    _G.BaconFbLavaThanosCount = 0
    _G.BaconFbLavaSurfaced = false
    _G.BaconFbLavaSurfacedTime = 0
    _G.LAVA_UNDER_LAVA_Y = -100
    _G.LAVA_AIM_HEIGHT = 25
    _G.BACON_AIM_HEIGHT = 25
    _G.BACON_BOSS_HEIGHT = 55
    _G.BACON_MIN_FIRE_GAP = 1.5
    _G.BACON_PORTAL_TIMEOUT = 10
    _G.BACON_THANOS_COOLDOWN = 0.3
    _G.BACON_PORTAL_FIRE_LOCK = 3
    _G.BACON_SAFE_HEIGHT = 500
    _G.BACON_HOVER_DELAY = 0.8
    _G.BACON_BUFF_LIST = {"Kaioken", "SSJ", "SSJ2", "SSJ3", "SSJG", "SSJB"}
    function Bacon_GetMethodFarm(height)
        height = height or _G.BACON_AIM_HEIGHT
        return CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-90), 0, 0)
    end
    function Bacon_FindThanosTool()
	    if not _G.UseThanosF then return nil, "none" end
        local char = LocalPlayer.Character
        if not char then return nil, "character" end
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name == "thanos" or name:find("thanos") then
                    return tool, "character"
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, tool in ipairs(bp:GetChildren()) do
                if tool:IsA("Tool") then
                    local name = tool.Name:lower()
                    if name == "thanos" or name:find("thanos") then
                        return tool, "backpack"
                    end
                end
            end
        end
        return nil, "none"
    end
    function Bacon_EnsureThanosEquipped()
        local char = LocalPlayer.Character
        if not char then return nil end
        local tool, location = Bacon_FindThanosTool()
        if not tool then return nil end
        if location == "character" then return tool end
        local hum = char:FindFirstChild("Humanoid")
        if hum then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.2)
            for _, t in ipairs(char:GetChildren()) do
                if t:IsA("Tool") and t.Name:lower():find("thanos") then
                    return t
                end
            end
        end
        return nil
    end
    function Bacon_FindBuffTool()
        local char = LocalPlayer.Character
        if not char then return nil, nil end
        for _, buffName in ipairs(_G.BACON_BUFF_LIST) do
            for _, tool in ipairs(char:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                    return tool, buffName
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, buffName in ipairs(_G.BACON_BUFF_LIST) do
                for _, tool in ipairs(bp:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                        return tool, buffName
                    end
                end
            end
        end
        return nil, nil
    end
    function Bacon_BuffSpamLoop()
        local tool, buffName = Bacon_FindBuffTool()
        if not tool then
            return false
        end
        local startTime = tick()
        local lastFTime = 0
        local fireCount = 0
        while tick() - startTime < 10 do
            local now = tick()
            if now - lastFTime >= 0.25 then
                lastFTime = now
                local char = LocalPlayer.Character
                if not char then break end
                local currentTool = nil
                for _, t in ipairs(char:GetChildren()) do
                    if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                        currentTool = t
                        break
                    end
                end
                if not currentTool then
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    if bp then
                        for _, t in ipairs(bp:GetChildren()) do
                            if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                                char.Humanoid:EquipTool(t)
                                task.wait(0.2)
                                currentTool = t
                                break
                            end
                        end
                    end
                end
                if not currentTool then break end
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local skillList = main and main:FindFirstChild("Frame_SkillList_" .. buffName)
                local fOnCooldown = false
                if skillList then
                    local border = skillList:FindFirstChild("Border")
                    local mainFrame = border and border:FindFirstChild("Main")
                    local fFrame = mainFrame and mainFrame:FindFirstChild("F")
                    if fFrame then
                        local readyLabel = fFrame:FindFirstChild("Ready")
                        local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                        local isUnready = readyLabel and readyLabel.Text == "UnReady"
                        local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                        if isUnready or isCooldownVisible then fOnCooldown = true end
                    end
                end
                if fOnCooldown and fireCount > 0 then
                    break
                end
                if Action then
                    pcall(function() Action:FireServer(currentTool.Name, "f") end)
                    fireCount = fireCount + 1
                end
            end
            task.wait(0.1)
        end
        return true
    end
    function Bacon_TryUseThanosF(hrp)
        if not hrp then return "no_tool" end
        local char = LocalPlayer.Character
        if not char then return "no_tool" end
        local thanosTool = Bacon_EnsureThanosEquipped()
        if not thanosTool then return "no_tool" end
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        local main = hud and hud:FindFirstChild("Main")
        local skillList = main and main:FindFirstChild("Frame_SkillList_Thanos")
        if skillList then
            local border = skillList:FindFirstChild("Border")
            local mainFrame = border and border:FindFirstChild("Main")
            local fFrame = mainFrame and mainFrame:FindFirstChild("F")
            if fFrame then
                local readyLabel = fFrame:FindFirstChild("Ready")
                local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                local isUnready = readyLabel and readyLabel.Text == "UnReady"
                local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                if isUnready or isCooldownVisible then return "cooldown" end
            end
        end
        task.wait(0.3)
        if Action then
            pcall(function() Action:FireServer(thanosTool.Name, "f") end)
            task.wait(0.3)
            return "success"
        end
        return "no_tool"
    end
    function Bacon_CloseFrame(frame)
        if not frame then return false end
        local closeBtn = frame:FindFirstChild("Close_") or frame:FindFirstChild("Close")
            or frame:FindFirstChild("CloseButton") or frame:FindFirstChild("Exit")
            or frame:FindFirstChildWhichIsA("ImageButton", true)
            or frame:FindFirstChildWhichIsA("TextButton", true)
        if closeBtn then
            pcall(function()
                if firesignal then firesignal(closeBtn.MouseButton1Click)
                elseif fireclickdetector then fireclickdetector(closeBtn)
                else closeBtn:Activate() end
            end)
            return true
        end
        pcall(function() frame.Visible = false end)
        return true
    end
    function Bacon_GetTarget()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return nil, nil, nil end
        local baconFolder = bf:FindFirstChild("Bacon of Grudge")
        if not baconFolder then return nil, nil, nil end
        local A1 = baconFolder:FindFirstChild("ArmorBall1")
        local A2 = baconFolder:FindFirstChild("ArmorBall2")
        local BossBacon = baconFolder:FindFirstChild("Boss Bacon Sad")
        local a1Alive = A1 and A1:FindFirstChild("Humanoid") and A1.Humanoid.Health > 0
        local a2Alive = A2 and A2:FindFirstChild("Humanoid") and A2.Humanoid.Health > 0
        local bossAlive = BossBacon and BossBacon:FindFirstChild("Humanoid") and BossBacon.Humanoid.Health > 0
        if a1Alive then return A1, "ArmorBall1", "ArmorBall" end
        if a2Alive then return A2, "ArmorBall2", "ArmorBall" end
        if bossAlive then return BossBacon, "Boss Bacon Sad", "Boss" end
        return nil, nil, nil
    end
    function Bacon_GetAnyBoss()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return nil, nil, nil, nil end
        local lavaFolder = bf:FindFirstChild("LavaTitan")
        if lavaFolder then
            for _, obj in ipairs(lavaFolder:GetChildren()) do
                if obj:IsA("Model") then
                    local hum = obj:FindFirstChild("Humanoid")
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 then
                        return obj, hrp, hum, "Lava"
                    end
                end
            end
        end
        local dragonFolder = bf:FindFirstChild("Dragon")
        if dragonFolder then
            local bossModel = dragonFolder:FindFirstChild("Dragon Boss")
            if bossModel then
                local hrp = bossModel:FindFirstChild("HumanoidRootPart")
                local hum = bossModel:FindFirstChild("Humanoid")
                if hrp and hum and hum.Health > 0 then
                    return bossModel, hrp, hum, "Dragon"
                end
            end
        end
        for _, obj in ipairs(bf:GetDescendants()) do
            if obj:IsA("Model") then
                local hum = obj:FindFirstChild("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local n = obj.Name:lower()
                    if n:find("boss") or n:find("titan") or n:find("dragon") then
                        return obj, hrp, hum, "Generic"
                    end
                end
            end
        end
        return nil, nil, nil, nil
    end
    -- ===== Bacon boss: when the boss stops taking damage, clear the mobs it spams first =====
    _G.BaconMinionClear = true      -- feature toggle (UI: "Clear Boss Mobs When Immune")
    _G.BACON_STUCK_TIME = 10        -- seconds without boss HP dropping => assume boss is immune
    _G.BACON_MINION_MAX = 60        -- safety: leave minion mode after this many seconds
    _G.BACON_MINION_RADIUS = 250    -- studs around the boss to look for its mobs
    _G.BaconMinionMode = false
    _G.BaconStuckHP = nil
    _G.BaconStuckSince = 0
    _G.BaconMinionStart = 0
    function Bacon_FindMinions(boss, bossHrp)
        local list, seen = {}, {}
        local bf = workspace:FindFirstChild("Boss Fight")
        local function consider(m)
            if not m or seen[m] or m == boss or m:IsDescendantOf(boss) then return end
            seen[m] = true
            if Players:GetPlayerFromCharacter(m) then return end
            local h = m:FindFirstChildOfClass("Humanoid")
            local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
            if h and r and h.Health > 0 then table.insert(list, {model = m, hrp = r, hum = h}) end
        end
        if bf then
            for _, o in ipairs(bf:GetDescendants()) do
                if o:IsA("Humanoid") then consider(o.Parent) end
            end
        end
        if #list == 0 and bossHrp then
            local params = OverlapParams.new()
            params.MaxParts = 500
            for _, p in ipairs(workspace:GetPartBoundsInRadius(bossHrp.Position, _G.BACON_MINION_RADIUS, params)) do
                local m = p:FindFirstAncestorOfClass("Model")
                if m then consider(m) end
            end
        end
        return list
    end
    -- returns true when this tick was spent on minions (caller must `return`)
    function Bacon_MinionStep(boss, bossHum, myHrp, now)
        if not _G.BaconMinionClear then
            _G.BaconMinionMode = false
            return false
        end
        local bossHrp = boss:FindFirstChild("HumanoidRootPart")
        if not _G.BaconMinionMode then
            local hp = bossHum.Health
            if _G.BaconStuckHP == nil or hp < _G.BaconStuckHP - 0.5 or hp > _G.BaconStuckHP then
                _G.BaconStuckHP = hp
                _G.BaconStuckSince = now
                return false
            end
            if now - _G.BaconStuckSince < _G.BACON_STUCK_TIME then return false end
            if #Bacon_FindMinions(boss, bossHrp) == 0 then
                _G.BaconStuckSince = now -- nothing to clear, check again later
                return false
            end
            _G.BaconMinionMode = true
            _G.BaconMinionStart = now
            -- leave the Thanos hover / sky position
            _G.RaidThanosFlyPos = nil
            _G.RaidThanosPhase = "IDLE"
            _G.RaidThanosSpamStartTime = 0
            _G.RaidThanosFSuccessCount = 0
            _G.RaidCurrentTargetType = nil
            _G.CanAutoSkill = true
            if _G.SeaNotify then _G.SeaNotify("🛡️ Boss immune", "Clearing boss mobs first...", 3) end
        end
        local minions = Bacon_FindMinions(boss, bossHrp)
        if #minions == 0 or now - _G.BaconMinionStart > _G.BACON_MINION_MAX then
            _G.BaconMinionMode = false
            _G.BaconStuckHP = nil
            _G.BaconStuckSince = now
            return false
        end
        local best, bestD = nil, math.huge
        for _, m in ipairs(minions) do
            local d = (m.hrp.Position - myHrp.Position).Magnitude
            if d < bestD then best, bestD = m, d end
        end
        _G.CanAutoSkill = true
        _G.RaidCurrentTargetType = "BossMinion"
        myHrp.CFrame = best.hrp.CFrame * Bacon_GetMethodFarm(_G.BACON_AIM_HEIGHT)
        myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
        myHrp.AssemblyAngularVelocity = Vector3.zero
        if now - _G.RaidLastEquip >= 0.5 then
            _G.RaidLastEquip = now
            EquipWeapon()
        end
        if now - _G.RaidLastAttack >= 0.15 then
            _G.RaidLastAttack = now
            local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
            if hs then AutoSkill() else Attack() end
        end
        return true
    end
    function Bacon_FallbackSmart(bossModel, bossHrp, bossHum, bossType, myHrp, now)
        if not bossModel or not bossHrp or not bossHum or not myHrp then return end
        _G.BaconBuffSpamActive = false
        if _G.BaconFbBossName ~= bossModel.Name then _G.BaconFbBossName = bossModel.Name end
        if _G.BaconFbType ~= bossType then _G.BaconFbType = bossType end
        bossHum.WalkSpeed = 0
        bossHum.JumpPower = 0
        local hpPct = (bossHum.Health / bossHum.MaxHealth) * 100
        if bossType == "Dragon" then
            local safePart = nil
            if _G.BaconFbDragonSafePart and _G.BaconFbDragonSafePart.Parent then
                safePart = _G.BaconFbDragonSafePart
            else
                local vfx = workspace:FindFirstChild("VFX")
                if vfx then
                    local bp, by = nil, math.huge
                    for _, obj in ipairs(vfx:GetChildren()) do
                        if obj:IsA("BasePart") and obj.Name == "Part" then
                            local c = obj.Color
                            if math.abs(c.R - 0.27) < 0.05 and math.abs(c.G - 1.00) < 0.05 and math.abs(c.B - 0.55) < 0.05 then
                                if obj.Position.Y < by then
                                    by = obj.Position.Y
                                    bp = obj
                                end
                            end
                        end
                    end
                    if bp then
                        _G.BaconFbDragonSafePart = bp
                        safePart = bp
                    end
                end
            end
            if safePart then
                if not _G.BaconFbDragonSafeActive then _G.BaconFbDragonSafeActive = true end
                _G.CanAutoSkill = false
                local safePos = safePart.Position + Vector3.new(0, 500, 0)
                myHrp.CFrame = CFrame.new(safePos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                return
            else
                _G.BaconFbDragonSafeActive = false
                _G.BaconFbDragonSafePart = nil
            end
            if _G.BaconFbDragonWaiting then
                if _G.BaconFbDragonSafePos then
                    myHrp.CFrame = CFrame.new(_G.BaconFbDragonSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                end
                return
            end
            if hpPct <= 50 then
                if not Bacon_FindThanosTool() then
                    _G.CanAutoSkill = true
                    _G.BaconFbDragonThanosStart = 0
                    _G.BaconFbDragonThanosCount = 0
                    local mF = Bacon_GetMethodFarm(25)
                    myHrp.CFrame = bossHrp.CFrame * mF
                    myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.RaidLastEquip >= 0.5 then
                        _G.RaidLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.RaidLastAttack >= 0.15 then
                        _G.RaidLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                _G.CanAutoSkill = false
                local thanosTool = Bacon_EnsureThanosEquipped()
                if not thanosTool then return end
                if _G.BaconFbDragonThanosStart == 0 then
                    _G.BaconFbDragonThanosStart = now
                    _G.BaconFbDragonThanosCount = 0
                end
                local tPos = bossHrp.Position + Vector3.new(0, 25, 0)
                myHrp.CFrame = CFrame.new(tPos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local sl = main and main:FindFirstChild("Frame_SkillList_Thanos")
                local fCd = false
                if sl then
                    local b = sl:FindFirstChild("Border")
                    local mf = b and b:FindFirstChild("Main")
                    local fF = mf and mf:FindFirstChild("F")
                    if fF then
                        local rd = fF:FindFirstChild("Ready")
                        local cd = fF:FindFirstChild("CooldownFrame")
                        if (rd and rd.Text == "UnReady") or (cd and cd.Visible) then fCd = true end
                    end
                end
                if fCd and _G.BaconFbDragonThanosCount > 0 then
                    if not _G.BaconFbDragonWaiting then
                        _G.BaconFbDragonWaiting = true
                        _G.BaconFbDragonSafePos = Vector3.new(
                            myHrp.Position.X,
                            bossHrp.Position.Y + 500,
                            myHrp.Position.Z
                        )
                        _G.CanAutoSkill = false
                    end
                    myHrp.CFrame = CFrame.new(_G.BaconFbDragonSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
                if not fCd and now - _G.RaidLastThanosTime >= 0.5 then
                    _G.RaidLastThanosTime = now
                    _G.BaconFbDragonThanosCount = _G.BaconFbDragonThanosCount + 1
                    local ok, err = pcall(function() Action:FireServer(thanosTool.Name, "f") end)
                    if ok then
                    else
                        warn("[Bacon] ❌ Dragon F fail: " .. tostring(err))
                    end
                end
                return
            else
                _G.CanAutoSkill = true
                _G.BaconFbDragonThanosStart = 0
                _G.BaconFbDragonThanosCount = 0
                local mF = Bacon_GetMethodFarm(25)
                myHrp.CFrame = bossHrp.CFrame * mF
                myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                myHrp.AssemblyAngularVelocity = Vector3.zero
                if now - _G.RaidLastEquip >= 0.5 then
                    _G.RaidLastEquip = now
                    EquipWeapon()
                end
                if now - _G.RaidLastAttack >= 0.15 then
                    _G.RaidLastAttack = now
                    local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                    if hs then AutoSkill() else Attack() end
                end
                return
            end
        end
        if bossType == "Lava" then
            if not _G.BaconFbLavaOriginPos then
                _G.BaconFbLavaOriginPos = bossHrp.Position
            end
            if _G.BaconFbLavaWaiting then
                if _G.BaconFbLavaSafePos then
                    myHrp.CFrame = CFrame.new(_G.BaconFbLavaSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                end
                return
            end
            local bossY = bossHrp.Position.Y
            local bossUnderLava = bossY < _G.LAVA_UNDER_LAVA_Y
            if bossUnderLava then
                if not _G.BaconFbLavaSurfaced then
                    _G.BaconFbLavaSurfaced = true
                    _G.BaconFbLavaSurfacedTime = 0
                end
                _G.CanAutoSkill = false
                local originPos = _G.BaconFbLavaOriginPos or bossHrp.Position
                local safePos = originPos + Vector3.new(0, 25, 0)
                myHrp.CFrame = CFrame.new(safePos, originPos)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                return
            else
                if _G.BaconFbLavaSurfaced then
                    if _G.BaconFbLavaSurfacedTime == 0 then _G.BaconFbLavaSurfacedTime = now end
                    if now - _G.BaconFbLavaSurfacedTime < 1.5 then
                        _G.CanAutoSkill = false
                        local originPos = _G.BaconFbLavaOriginPos or bossHrp.Position
                        local safePos = originPos + Vector3.new(0, 25, 0)
                        myHrp.CFrame = CFrame.new(safePos, originPos)
                        myHrp.AssemblyLinearVelocity = Vector3.zero
                        myHrp.AssemblyAngularVelocity = Vector3.zero
                        return
                    end
                    _G.BaconFbLavaSurfaced = false
                    _G.BaconFbLavaSurfacedTime = 0
                end
            end
            if hpPct <= 50 then
                if not Bacon_FindThanosTool() then
                    _G.CanAutoSkill = true
                    _G.BaconFbLavaThanosStart = 0
                    _G.BaconFbLavaThanosCount = 0
                    local mF = Bacon_GetMethodFarm(25)
                    myHrp.CFrame = bossHrp.CFrame * mF
                    myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.RaidLastEquip >= 0.5 then
                        _G.RaidLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.RaidLastAttack >= 0.15 then
                        _G.RaidLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                _G.CanAutoSkill = false
                local thanosTool = Bacon_EnsureThanosEquipped()
                if not thanosTool then return end
                if _G.BaconFbLavaThanosStart == 0 then
                    _G.BaconFbLavaThanosStart = now
                    _G.BaconFbLavaThanosCount = 0
                end
                local tPos = bossHrp.Position + Vector3.new(0, 25, 0)
                myHrp.CFrame = CFrame.new(tPos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local sl = main and main:FindFirstChild("Frame_SkillList_Thanos")
                local fCd = false
                if sl then
                    local b = sl:FindFirstChild("Border")
                    local mf = b and b:FindFirstChild("Main")
                    local fF = mf and mf:FindFirstChild("F")
                    if fF then
                        local rd = fF:FindFirstChild("Ready")
                        local cd = fF:FindFirstChild("CooldownFrame")
                        if (rd and rd.Text == "UnReady") or (cd and cd.Visible) then fCd = true end
                    end
                end
                if fCd and _G.BaconFbLavaThanosCount > 0 then
                    if not _G.BaconFbLavaWaiting then
                        _G.BaconFbLavaWaiting = true
                        _G.BaconFbLavaSafePos = Vector3.new(
                            myHrp.Position.X,
                            bossHrp.Position.Y + 500,
                            myHrp.Position.Z
                        )
                        _G.CanAutoSkill = false
                    end
                    myHrp.CFrame = CFrame.new(_G.BaconFbLavaSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
                if not fCd and now - _G.RaidLastThanosTime >= 0.3 then
                    _G.RaidLastThanosTime = now
                    _G.BaconFbLavaThanosCount = _G.BaconFbLavaThanosCount + 1
                    local ok, err = pcall(function() Action:FireServer(thanosTool.Name, "f") end)
                    if ok then
                    else
                        warn("[Bacon] ❌ Lava F fail: " .. tostring(err))
                    end
                end
                return
            else
                _G.CanAutoSkill = true
                _G.BaconFbLavaThanosStart = 0
                _G.BaconFbLavaThanosCount = 0
            end
            local mF = Bacon_GetMethodFarm(25)
            myHrp.CFrame = bossHrp.CFrame * mF
            myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
            myHrp.AssemblyAngularVelocity = Vector3.zero
            if now - _G.RaidLastEquip >= 0.5 then
                _G.RaidLastEquip = now
                EquipWeapon()
            end
            if now - _G.RaidLastAttack >= 0.15 then
                _G.RaidLastAttack = now
                local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                if hs then AutoSkill() else Attack() end
            end
            return
        end
        local mF = Bacon_GetMethodFarm(25)
        myHrp.CFrame = bossHrp.CFrame * mF
        myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
        myHrp.AssemblyAngularVelocity = Vector3.zero
        if now - _G.RaidLastEquip >= 0.5 then
            _G.RaidLastEquip = now
            EquipWeapon()
        end
        if now - _G.RaidLastAttack >= 0.15 then
            _G.RaidLastAttack = now
            local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
            if hs then AutoSkill() else Attack() end
        end
    end
    local function IsOtherRaidOccupied()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return false, nil end
        local dragonFolder = bf:FindFirstChild("Dragon")
        if dragonFolder then
            local boss = dragonFolder:FindFirstChild("Dragon Boss")
            local hum = boss and boss:FindFirstChild("Humanoid")
            if hum and hum.Health > 0 then return true, "Dragon" end
        end
        local lavaFolder = bf:FindFirstChild("LavaTitan")
        if lavaFolder then
            for _, obj in ipairs(lavaFolder:GetChildren()) do
                if obj:IsA("Model") then
                    local hum = obj:FindFirstChild("Humanoid")
                    if hum and hum.Health > 0 then return true, "LavaTitan" end
                end
            end
        end
        return false, nil
    end
    function Bacon_OpenPortal()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        if tick() < _G.RaidPortalFireLock then return false end
        local bf = workspace:FindFirstChild("Boss Fight")
        if bf and bf:FindFirstChild("Bacon of Grudge") then
            _G.RaidPortalPhase = "IDLE"
            return true
        end
        if _G.RaidBuffCheckDone == nil then
            _G.RaidBuffCheckDone = true
            local tool, buffName = Bacon_FindBuffTool()
            if tool then
                _G.RaidBuffToolName = buffName
                _G.RaidHasBuffTool = true
            else
                _G.RaidBuffToolName = nil
                _G.RaidHasBuffTool = false
                _G.RaidBuffUsed = true
                _G.RaidBuffFinishTime = tick()
            end
        end
        if _G.RaidHasBuffTool and not _G.RaidBuffUsed then
            _G.RaidBuffUsed = true
            local buffName = _G.RaidBuffToolName
            task.spawn(function()
                local c = LocalPlayer.Character
                if not c then
                    _G.RaidBuffFinishTime = tick()
                    return
                end
                local hum = c:FindFirstChild("Humanoid")
                local currentTool = nil
                for _, t in ipairs(c:GetChildren()) do
                    if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                        currentTool = t
                        break
                    end
                end
                if not currentTool and hum then
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    if bp then
                        for _, t in ipairs(bp:GetChildren()) do
                            if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                                pcall(function() hum:EquipTool(t) end)
                                task.wait(0.2)
                                break
                            end
                        end
                    end
                end
                Bacon_BuffSpamLoop()
                task.wait(0.2)
                _G.RaidBuffFinishTime = tick()
            end)
            return false
        end
        if _G.RaidBuffFinishTime == 0 then return false end
        if tick() - _G.RaidBuffFinishTime < 0.3 then return false end
        if _G.RaidPortalPhase == "IDLE" or _G.RaidPortalPhase == nil then
            if tick() - _G.RaidLastFireTime >= _G.BACON_MIN_FIRE_GAP then
                _G.RaidLastFireTime = tick()
                _G.RaidPortalPhase = "GUI_OPENING"
                _G.RaidPortalStartTime = tick()
                local ok, name = _G.SummonRaidBoss("Bacon")
                if ok then
                else
                    _G.RaidPortalPhase = "IDLE"
                end
                return true
            end
        end
        if _G.RaidPortalPhase == "GUI_OPENING" then
            local tz = workspace:FindFirstChild("TeleportBossFightZone")
            if tz and tz:FindFirstChild("Hitbox") then
                hrp.CFrame = tz.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.RaidEnterTime = tick()
                _G.RaidPortalPhase = "ENTERED"
                _G.RaidPortalFireLock = tick() + _G.BACON_PORTAL_FIRE_LOCK
                _G.RaidOriginalPos = tz.Hitbox.Position + Vector3.new(0, _G.BACON_AIM_HEIGHT, 0)
                return true
            end
            if tick() - _G.RaidPortalStartTime > 5 then
                _G.RaidPortalPhase = "IDLE"
            end
            return true
        end
        if _G.RaidPortalPhase == "WAITING" then
            local elapsed = tick() - _G.RaidPortalStartTime
            local tz2 = workspace:FindFirstChild("TeleportBossFightZone")
            if tz2 and tz2:FindFirstChild("Hitbox") then
                hrp.CFrame = tz2.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.RaidEnterTime = tick()
                _G.RaidPortalPhase = "ENTERED"
                _G.RaidPortalFireLock = tick() + _G.BACON_PORTAL_FIRE_LOCK
                _G.RaidOriginalPos = tz2.Hitbox.Position + Vector3.new(0, _G.BACON_AIM_HEIGHT, 0)
                return true
            end
            if bf and bf:FindFirstChild("Bacon of Grudge") then
                _G.RaidPortalPhase = "ENTERED"
                _G.RaidEnterTime = tick()
                _G.RaidPortalFireLock = tick() + _G.BACON_PORTAL_FIRE_LOCK
                return true
            end
            if elapsed > _G.BACON_PORTAL_TIMEOUT then
                _G.RaidPortalPhase = "IDLE"
                _G.RaidLastFireTime = 0
            end
            return true
        end
        return false
    end
    LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(1)
        if not _G.AutoRaidRunning then return end
        _G.RaidBuffUsed = false
        _G.RaidBuffFinishTime = 0
        _G.RaidBuffSpamActive = false
        _G.RaidPortalPhase = "IDLE"
        _G.RaidPortalFireLock = 0
        _G.RaidEnterTime = 0
        _G.RaidBossDeadHandled = false
        _G.RaidThanosFlyPos = nil
        _G.RaidThanosSpamStartTime = 0
        _G.RaidThanosFSuccessCount = 0
        _G.RaidCurrentTargetType = nil
        _G.RaidThanosPhase = "IDLE"
        _G.RaidThanosWaitPos = nil
        _G.RaidThanosHoverFixedPos = nil
        _G.RaidThanosHoverStart = 0
        _G.RaidOriginalPos = nil
        _G.BaconFbBossName = nil
        _G.BaconFbType = nil
        _G.BaconFbDragonSafeActive = false
        _G.BaconFbDragonSafePart = nil
        _G.BaconFbDragonWaiting = false
        _G.BaconFbDragonSafePos = nil
        _G.BaconFbDragonThanosStart = 0
        _G.BaconFbDragonThanosCount = 0
        _G.BaconFbLavaOriginPos = nil
        _G.BaconFbLavaWaiting = false
        _G.BaconFbLavaSafePos = nil
        _G.BaconFbLavaThanosStart = 0
        _G.BaconFbLavaThanosCount = 0
        _G.BaconFbLavaSurfaced = false
        _G.BaconFbLavaSurfacedTime = 0
        _G.RaidBuffCheckDone = nil
        _G.RaidHasBuffTool = nil
        _G.RaidBuffToolName = nil
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if not _G.AutoRaidRunning then
                    _G.RaidPortalPhase = "IDLE"
                    _G.RaidBossDeadHandled = false
                    _G.RaidThanosFSuccessCount = 0
                    _G.RaidThanosSpamStartTime = 0
                    _G.RaidThanosFlyPos = nil
                    _G.RaidThanosUsed = false
                    _G.RaidBuffUsed = false
                    _G.RaidBuffFinishTime = 0
                    _G.RaidBuffSpamActive = false
                    _G.RaidCurrentTargetType = nil
                    _G.RaidThanosPhase = "IDLE"
                    _G.RaidThanosWaitPos = nil
                    _G.RaidThanosHoverFixedPos = nil
                    _G.RaidThanosHoverStart = 0
                    _G.RaidOriginalPos = nil
                    _G.BaconFbBossName = nil
                    _G.BaconFbType = nil
                    _G.BaconFbDragonSafeActive = false
                    _G.BaconFbDragonSafePart = nil
                    _G.BaconFbDragonWaiting = false
                    _G.BaconFbDragonSafePos = nil
                    _G.BaconFbDragonThanosStart = 0
                    _G.BaconFbDragonThanosCount = 0
                    _G.BaconFbLavaOriginPos = nil
                    _G.BaconFbLavaWaiting = false
                    _G.BaconFbLavaSafePos = nil
                    _G.BaconFbLavaThanosStart = 0
                    _G.BaconFbLavaThanosCount = 0
                    _G.BaconFbLavaSurfaced = false
                    _G.BaconFbLavaSurfacedTime = 0
                    _G.RaidBuffCheckDone = nil
                    _G.RaidHasBuffTool = nil
                    _G.RaidBuffToolName = nil
                    return
                end
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChild("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hum or not hrp or hum.Health <= 0 then return end
                local now = tick()
                local target, targetName, targetType = Bacon_GetTarget()
                if not target then
                    local anyBoss, anyHrp, anyHum, anyType = Bacon_GetAnyBoss()
                    if anyBoss and anyHrp and anyHum then
                        Bacon_FallbackSmart(anyBoss, anyHrp, anyHum, anyType, hrp, now)
                        return
                    end
                    _G.BaconFbBossName = nil
                    _G.BaconFbType = nil
                    if _G.RaidPortalPhase ~= "ENTERED" then
                        Bacon_OpenPortal()
                    end
                    return
                end
                if _G.BaconFbBossName then
                    _G.BaconFbBossName = nil
                    _G.BaconFbType = nil
                    _G.BaconFbDragonSafeActive = false
                    _G.BaconFbDragonSafePart = nil
                    _G.BaconFbDragonWaiting = false
                    _G.BaconFbDragonSafePos = nil
                    _G.BaconFbLavaWaiting = false
                    _G.BaconFbLavaSafePos = nil
                    _G.BaconFbLavaOriginPos = nil
                    _G.BaconFbLavaSurfaced = false
                    _G.BaconFbLavaSurfacedTime = 0
                end
                local targetHum = target:FindFirstChild("Humanoid")
                local targetHrp = target:FindFirstChild("HumanoidRootPart")
                if not targetHum or not targetHrp then return end
                if targetHum.Health <= 0 then
                    if targetType == "Boss" then
                        if not _G.RaidBossDeadHandled then
                            _G.RaidBossDeadHandled = true
                            _G.RaidPortalPhase = "IDLE"
                            _G.RaidPortalFireLock = tick() + _G.BACON_PORTAL_FIRE_LOCK
                            _G.RaidThanosUsed = false
                            _G.RaidThanosFlyPos = nil
                            _G.RaidThanosSpamStartTime = 0
                            _G.RaidThanosFSuccessCount = 0
                            _G.RaidBuffUsed = false
                            _G.RaidBuffFinishTime = 0
                            _G.RaidBuffSpamActive = false
                            _G.RaidCurrentTargetType = nil
                            _G.RaidThanosPhase = "IDLE"
                            _G.RaidThanosHoverFixedPos = nil
                            _G.RaidThanosHoverStart = 0
                            task.spawn(function()
                                local st = tick()
                                local clicked = false
                                while tick() - st < 5 do
                                    task.wait(0.2)
                                    if clicked then break end
                                    pcall(function()
                                        local hud3 = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                                        local main3 = hud3 and hud3:FindFirstChild("Main")
                                        if not main3 then return end
                                        local rf = main3:FindFirstChild("Frame_RaidbossItem")
                                            or main3:FindFirstChild("Frame_RaidBossItem")
                                            or main3:FindFirstChild("Frame_RaidBoss")
                                            or main3:FindFirstChild("Frame_Raidboss")
                                        if rf and rf.Visible then
                                            local cb = rf:FindFirstChild("Close_") or rf:FindFirstChild("Close")
                                                or rf:FindFirstChild("CloseButton")
                                            if cb then
                                                pcall(function()
                                                    if firesignal then firesignal(cb.MouseButton1Click)
                                                    else cb:Activate() end
                                                end)
                                            end
                                            task.wait(0.2)
                                            if rf.Visible then pcall(function() rf.Visible = false end) end
                                            clicked = true
                                        end
                                    end)
                                end
                            end)
                        end
                        return
                    else
                        _G.RaidThanosUsed = false
                        _G.RaidThanosFlyPos = nil
                        _G.RaidThanosSpamStartTime = 0
                        _G.RaidThanosFSuccessCount = 0
                        _G.RaidCurrentTargetType = nil
                        _G.RaidThanosPhase = "IDLE"
                        _G.RaidThanosHoverStart = 0
                        return
                    end
                end
                _G.RaidBossDeadHandled = false
                if _G.RaidEnterTime == 0 then _G.RaidEnterTime = tick() end
                targetHum.WalkSpeed = 0
                targetHum.JumpPower = 0
                if targetType ~= "Boss" then
                    _G.BaconMinionMode = false
                    _G.BaconStuckHP = nil
                end
                if targetType == "ArmorBall" then
                    if _G.RaidCurrentTargetType ~= "ArmorBall" then
                        _G.RaidCurrentTargetType = "ArmorBall"
                    end
                    local methodFarm = Bacon_GetMethodFarm(_G.BACON_AIM_HEIGHT)
                    hrp.CFrame = targetHrp.CFrame * methodFarm
                    hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.RaidLastEquip >= 0.5 then
                        _G.RaidLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.RaidLastAttack >= 0.15 then
                        _G.RaidLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                if targetType == "Boss" then
                    if Bacon_MinionStep(target, targetHum, hrp, now) then return end
                    local hpPercent = (targetHum.Health / targetHum.MaxHealth) * 100
                    local threshold = _G.RaidThanosHPPercent or 50
                    local isThanosPriority = hpPercent <= threshold
                    if isThanosPriority then
                        if _G.RaidThanosFlyPos then
                            hrp.CFrame = CFrame.new(_G.RaidThanosFlyPos, targetHrp.Position)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                            return
                        end
                        if not Bacon_FindThanosTool() then
                            _G.CanAutoSkill = true
                            _G.RaidCurrentTargetType = "Boss_Normal_NoThanos"
                            local methodFarm = Bacon_GetMethodFarm(_G.BACON_BOSS_HEIGHT)
                            hrp.CFrame = targetHrp.CFrame * methodFarm
                            hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                            hrp.AssemblyAngularVelocity = Vector3.zero
                            if now - _G.RaidLastEquip >= 0.5 then
                                _G.RaidLastEquip = now
                                EquipWeapon()
                            end
                            if now - _G.RaidLastAttack >= 0.15 then
                                _G.RaidLastAttack = now
                                local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                                if hs then AutoSkill() else Attack() end
                            end
                            return
                        end
                        _G.CanAutoSkill = false
                        if _G.RaidCurrentTargetType ~= "Boss_Thanos" then
                            _G.RaidCurrentTargetType = "Boss_Thanos"
                            _G.RaidThanosSpamStartTime = 0
                        end
                        local thanosEquipped = Bacon_EnsureThanosEquipped()
                        if not thanosEquipped then return end
                        if _G.RaidThanosSpamStartTime == 0 then
                            _G.RaidThanosSpamStartTime = now
                            _G.RaidThanosFSuccessCount = 0
                        end
                        local tPos = targetHrp.Position + Vector3.new(0, _G.BACON_BOSS_HEIGHT, 0)
                        hrp.CFrame = CFrame.new(tPos, targetHrp.Position)
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                        local main = hud and hud:FindFirstChild("Main")
                        local sl = main and main:FindFirstChild("Frame_SkillList_Thanos")
                        local fCd = false
                        if sl then
                            local b = sl:FindFirstChild("Border")
                            local mf = b and b:FindFirstChild("Main")
                            local fF = mf and mf:FindFirstChild("F")
                            if fF then
                                local rd = fF:FindFirstChild("Ready")
                                local cd = fF:FindFirstChild("CooldownFrame")
                                if (rd and rd.Text == "UnReady") or (cd and cd.Visible) then fCd = true end
                            end
                        end
                        if fCd and _G.RaidThanosFSuccessCount > 0 then
                            _G.RaidThanosFlyPos = Vector3.new(
                                hrp.Position.X,
                                targetHrp.Position.Y + 120,
                                hrp.Position.Z
                            )
                            _G.CanAutoSkill = false
                            hrp.CFrame = CFrame.new(_G.RaidThanosFlyPos, targetHrp.Position)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                            return
                        end
                        if not fCd and now - _G.RaidLastThanosTime >= 0.5 then
                            _G.RaidLastThanosTime = now
                            _G.RaidThanosFSuccessCount = _G.RaidThanosFSuccessCount + 1
                            local ok, err = pcall(function() Action:FireServer(thanosEquipped.Name, "f") end)
                            if ok then
                            else
                                warn("[Bacon] ❌ Boss F fail: " .. tostring(err))
                            end
                        end
                        return
                    else
                        _G.CanAutoSkill = true
                        _G.RaidThanosFlyPos = nil
                        _G.RaidThanosSpamStartTime = 0
                        _G.RaidThanosFSuccessCount = 0
                        if _G.RaidCurrentTargetType ~= "Boss_Normal" then
                            _G.RaidCurrentTargetType = "Boss_Normal"
                        end
                        local methodFarm = Bacon_GetMethodFarm(_G.BACON_BOSS_HEIGHT)
                        hrp.CFrame = targetHrp.CFrame * methodFarm
                        hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        if now - _G.RaidLastEquip >= 0.5 then
                            _G.RaidLastEquip = now
                            EquipWeapon()
                        end
                        if now - _G.RaidLastAttack >= 0.15 then
                            _G.RaidLastAttack = now
                            local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                            if hs then AutoSkill() else Attack() end
                        end
                        return
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            if not _G.AutoRaidRunning then
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and hrp.Anchored and not workspace:FindFirstChild("Boss Fight") then
                    hrp.Anchored = false
                end
                if _G.RaidBP and _G.RaidBP.Parent then
                    StopRaidHover(hrp, true)
                end
                _G.RaidPhase = "IDLE"
            end
        end
    end)
    local CurrentSpawn = 1
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if not _G.Auto_BaconThief then return end
                local Spawns = workspace.MobSpawnGroup:GetChildren()
                local Spawn = Spawns[CurrentSpawn]
                if not Spawn then CurrentSpawn = 1; return end
                local ChestRef = Spawn:FindFirstChild("ChestRef", true)
                if ChestRef then
                    local Target
                    local Distance = 30
                    for _, Mob in ipairs(workspace.Mob:GetChildren()) do
                        if Mob:IsA("Model") and Mob.Name == "Bacon Thief"
                            and Mob:FindFirstChild("HumanoidRootPart")
                            and Mob:FindFirstChild("Humanoid")
                            and Mob.Humanoid.Health > 0 then
                            local Mag = (Mob.HumanoidRootPart.Position - ChestRef.Position).Magnitude
                            if Mag < Distance then
                                Distance = Mag
                                Target = Mob
                            end
                        end
                    end
                    if Target then
                        _G.CurrentFarmTarget = Target
                        Target.Humanoid.WalkSpeed = 0
                        Target.Humanoid.JumpPower = 0
                        _G.CanAutoSkill = true
                        EquipWeapon()
                        AutoSkill()
                        Attack()
                        Teleport(Target.HumanoidRootPart.CFrame * MethodFarm)
                    else
                        _G.CanAutoSkill = false
                        local Prompt = ChestRef:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if Prompt and Prompt.Parent and Prompt.ActionText == "Open" then
                            Teleport(ChestRef.CFrame * CFrame.new(0, 3, 0))
                            fireproximityprompt(Prompt)
                        else
                            CurrentSpawn = CurrentSpawn + 1
                        end
                    end
                else
                    CurrentSpawn = CurrentSpawn + 1
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if _G.Auto_Raid then
                    if game.PlaceId == MOON_PLACE_ID then
                        for _, v in pairs(workspace.Mob:GetChildren()) do
                            if v:IsA("Model")
                                and v:FindFirstChild("Humanoid")
                                and v:FindFirstChild("HumanoidRootPart")
                                and v.Humanoid.Health > 0 then
                                v.Humanoid.WalkSpeed = 0
                                v.Humanoid.JumpPower = 0
                                _G.CanAutoSkill = true
                                repeat
                                    task.wait()
                                    EquipWeapon(); AutoSkill(); Attack()
                                    Teleport(v.HumanoidRootPart.CFrame * MethodFarm)
                                until not _G.Auto_Raid or not v.Parent or v.Humanoid.Health <= 0
                                _G.CanAutoSkill = false
                            end
                        end
                    else
                        _G.CanAutoSkill = false
                        if workspace:FindFirstChild("TeleportMoonZone") then
                            Teleport(workspace:FindFirstChild("TeleportMoonZone").Hitbox:GetPivot() * CFrame.new(0, -8, 0))
                        else
                            if GetItemAmount("Space Ticket") >= 1 then
                                Teleport(workspace.NpcPrompt.GoMoon.HumanoidRootPart.CFrame * CFrame.new(0, 5, 0))
                                fireproximityprompt(workspace.NpcPrompt.GoMoon.HumanoidRootPart:FindFirstChildOfClass("ProximityPrompt"))
                            else
                                local Diamond = LocalPlayer:GetAttribute("Diamond") or 0
                                if Diamond >= 150 then
                                    ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "RandomItem", "x15")
                                else
                                    local quest = GetQuest_Level(tonumber(LocalPlayer:GetAttribute("Level")))
                                    if not quest then return end
                                    local Frame = GetQuestFrame()
                                    local Text = Frame.Title.Text or ""
                                    if LocalPlayer.PlayerGui.HUD.Main.Frame_Quest.Title.Text ~= quest.Monster then
                                        ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
                                    end
                                    if Frame.Visible and not string.find(Text, quest.Monster) then
                                        ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer("fire", nil, "Quest", "Cancel")
                                        repeat task.wait() until not Frame.Visible
                                    end
                                    if not Frame.Visible then
                                        local npc = quest.Quest:FindFirstChild("HumanoidRootPart")
                                        if npc then
                                            Teleport(npc.CFrame * MethodFarm)
                                            task.wait(0.3)
                                            local pro_xim = npc:FindFirstChildOfClass("ProximityPrompt")
                                            if pro_xim then fireproximityprompt(pro_xim) end
                                        end
                                    else
                                        for _, v in pairs(workspace.Mob:GetChildren()) do
                                            if v:IsA("Model") and v.Name == quest.Monster
                                                and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                                                local hrp = v:FindFirstChild("HumanoidRootPart")
                                                if hrp then
                                                    v.Humanoid.WalkSpeed = 0
                                                    v.Humanoid.JumpPower = 0
                                                    _G.CanAutoSkill = true
                                                    repeat
                                                        task.wait()
                                                        EquipWeapon(); AutoSkill(); Attack()
                                                        Teleport(hrp.CFrame * MethodFarm)
                                                    until not _G.Auto_Raid or v.Humanoid.Health <= 0
                                                    _G.CanAutoSkill = false
                                                end
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            xpcall(function()
                if not _G.Auto_Dungeon then return end
                local Player = game.Players.LocalPlayer
                local Character = Player.Character
                if not Character then return end
                local hum = Character:FindFirstChild("Humanoid")
                local hrp = Character:FindFirstChild("HumanoidRootPart")
                if not hum or not hrp then return end
                local HpPercent = (hum.Health / hum.MaxHealth) * 100
                if HpPercent < _G.HealthPercent then
                    hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y + 200, hrp.Position.Z)
                    task.wait(0.5)
                    return
                end
                local Dungeon
                local DungeonId = Character:GetAttribute("Dungeon")
                local GuiService = game:GetService("GuiService")
                local VirtualInputManager = game:GetService("VirtualInputManager")
                if Player.PlayerGui:FindFirstChild("WaveUI")
                    and Player.PlayerGui.WaveUI.AutoSkip.BackgroundColor3 == Color3.fromRGB(255, 69, 69) then
                    GuiService.SelectedObject = Player.PlayerGui.WaveUI.AutoSkip
                    task.wait(0.1)
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
                    task.wait(0.1)
                    GuiService.SelectedObject = nil
                end
                if DungeonId then
                    Dungeon = workspace.DungeonMap:FindFirstChild("Dungeon_" .. DungeonId)
                end
                if Dungeon then
                    local Target, MinDist = nil, math.huge
                    for _, Mob in ipairs(workspace.Mob:GetChildren()) do
                        if Mob:IsA("Model")
                            and Mob:FindFirstChild("Humanoid")
                            and Mob:FindFirstChild("HumanoidRootPart")
                            and Mob.Humanoid.Health > 0 then
                            local dist = (Mob.HumanoidRootPart.Position - Dungeon:GetPivot().Position).Magnitude
                            if dist <= 250 and dist < MinDist then
                                MinDist = dist
                                Target = Mob
                            end
                        end
                    end
                    if Target then
                        _G.CanAutoSkill = true
                        local tHrp = Target.HumanoidRootPart
                        Target.Humanoid.WalkSpeed = 0
                        Target.Humanoid.JumpPower = 0
                        local bp = hrp:FindFirstChild("DungeonBP")
                        if not bp then
                            bp = Instance.new("BodyPosition")
                            bp.Name = "DungeonBP"
                            bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                            bp.P = 100000
                            bp.D = 3000
                            bp.Parent = hrp
                        end
                        local targetPos = tHrp.Position + Vector3.new(0, _G.DungeonHeight or 25, 0)
                        bp.Position = targetPos
                        hrp.CFrame = CFrame.new(targetPos, tHrp.Position)
                        EquipWeapon()
                        AutoSkill()
                        Attack()
                    else
                        _G.CanAutoSkill = false
                        if hrp:FindFirstChild("DungeonBP") then
                            hrp.DungeonBP:Destroy()
                        end
                    end
                else
                    _G.CanAutoSkill = false
                    local TeleportZone = workspace:FindFirstChild("TeleportDungeonZone")
                    if TeleportZone and TeleportZone:FindFirstChild("Hitbox") then
                        hrp.CFrame = TeleportZone.Hitbox.CFrame
                    else
                        if GetItemAmount("Orb Dungeon") >= _G.Dungeon_UseValue then
                            local NPC = workspace.NpcPrompt["Open Dungeon"].HumanoidRootPart
                            hrp.CFrame = NPC.CFrame * CFrame.new(0, 5, 0)
                            game:GetService("ReplicatedStorage").Modules.NetworkFramework.NetworkEvent:FireServer(
                                "fire", nil, "SpawnDungeon", _G.Dungeon_UseValue
                            )
                        else
                            local Diamond = Player:GetAttribute("Diamond") or 0
                            if Diamond >= 150 then
                                game.ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                                    "fire", nil, "RandomItem", "x15"
                                )
                            else
                                local quest = GetQuest_Level(tonumber(Player:GetAttribute("Level")))
                                if not quest then return end
                                local Frame = GetQuestFrame()
                                local Text = Frame.Title.Text or ""
                                if Player.PlayerGui.HUD.Main.Frame_Quest.Title.Text ~= quest.Monster then
                                    game.ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                                        "fire", nil, "Quest", "Cancel"
                                    )
                                end
                                if Frame.Visible and not string.find(Text, quest.Monster) then
                                    game.ReplicatedStorage.Modules.NetworkFramework.NetworkEvent:FireServer(
                                        "fire", nil, "Quest", "Cancel"
                                    )
                                    repeat task.wait() until not Frame.Visible
                                end
                                if not Frame.Visible then
                                    local npc = quest.Quest:FindFirstChild("HumanoidRootPart")
                                    if npc then
                                        hrp.CFrame = npc.CFrame * MethodFarm
                                        task.wait(0.3)
                                        local pro = npc:FindFirstChildOfClass("ProximityPrompt")
                                        if pro then fireproximityprompt(pro) end
                                    end
                                else
                                    for _, v in ipairs(workspace.Mob:GetChildren()) do
                                        if v:IsA("Model") and v.Name == quest.Monster
                                            and v:FindFirstChild("Humanoid")
                                            and v:FindFirstChild("HumanoidRootPart")
                                            and v.Humanoid.Health > 0 then
                                            v.Humanoid.WalkSpeed = 0
                                            v.Humanoid.JumpPower = 0
                                            hrp.CFrame = v.HumanoidRootPart.CFrame * MethodFarm
                                            EquipWeapon()
                                            AutoSkill()
                                            Attack()
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end, function() end)
        end
    end)
    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                if not hud or not hud:FindFirstChild("Main") then return end
                local closeList = {
                    {_G.Auto_Dungeon, "Frame_DungeonItem"},
                    {_G.AutoRaidRunning, "Frame_RaidbossItem"}
                }
                for _, entry in ipairs(closeList) do
                    if entry[1] then
                        local fd = hud.Main:FindFirstChild(entry[2])
                        if fd and fd.Visible then
                            task.wait(2)
                            local closeBtn = fd:FindFirstChild("Close_") or fd:FindFirstChild("Close")
                                or fd:FindFirstChild("CloseButton") or fd:FindFirstChild("Exit")
                            if closeBtn then
                                pcall(function()
                                    if firesignal then firesignal(closeBtn.MouseButton1Click)
                                    else closeBtn:Activate() end
                                end)
                            else
                                fd.Visible = false
                            end
                        end
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            if _G.Auto_Farm_Level or _G.Auto_CraftWeapon or _G.Auto_Farm_Material
                or _G.Auto_FarmBoss_Automatically or _G.Auto_FarmBoss or _G.Auto_DuckAutomatically
                or _G.Auto_Duck or _G.Auto_Farm_Set or _G.Auto_Raid or _G.Auto_BaconThief
                or _G.Auto_Dungeon or _G.Auto_Piccolo or _G.Auto_DevilBoat or _G.Auto_Kraken then
                pcall(function()
                    local char = LocalPlayer.Character
                    local HRP = char and char:FindFirstChild("HumanoidRootPart")
                    if HRP then
                        HRP.AssemblyAngularVelocity = Vector3.zero
                        local Vel = HRP.AssemblyLinearVelocity
                        HRP.AssemblyLinearVelocity = Vector3.new(0, Vel.Y, 0)
                    end
                end)
            end
        end
    end)
    task.spawn(function()
        pcall(function()
            RunService.Stepped:Connect(function()
                if _G.Auto_Farm_Level or _G.Auto_CraftWeapon or _G.Auto_Farm_Material
                    or _G.Auto_FarmBoss_Automatically or _G.Auto_FarmBoss or _G.Auto_DuckAutomatically
                    or _G.Auto_Duck or _G.Auto_Farm_Set or _G.Auto_Raid or _G.Auto_BaconThief
                    or _G.Auto_Dungeon or _G.Auto_Piccolo or _G.Auto_DevilBoat or _G.Auto_Kraken then
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        if not hrp:FindFirstChild("BodyClip") then
                            local Noclip = Instance.new("BodyVelocity")
                            Noclip.Name = "BodyClip"
                            Noclip.Parent = hrp
                            Noclip.MaxForce = Vector3.new(100000, 100000, 100000)
                            Noclip.Velocity = Vector3.new(0, 0, 0)
                        end
                    end
                else
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if hrp and hrp:FindFirstChild("BodyClip") then
                        hrp.BodyClip:Destroy()
                    end
                end
            end)
        end)
    end)
    _G.AutoRaidDragon = false
    _G.DragonLastFireTime = 0
    _G.DragonLastAttack = 0
    _G.DragonLastEquip = 0
    _G.DragonEnterTime = 0
    _G.DragonPortalPhase = "IDLE"
    _G.DragonPortalStartTime = 0
    _G.DragonPortalFireLock = 0
    _G.DragonAlertTriggered = false
    _G.DragonSafeZoneActive = false
    _G.DragonLastSafeTP = 0
    _G.DragonSafeZonePart = nil
    _G.DragonBossDeadHandled = false
    _G.DragonThanosFSuccessCount = 0
    _G.DragonThanosSpamStartTime = 0
    _G.DragonThanosFlyPos = nil
    _G.DragonLastThanosTime = 0
    _G.DragonBuffUsed = false
    _G.DragonBuffFinishTime = 0
    _G.DragonHasThanosEquipped = false
    _G.DragonBuffSpamActive = false
    _G.DragonBuffFindAttempts = 0
    _G.DragonBuffSpamStartTime = 0
    _G.DragonBuffSpamFinishTime = 0
    _G.DragonFallbackBossName = nil
    _G.DragonFallbackType = nil
    _G.DragonFbBaconThanosStart = 0
    _G.DragonFbBaconThanosCount = 0
    _G.DragonFbBaconFiredDone = false
    _G.DragonFbLavaOriginPos = nil
    _G.DragonFbLavaWaiting = false
    _G.DragonFbLavaSurfacedTime = 0
    _G.DragonFbLavaThanosStart = 0
    _G.DragonFbLavaThanosCount = 0
    _G.DragonFbBaconWaiting = false
    _G.DragonFbBaconSafePos = nil
    _G.DragonFbBaconWaitBoss = nil
    _G.DragonFbLavaWaiting2 = false
    _G.DragonFbLavaSafePos = nil
    _G.DRAGON_AIM_HEIGHT = 25
    _G.DRAGON_MIN_FIRE_GAP = 3
    _G.DRAGON_PORTAL_TIMEOUT = 15
    _G.DRAGON_PORTAL_FIRE_LOCK = 5
    _G.DRAGON_SAFE_HEIGHT_FLY = 500
    _G.DRAGON_THANOS_COOLDOWN = 0.3
    _G.DRAGON_BUFF_COOLDOWN = 0.3
    _G.DRAGON_BUFF_LIST = {"Kaioken", "SSJ", "SSJ2", "SSJ3", "SSJG", "SSJB"}
    function Dragon_GetMethodFarm(height)
        height = height or _G.DRAGON_AIM_HEIGHT
        return CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-90), 0, 0)
    end
    function Dragon_FindThanosTool()
	    if not _G.UseThanosF then return nil, "none" end
        local char = LocalPlayer.Character
        if not char then return nil, "character" end
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name == "thanos" or name:find("thanos") then
                    return tool, "character"
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, tool in ipairs(bp:GetChildren()) do
                if tool:IsA("Tool") then
                    local name = tool.Name:lower()
                    if name == "thanos" or name:find("thanos") then
                        return tool, "backpack"
                    end
                end
            end
        end
        return nil, "none"
    end
    function Dragon_FindBuffTool()
        local char = LocalPlayer.Character
        if not char then return nil, nil end
        for _, buffName in ipairs(_G.DRAGON_BUFF_LIST) do
            for _, tool in ipairs(char:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                    return tool, buffName
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, buffName in ipairs(_G.DRAGON_BUFF_LIST) do
                for _, tool in ipairs(bp:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                        return tool, buffName
                    end
                end
            end
        end
        return nil, nil
    end
    function Dragon_EnsureThanosEquipped()
        local char = LocalPlayer.Character
        if not char then return nil end
        local tool, location = Dragon_FindThanosTool()
        if not tool then return nil end
        if location == "character" then
            _G.DragonHasThanosEquipped = true
            return tool
        end
        local hum = char:FindFirstChild("Humanoid")
        if hum then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.2)
            for _, t in ipairs(char:GetChildren()) do
                if t:IsA("Tool") and t.Name:lower():find("thanos") then
                    _G.DragonHasThanosEquipped = true
                    return t
                end
            end
        end
        return nil
    end
    function Dragon_TryUseThanosF(hrp)
        if not hrp then return "no_tool" end
        local char = LocalPlayer.Character
        if not char then return "no_tool" end
        local thanosTool = nil
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name == "thanos" or name:find("thanos") then
                    thanosTool = tool
                    break
                end
            end
        end
        if not thanosTool then return "no_tool" end
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        local main = hud and hud:FindFirstChild("Main")
        local skillList = main and main:FindFirstChild("Frame_SkillList_Thanos")
        if skillList then
            local border = skillList:FindFirstChild("Border")
            local mainFrame = border and border:FindFirstChild("Main")
            local fFrame = mainFrame and mainFrame:FindFirstChild("F")
            if fFrame then
                local readyLabel = fFrame:FindFirstChild("Ready")
                local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                local isUnready = readyLabel and readyLabel.Text == "UnReady"
                local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                if isUnready or isCooldownVisible then return "cooldown" end
            end
        end
        task.wait(0.3)
        if Action then
            pcall(function() Action:FireServer(thanosTool.Name, "f") end)
            task.wait(0.3)
            return "success"
        end
        return "no_tool"
    end
    function Dragon_OnAlert(text)
        if not text then return end
        local lower = text:lower()
        if lower:find("gathering power", 1, true) then
        end
        if lower:find("hide in the green zone", 1, true) or lower:find("green zone", 1, true) then
            if not _G.DragonAlertTriggered then
                _G.DragonAlertTriggered = true
            end
        end
    end
    function Dragon_HookText(container)
        for _, obj in ipairs(container:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                Dragon_OnAlert(obj.Text)
                obj:GetPropertyChangedSignal("Text"):Connect(function()
                    Dragon_OnAlert(obj.Text)
                end)
            end
        end
    end
    function Dragon_GetBoss()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return nil, nil, nil end
        local dragonFolder = bf:FindFirstChild("Dragon")
        if not dragonFolder then return nil, nil, nil end
        local bossModel = dragonFolder:FindFirstChild("Dragon Boss")
        if not bossModel then return nil, nil, nil end
        local bossHrp = bossModel:FindFirstChild("HumanoidRootPart")
        local bossHum = bossModel:FindFirstChild("Humanoid")
        if bossHrp and bossHum then return bossModel, bossHrp, bossHum end
        return nil, nil, nil
    end
    function Dragon_IsSafeZoneColor(c)
        return math.abs(c.R - 0.27) < 0.05
            and math.abs(c.G - 1.00) < 0.05
            and math.abs(c.B - 0.55) < 0.05
    end
    function Dragon_FindSafeZone()
        if _G.DragonSafeZonePart and _G.DragonSafeZonePart.Parent then
            return _G.DragonSafeZonePart
        end
        local vfx = workspace:FindFirstChild("VFX")
        if not vfx then return nil end
        local bestPart, bestY = nil, math.huge
        for _, obj in ipairs(vfx:GetChildren()) do
            if obj:IsA("BasePart") and obj.Name == "Part" then
                if Dragon_IsSafeZoneColor(obj.Color) then
                    if obj.Position.Y < bestY then
                        bestY = obj.Position.Y
                        bestPart = obj
                    end
                end
            end
        end
        if bestPart then
            _G.DragonSafeZonePart = bestPart
            return bestPart
        end
        return nil
    end
    function Dragon_CloseFrame(frame)
        if not frame then return false end
        local closeBtn = frame:FindFirstChild("Close_")
        if not closeBtn then
            closeBtn = frame:FindFirstChild("Close") or frame:FindFirstChild("CloseButton")
                or frame:FindFirstChild("Exit")
                or frame:FindFirstChildWhichIsA("ImageButton", true)
                or frame:FindFirstChildWhichIsA("TextButton", true)
        end
        if closeBtn then
            pcall(function()
                if firesignal then firesignal(closeBtn.MouseButton1Click) end
            end)
            return true
        end
        pcall(function() frame.Visible = false end)
        return true
    end
    function Dragon_GetAnyBoss()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return nil, nil, nil, nil end
        local baconFolder = bf:FindFirstChild("Bacon of Grudge")
        if baconFolder then
            local a1 = baconFolder:FindFirstChild("ArmorBall1")
            local a2 = baconFolder:FindFirstChild("ArmorBall2")
            local bb = baconFolder:FindFirstChild("Boss Bacon Sad")
            local a1A = a1 and a1:FindFirstChild("Humanoid") and a1.Humanoid.Health > 0
            local a2A = a2 and a2:FindFirstChild("Humanoid") and a2.Humanoid.Health > 0
            local bbA = bb and bb:FindFirstChild("Humanoid") and bb.Humanoid.Health > 0
            if a1A then return a1, a1.HumanoidRootPart, a1.Humanoid, "Bacon" end
            if a2A then return a2, a2.HumanoidRootPart, a2.Humanoid, "Bacon" end
            if bbA then return bb, bb.HumanoidRootPart, bb.Humanoid, "Bacon" end
        end
        local lavaFolder = bf:FindFirstChild("LavaTitan")
        if lavaFolder then
            for _, obj in ipairs(lavaFolder:GetChildren()) do
                if obj:IsA("Model") then
                    local hum = obj:FindFirstChild("Humanoid")
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 then
                        return obj, hrp, hum, "Lava"
                    end
                end
            end
        end
        for _, obj in ipairs(bf:GetDescendants()) do
            if obj:IsA("Model") then
                local hum = obj:FindFirstChild("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local n = obj.Name:lower()
                    if n:find("boss") or n:find("titan") or n:find("dragon") or n:find("bacon") then
                        return obj, hrp, hum, "Generic"
                    end
                end
            end
        end
        return nil, nil, nil, nil
    end
    function Dragon_OpenPortal()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        if tick() < _G.DragonPortalFireLock then return false end
        local bf = workspace:FindFirstChild("Boss Fight")
        if bf and bf:FindFirstChild("Dragon") then
            _G.DragonPortalPhase = "IDLE"
            return true
        end
        if not _G.DragonBuffUsed then
            local tool, buffName = Dragon_FindBuffTool()
            if tool then
                _G.DragonBuffUsed = true
                _G.DragonBuffSpamActive = true
                _G.DragonBuffFindAttempts = 0
                task.spawn(function()
                    local startTime = tick()
                    local lastFTime = 0
                    while _G.DragonBuffSpamActive and tick() - startTime < 15 do
                        local now = tick()
                        if now - lastFTime >= _G.DRAGON_BUFF_COOLDOWN then
                            lastFTime = now
                            local c = LocalPlayer.Character
                            if not c then break end
                            local currentTool = nil
                            for _, t in ipairs(c:GetChildren()) do
                                if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                                    currentTool = t
                                    break
                                end
                            end
                            if not currentTool then
                                local bp = LocalPlayer:FindFirstChild("Backpack")
                                if bp then
                                    for _, t in ipairs(bp:GetChildren()) do
                                        if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                                            c.Humanoid:EquipTool(t)
                                            task.wait(0.3)
                                            currentTool = t
                                            break
                                        end
                                    end
                                end
                            end
                            if not currentTool then break end
                            local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                            local main = hud and hud:FindFirstChild("Main")
                            local skillList = main and main:FindFirstChild("Frame_SkillList_" .. buffName)
                            local fOnCooldown = false
                            if skillList then
                                local border = skillList:FindFirstChild("Border")
                                local mainFrame = border and border:FindFirstChild("Main")
                                local fFrame = mainFrame and mainFrame:FindFirstChild("F")
                                if fFrame then
                                    local readyLabel = fFrame:FindFirstChild("Ready")
                                    local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                                    local isUnready = readyLabel and readyLabel.Text == "UnReady"
                                    local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                                    if isUnready or isCooldownVisible then fOnCooldown = true end
                                end
                            end
                            if fOnCooldown then break end
                            if Action then
                                pcall(function() Action:FireServer(currentTool.Name, "f") end)
                            end
                        end
                        task.wait(0.1)
                    end
                    _G.DragonBuffSpamActive = false
                    task.wait(0.3)
                    _G.DragonBuffFinishTime = tick()
                end)
                return false
            else
                _G.DragonBuffFindAttempts = (_G.DragonBuffFindAttempts or 0) + 1
                if _G.DragonBuffFindAttempts >= 10 then
                    _G.DragonBuffUsed = true
                    _G.DragonBuffSpamActive = false
                    _G.DragonBuffFinishTime = tick()
                else
                    return false
                end
            end
        end
        if _G.DragonBuffFinishTime == 0 then return false end
        if tick() - _G.DragonBuffFinishTime < 0.3 then return false end
        local tz = workspace:FindFirstChild("TeleportBossFightZone")
        if tz and tz:FindFirstChild("Hitbox") then
            if _G.DragonPortalPhase ~= "ENTERED" then
                hrp.CFrame = tz.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.DragonEnterTime = tick()
                _G.DragonPortalPhase = "ENTERED"
                _G.DragonPortalFireLock = tick() + _G.DRAGON_PORTAL_FIRE_LOCK
            end
            return true
        end
        if _G.DragonPortalPhase == "IDLE" then
            if tick() - _G.DragonLastFireTime >= _G.DRAGON_MIN_FIRE_GAP then
                _G.DragonLastFireTime = tick()
                _G.DragonPortalPhase = "GUI_OPENING"
                _G.DragonPortalStartTime = tick()
                local ok, name = _G.SummonRaidBoss("Dragon")
                if ok then
                else
                    _G.DragonPortalPhase = "IDLE"
                end
                return true
            end
        end
        if _G.DragonPortalPhase == "GUI_OPENING" then
            local tz2 = workspace:FindFirstChild("TeleportBossFightZone")
            if tz2 and tz2:FindFirstChild("Hitbox") then
                hrp.CFrame = tz2.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.DragonEnterTime = tick()
                _G.DragonPortalPhase = "ENTERED"
                _G.DragonPortalFireLock = tick() + _G.DRAGON_PORTAL_FIRE_LOCK
                return true
            end
            if tick() - _G.DragonPortalStartTime > 5 then
                _G.DragonPortalPhase = "IDLE"
            end
            return true
        end
        if _G.DragonPortalPhase == "WAITING" then
            local elapsed = tick() - _G.DragonPortalStartTime
            local tz3 = workspace:FindFirstChild("TeleportBossFightZone")
            if tz3 and tz3:FindFirstChild("Hitbox") then
                hrp.CFrame = tz3.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.DragonEnterTime = tick()
                _G.DragonPortalPhase = "ENTERED"
                _G.DragonPortalFireLock = tick() + _G.DRAGON_PORTAL_FIRE_LOCK
                return true
            end
            if bf and bf:FindFirstChild("Dragon") then
                _G.DragonPortalPhase = "ENTERED"
                _G.DragonEnterTime = tick()
                _G.DragonPortalFireLock = tick() + _G.DRAGON_PORTAL_FIRE_LOCK
                return true
            end
            if elapsed > _G.DRAGON_PORTAL_TIMEOUT then
                _G.DragonPortalPhase = "IDLE"
                _G.DragonLastFireTime = 0
            end
            return true
        end
        return false
    end
    Dragon_HookText(LocalPlayer.PlayerGui)
    LocalPlayer.PlayerGui.DescendantAdded:Connect(function(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            task.wait(0.1)
            Dragon_OnAlert(obj.Text)
            obj:GetPropertyChangedSignal("Text"):Connect(function()
                Dragon_OnAlert(obj.Text)
            end)
        end
    end)
    function Dragon_FallbackSmart(bossModel, bossHrp, bossHum, bossType, myHrp)
        if not bossModel or not bossHrp or not bossHum or not myHrp then return end
        _G.DragonBuffSpamActive = false
        local now = tick()
        if _G.DragonFallbackBossName ~= bossModel.Name then
            _G.DragonFallbackBossName = bossModel.Name
        end
        if _G.DragonFallbackType ~= bossType then
            _G.DragonFallbackType = bossType
        end
        bossHum.WalkSpeed = 0
        bossHum.JumpPower = 0
        if bossType == "Bacon" then
            local isArmorBall = bossModel.Name:find("ArmorBall") ~= nil
            if _G.DragonFbBaconLastBossName ~= bossModel.Name then
                _G.DragonFbBaconLastBossName = bossModel.Name
                if not isArmorBall then
                    if _G.DragonFbBaconWaiting and _G.DragonFbBaconWaitBossName ~= bossModel.Name then
                        _G.DragonFbBaconWaiting = false
                        _G.DragonFbBaconSafePos = nil
                    end
                end
            end
            if isArmorBall then
                _G.DragonFbBaconThanosStart = 0
                _G.DragonFbBaconFiredDone = false
                _G.DragonFbBaconWaiting = false
                _G.DragonFbBaconSafePos = nil
                local mF = Dragon_GetMethodFarm(25)
                myHrp.CFrame = bossHrp.CFrame * mF
                myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                myHrp.AssemblyAngularVelocity = Vector3.zero
                if now - _G.DragonLastEquip >= 0.5 then
                    _G.DragonLastEquip = now
                    EquipWeapon()
                end
                if now - _G.DragonLastAttack >= 0.15 then
                    _G.DragonLastAttack = now
                    local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                    if hs then AutoSkill() else Attack() end
                end
                return
            end
            local hpPct = (bossHum.Health / bossHum.MaxHealth) * 100
            if _G.DragonFbBaconWaitBoss ~= bossModel.Name then
                _G.DragonFbBaconWaitBoss = bossModel.Name
                _G.DragonFbBaconWaiting = false
                _G.DragonFbBaconSafePos = nil
                _G.DragonFbBaconThanosStart = 0
                _G.DragonFbBaconFiredDone = false
            end
            if hpPct <= 50 then
                if _G.DragonFbBaconWaiting then
                    if _G.DragonFbBaconSafePos then
                        myHrp.CFrame = CFrame.new(_G.DragonFbBaconSafePos, bossHrp.Position)
                        myHrp.AssemblyLinearVelocity = Vector3.zero
                        myHrp.AssemblyAngularVelocity = Vector3.zero
                    end
                    return
                end
                if not Dragon_FindThanosTool() then
                    _G.CanAutoSkill = true
                    _G.DragonFbBaconThanosStart = 0
                    local mF = Dragon_GetMethodFarm(_G.BaconBossHeight or 55)
                    myHrp.CFrame = bossHrp.CFrame * mF
                    myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.DragonLastEquip >= 0.5 then
                        _G.DragonLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.DragonLastAttack >= 0.15 then
                        _G.DragonLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                _G.CanAutoSkill = false
                if _G.DragonFbBaconThanosStart == 0 then
                    _G.DragonFbBaconThanosStart = now
                    _G.DragonFbBaconThanosCount = 0
                end
                local thanosTool = Dragon_EnsureThanosEquipped()
                if not thanosTool then return end
                local tPos = bossHrp.Position + Vector3.new(0, _G.BaconBossHeight or 55, 0)
                myHrp.CFrame = CFrame.new(tPos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local sl = main and main:FindFirstChild("Frame_SkillList_Thanos")
                local fCd = false
                if sl then
                    local b = sl:FindFirstChild("Border")
                    local mf = b and b:FindFirstChild("Main")
                    local fF = mf and mf:FindFirstChild("F")
                    if fF then
                        local rd = fF:FindFirstChild("Ready")
                        local cd = fF:FindFirstChild("CooldownFrame")
                        if (rd and rd.Text == "UnReady") or (cd and cd.Visible) then fCd = true end
                    end
                end
                if fCd and _G.DragonFbBaconThanosCount > 0 then
                    if not _G.DragonFbBaconWaiting then
                        _G.DragonFbBaconWaiting = true
                        _G.CanAutoSkill = false
                        _G.DragonFbBaconSafePos = Vector3.new(
                            myHrp.Position.X,
                            bossHrp.Position.Y + 120,
                            myHrp.Position.Z
                        )
                    end
                    myHrp.CFrame = CFrame.new(_G.DragonFbBaconSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
                if not fCd and now - _G.DragonLastThanosTime >= 0.5 then
                    _G.DragonLastThanosTime = now
                    _G.DragonFbBaconThanosCount = _G.DragonFbBaconThanosCount + 1
                    local ok, err = pcall(function() Action:FireServer(thanosTool.Name, "f") end)
                    if ok then
                    else
                        warn("[Dragon] ❌ Bacon F fail: " .. tostring(err))
                    end
                end
                return
            else
                _G.CanAutoSkill = true
                _G.DragonFbBaconThanosStart = 0
                _G.DragonFbBaconFiredDone = false
                local mF = Dragon_GetMethodFarm(_G.BaconBossHeight or 55)
                myHrp.CFrame = bossHrp.CFrame * mF
                myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                myHrp.AssemblyAngularVelocity = Vector3.zero
                if now - _G.DragonLastEquip >= 0.5 then
                    _G.DragonLastEquip = now
                    EquipWeapon()
                end
                if now - _G.DragonLastAttack >= 0.15 then
                    _G.DragonLastAttack = now
                    local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                    if hs then AutoSkill() else Attack() end
                end
                return
            end
        end
        if bossType == "Lava" then
            local now2 = tick()
            if not _G.DragonFbLavaOriginPos then
                _G.DragonFbLavaOriginPos = bossHrp.Position
            end
            if _G.DragonFbLavaWaiting2 then
                if _G.DragonFbLavaSafePos then
                    myHrp.CFrame = CFrame.new(_G.DragonFbLavaSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                end
                return
            end
            local bossY = bossHrp.Position.Y
            local bossUnderLava = bossY < _G.LAVA_UNDER_LAVA_Y
            if bossUnderLava then
                if not _G.DragonFbLavaWaiting then
                    _G.DragonFbLavaWaiting = true
                    _G.DragonFbLavaSurfacedTime = 0
                end
                _G.CanAutoSkill = false
                local originPos = _G.DragonFbLavaOriginPos or bossHrp.Position
                local safePos = originPos + Vector3.new(0, _G.LAVA_AIM_HEIGHT, 0)
                myHrp.CFrame = CFrame.new(safePos, originPos)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                return
            else
                if _G.DragonFbLavaWaiting then
                    if _G.DragonFbLavaSurfacedTime == 0 then
                        _G.DragonFbLavaSurfacedTime = now2
                    end
                    if now2 - _G.DragonFbLavaSurfacedTime < _G.LAVA_SURFACE_DELAY then
                        _G.CanAutoSkill = false
                        local originPos = _G.DragonFbLavaOriginPos or bossHrp.Position
                        local safePos = originPos + Vector3.new(0, _G.LAVA_AIM_HEIGHT, 0)
                        myHrp.CFrame = CFrame.new(safePos, originPos)
                        myHrp.AssemblyLinearVelocity = Vector3.zero
                        myHrp.AssemblyAngularVelocity = Vector3.zero
                        return
                    end
                    _G.DragonFbLavaWaiting = false
                    _G.DragonFbLavaSurfacedTime = 0
                end
            end
            local hpPct2 = (bossHum.Health / bossHum.MaxHealth) * 100
            if hpPct2 <= 50 then
                if not Dragon_FindThanosTool() then
                    _G.CanAutoSkill = true
                    _G.DragonFbLavaThanosStart = 0
                    local mF = Dragon_GetMethodFarm(25)
                    myHrp.CFrame = bossHrp.CFrame * mF
                    myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    if now2 - _G.DragonLastEquip >= 0.5 then
                        _G.DragonLastEquip = now2
                        EquipWeapon()
                    end
                    if now2 - _G.DragonLastAttack >= 0.15 then
                        _G.DragonLastAttack = now2
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                _G.CanAutoSkill = false
                local thanosTool2 = Dragon_EnsureThanosEquipped()
                if not thanosTool2 then return end
                if _G.DragonFbLavaThanosStart == 0 then
                    _G.DragonFbLavaThanosStart = now2
                    _G.DragonFbLavaThanosCount = 0
                end
                local hud2 = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main2 = hud2 and hud2:FindFirstChild("Main")
                local sl2 = main2 and main2:FindFirstChild("Frame_SkillList_Thanos")
                local fCd2 = false
                if sl2 then
                    local b2 = sl2:FindFirstChild("Border")
                    local mf2 = b2 and b2:FindFirstChild("Main")
                    local fF2 = mf2 and mf2:FindFirstChild("F")
                    if fF2 then
                        local rd2 = fF2:FindFirstChild("Ready")
                        local cd2 = fF2:FindFirstChild("CooldownFrame")
                        if (rd2 and rd2.Text == "UnReady") or (cd2 and cd2.Visible) then fCd2 = true end
                    end
                end
                if fCd2 and _G.DragonFbLavaThanosCount > 0 then
                    if not _G.DragonFbLavaWaiting2 then
                        _G.DragonFbLavaWaiting2 = true
                        _G.DragonFbLavaSafePos = Vector3.new(
                            myHrp.Position.X,
                            bossHrp.Position.Y + 300,
                            myHrp.Position.Z
                        )
                    end
                    myHrp.CFrame = CFrame.new(_G.DragonFbLavaSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
                local bossPos2 = bossHrp.Position
                local targetPos2 = bossPos2 + Vector3.new(0, 25, 0)
                myHrp.CFrame = CFrame.new(targetPos2, bossPos2)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                if not fCd2 and now2 - _G.DragonLastThanosTime >= 0.3 then
                    _G.DragonLastThanosTime = now2
                    _G.DragonFbLavaThanosCount = _G.DragonFbLavaThanosCount + 1
                    local ok2, err2 = pcall(function() Action:FireServer(thanosTool2.Name, "f") end)
                    if ok2 then
                    else
                        warn("[Dragon] ❌ Lava F fail: " .. tostring(err2))
                    end
                end
                return
            else
                _G.CanAutoSkill = true
                _G.DragonFbLavaThanosStart = 0
                _G.DragonFbLavaThanosCount = 0
            end
            local mF = Dragon_GetMethodFarm(25)
            myHrp.CFrame = bossHrp.CFrame * mF
            myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
            myHrp.AssemblyAngularVelocity = Vector3.zero
            if now2 - _G.DragonLastEquip >= 0.5 then
                _G.DragonLastEquip = now2
                EquipWeapon()
            end
            if now2 - _G.DragonLastAttack >= 0.15 then
                _G.DragonLastAttack = now2
                local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                if hs then AutoSkill() else Attack() end
            end
            return
        end
        local mF = Dragon_GetMethodFarm(25)
        myHrp.CFrame = bossHrp.CFrame * mF
        myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
        myHrp.AssemblyAngularVelocity = Vector3.zero
        if now - _G.DragonLastEquip >= 0.5 then
            _G.DragonLastEquip = now
            EquipWeapon()
        end
        if now - _G.DragonLastAttack >= 0.15 then
            _G.DragonLastAttack = now
            local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
            if hs then AutoSkill() else Attack() end
        end
    end
    LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(1)
        if not _G.AutoRaidDragon then return end
        _G.DragonBuffUsed = false
        _G.DragonBuffFinishTime = 0
        _G.DragonBuffSpamActive = false
        _G.DragonBuffFindAttempts = 0
        _G.DragonPortalPhase = "IDLE"
        _G.DragonPortalFireLock = 0
        _G.DragonEnterTime = 0
        _G.DragonBossDeadHandled = false
        _G.DragonAlertTriggered = false
        _G.DragonSafeZoneActive = false
        _G.DragonSafeZonePart = nil
        _G.DragonThanosFlyPos = nil
        _G.DragonThanosSpamStartTime = 0
        _G.DragonThanosFSuccessCount = 0
        _G.DragonFallbackBossName = nil
        _G.DragonFallbackType = nil
        _G.DragonFbBaconThanosStart = 0
        _G.DragonFbBaconFiredDone = false
        _G.DragonFbLavaOriginPos = nil
        _G.DragonFbLavaWaiting = false
        _G.DragonFbLavaSurfacedTime = 0
        _G.DragonFbLavaThanosStart = 0
        _G.DragonFbLavaThanosCount = 0
        _G.DragonFbBaconWaiting = false
        _G.DragonFbBaconSafePos = nil
        _G.DragonFbLavaWaiting2 = false
        _G.DragonFbLavaSafePos = nil
        _G.DragonFbBaconWaitBoss = nil
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if not _G.AutoRaidDragon then
                    _G.DragonPortalPhase = "IDLE"
                    _G.DragonAlertTriggered = false
                    _G.DragonSafeZoneActive = false
                    _G.DragonSafeZonePart = nil
                    _G.DragonBossDeadHandled = false
                    _G.DragonThanosFSuccessCount = 0
                    _G.DragonThanosSpamStartTime = 0
                    _G.DragonThanosFlyPos = nil
                    _G.DragonBuffUsed = false
                    _G.DragonBuffFinishTime = 0
                    _G.DragonBuffSpamActive = false
                    _G.DragonBuffFindAttempts = 0
                    _G.DragonHasThanosEquipped = false
                    _G.DragonFallbackBossName = nil
                    _G.DragonFallbackType = nil
                    _G.DragonFbBaconThanosStart = 0
                    _G.DragonFbBaconFiredDone = false
                    _G.DragonFbLavaOriginPos = nil
                    _G.DragonFbLavaWaiting = false
                    _G.DragonFbLavaSurfacedTime = 0
                    _G.DragonFbLavaThanosStart = 0
                    _G.DragonFbLavaThanosCount = 0
                    _G.DragonFbBaconWaiting = false
                    _G.DragonFbBaconSafePos = nil
                    _G.DragonFbLavaWaiting2 = false
                    _G.DragonFbLavaSafePos = nil
                    _G.DragonFbBaconWaitBoss = nil
                    return
                end
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChild("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hum or not hrp or hum.Health <= 0 then return end
                local bossModel, bossHrp, bossHum = Dragon_GetBoss()
                if not bossModel or not bossHrp or not bossHum then
                    local anyBoss, anyHrp, anyHum, anyType = Dragon_GetAnyBoss()
                    if anyBoss and anyHrp and anyHum then
                        Dragon_FallbackSmart(anyBoss, anyHrp, anyHum, anyType, hrp)
                        return
                    end
                    _G.DragonFallbackBossName = nil
                    _G.DragonFallbackType = nil
                    if _G.DragonPortalPhase ~= "ENTERED" then
                        Dragon_OpenPortal()
                    end
                    return
                end
                if _G.DragonFallbackBossName then
                    _G.DragonFallbackBossName = nil
                    _G.DragonFallbackType = nil
                    _G.DragonFbBaconThanosStart = 0
                    _G.DragonFbBaconFiredDone = false
                    _G.DragonFbLavaOriginPos = nil
                    _G.DragonFbLavaWaiting = false
                    _G.DragonFbLavaSurfacedTime = 0
                    _G.DragonFbLavaThanosStart = 0
                    _G.DragonFbLavaThanosCount = 0
                    _G.DragonFbBaconWaiting = false
                    _G.DragonFbBaconSafePos = nil
                    _G.DragonFbLavaWaiting2 = false
                    _G.DragonFbLavaSafePos = nil
                end
                if bossHum.Health <= 0 then
                    if not _G.DragonBossDeadHandled then
                        _G.DragonBossDeadHandled = true
                        _G.DragonPortalPhase = "IDLE"
                        _G.DragonPortalFireLock = tick() + _G.DRAGON_PORTAL_FIRE_LOCK
                        _G.DragonAlertTriggered = false
                        _G.DragonSafeZoneActive = false
                        _G.DragonSafeZonePart = nil
                        _G.DragonThanosFlyPos = nil
                        _G.DragonThanosSpamStartTime = 0
                        _G.DragonThanosFSuccessCount = 0
                        _G.DragonBuffUsed = false
                        _G.DragonBuffFinishTime = 0
                        _G.DragonBuffSpamActive = false
                        task.spawn(function()
                            local startTime = tick()
                            local clicked = false
                            while tick() - startTime < 5 do
                                task.wait(0.2)
                                if clicked then break end
                                pcall(function()
                                    local hud3 = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                                    local main3 = hud3 and hud3:FindFirstChild("Main")
                                    if not main3 then return end
                                    local rewardFrame = main3:FindFirstChild("Frame_RaidbossItem")
                                        or main3:FindFirstChild("Frame_RaidBossItem")
                                        or main3:FindFirstChild("Frame_RaidBoss")
                                        or main3:FindFirstChild("Frame_Raidboss")
                                    if rewardFrame and rewardFrame.Visible then
                                        local cb = rewardFrame:FindFirstChild("Close_")
                                            or rewardFrame:FindFirstChild("Close")
                                            or rewardFrame:FindFirstChild("CloseButton")
                                        if cb then
                                            pcall(function()
                                                if firesignal then firesignal(cb.MouseButton1Click)
                                                else cb:Activate() end
                                            end)
                                        end
                                        task.wait(0.2)
                                        if rewardFrame.Visible then
                                            pcall(function() rewardFrame.Visible = false end)
                                        end
                                        clicked = true
                                    end
                                end)
                            end
                        end)
                    end
                    return
                end
                _G.DragonBossDeadHandled = false
                if _G.DragonEnterTime == 0 then _G.DragonEnterTime = tick() end
                bossHum.WalkSpeed = 0
                bossHum.JumpPower = 0
                local now = tick()
                local safePart = Dragon_FindSafeZone()
                if safePart then
                    if not _G.DragonSafeZoneActive then
                        _G.DragonSafeZoneActive = true
                    end
                    local safePos = safePart.Position + Vector3.new(0, _G.DRAGON_SAFE_HEIGHT_FLY, 0)
                    hrp.CFrame = CFrame.new(safePos, bossHrp.Position)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    return
                else
                    if _G.DragonSafeZoneActive then
                        _G.DragonSafeZoneActive = false
                        _G.DragonSafeZonePart = nil
                    end
                end
                local hpPercent = (bossHum.Health / bossHum.MaxHealth) * 100
                local isThanosPriority = hpPercent <= 50
                if isThanosPriority then
                    if not Dragon_FindThanosTool() then
                        _G.CanAutoSkill = true
                        if not _G.DragonBuffSpamActive then
                            local methodFarm = Dragon_GetMethodFarm(_G.DRAGON_AIM_HEIGHT)
                            hrp.CFrame = bossHrp.CFrame * methodFarm
                            hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                            hrp.AssemblyAngularVelocity = Vector3.zero
                            if now - _G.DragonLastAttack >= 0.15 then
                                _G.DragonLastAttack = now
                                local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                                if hs then AutoSkill() else Attack() end
                            end
                        end
                        return
                    end
                    _G.CanAutoSkill = false
                    local thanosEquipped = Dragon_EnsureThanosEquipped()
                    if not thanosEquipped then return end
                    if _G.DragonThanosSpamStartTime == 0 then
                        _G.DragonThanosSpamStartTime = now
                        _G.DragonThanosFSuccessCount = 0
                    end
                    local bossPos = bossHrp.Position
                    local targetPos = bossPos + Vector3.new(0, _G.DRAGON_AIM_HEIGHT, 0)
                    hrp.CFrame = CFrame.new(targetPos, bossPos)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                    local main = hud and hud:FindFirstChild("Main")
                    local skillList = main and main:FindFirstChild("Frame_SkillList_Thanos")
                    local fOnCooldown = false
                    if skillList then
                        local border = skillList:FindFirstChild("Border")
                        local mainFrame = border and border:FindFirstChild("Main")
                        local fFrame = mainFrame and mainFrame:FindFirstChild("F")
                        if fFrame then
                            local readyLabel = fFrame:FindFirstChild("Ready")
                            local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                            local isUnready = readyLabel and readyLabel.Text == "UnReady"
                            local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                            if isUnready or isCooldownVisible then fOnCooldown = true end
                        end
                    end
                    if fOnCooldown and _G.DragonThanosFSuccessCount > 0 then
                        if not _G.DragonThanosFlyPos then
                            _G.DragonThanosFlyPos = Vector3.new(
                                hrp.Position.X,
                                bossHrp.Position.Y + _G.DRAGON_SAFE_HEIGHT_FLY,
                                hrp.Position.Z
                            )
                            _G.CanAutoSkill = false
                        end
                        hrp.CFrame = CFrame.new(_G.DragonThanosFlyPos, bossHrp.Position)
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        return
                    end
                    if not fOnCooldown and now - _G.DragonLastThanosTime >= 0.5 then
                        _G.DragonLastThanosTime = now
                        local result = Dragon_TryUseThanosF(hrp)
                        if result == "success" then
                            _G.DragonThanosFSuccessCount = _G.DragonThanosFSuccessCount + 1
                            if _G.DragonThanosFSuccessCount <= 5
                                or _G.DragonThanosFSuccessCount % 5 == 0 then
                            end
                        end
                    end
                    return
                else
                    _G.CanAutoSkill = true
                    if _G.DragonThanosFlyPos then _G.DragonThanosFlyPos = nil end
                    _G.DragonThanosSpamStartTime = 0
                    _G.DragonThanosFSuccessCount = 0
                end
                if not _G.DragonBuffSpamActive then
                    local methodFarm = Dragon_GetMethodFarm(_G.DRAGON_AIM_HEIGHT)
                    hrp.CFrame = bossHrp.CFrame * methodFarm
                    hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.DragonLastEquip >= 0.5 then
                        _G.DragonLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.DragonLastAttack >= 0.15 then
                        _G.DragonLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait(0.3) do
            pcall(function()
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                if not hud then return end
                local main = hud:FindFirstChild("Main")
                if not main then return end
                local REWARD_FRAMES = {
                    "Frame_RaidbossItem", "Frame_RaidBossItem", "Frame_RaidBoss",
                    "Frame_Raidboss", "Frame_DungeonItem", "Frame_CompactRandom",
                    "Frame_RandomItem", "Frame_Guarantee",
                }
                for _, name in ipairs(REWARD_FRAMES) do
                    local frame = main:FindFirstChild(name)
                    if frame and frame.Visible then
                        local shouldClose = false
                        local titleLabel = frame:FindFirstChild("TitleLabel")
                        if titleLabel and titleLabel.Text then
                            local t = titleLabel.Text:lower()
                            if t:find("victory") or t:find("defeat") or t:find("reward") then
                                shouldClose = true
                            end
                        end
                        if name == "Frame_CompactRandom" or name == "Frame_RandomItem"
                            or name == "Frame_Guarantee" then
                            shouldClose = true
                        end
                        if shouldClose then
                            local closeBtn = frame:FindFirstChild("Close_")
                                or frame:FindFirstChild("Close")
                                or frame:FindFirstChild("CloseButton")
                                or frame:FindFirstChild("Exit")
                            if closeBtn then
                                pcall(function()
                                    if firesignal then firesignal(closeBtn.MouseButton1Click)
                                    else closeBtn:Activate() end
                                end)
                            end
                            task.wait(0.1)
                            if frame.Visible then
                                pcall(function() frame.Visible = false end)
                            end
                        end
                    end
                end
            end)
        end
    end)
    _G.AutoRaidLava = false
    _G.LavaLastFireTime = 0
    _G.LavaLastAttack = 0
    _G.LavaLastEquip = 0
    _G.LavaEnterTime = 0
    _G.LavaPortalPhase = "IDLE"
    _G.LavaPortalStartTime = 0
    _G.LavaBossOriginPos = nil
    _G.LavaLastThanosTime = 0
    _G.LavaWaitingSurface = false
    _G.LavaBossSurfacedTime = 0
    _G.LavaPortalFireLock = 0
    _G.LavaPhase2Active = false
    _G.LavaThanosUsed = false
    _G.LavaThanosLockUntil = 0
    _G.LavaThanosFlyPos = nil
    _G.LavaBossDeadHandled = false
    _G.LavaThanosFSuccessCount = 0
    _G.LavaThanosSpamStartTime = 0
    _G.LavaBuffUsed = false
    _G.LavaBuffFinishTime = 0
    _G.LavaBuffSpamStartTime = 0
    _G.LavaBuffSpamActive = false
    _G.LavaBuffFindAttempts = 0
    _G.LavaThanosHPPercent = 50
    _G.LavaFbBossName = nil
    _G.LavaFbType = nil
    _G.LavaFbBaconThanosStart = 0
    _G.LavaFbBaconThanosCount = 0
    _G.LavaFbBaconHoverPos = nil
    _G.LavaFbBaconHoverStart = 0
    _G.LavaFbDragonSafePart = nil
    _G.LavaFbDragonSafeActive = false
    _G.LavaFbDragonThanosStart = 0
    _G.LavaFbDragonFlyPos = nil
    _G.LAVA_AIM_HEIGHT = 25
    _G.LAVA_UNDER_LAVA_Y = -100
    _G.LAVA_MIN_FIRE_GAP = 3
    _G.LAVA_PORTAL_TIMEOUT = 15
    _G.LAVA_THANOS_COOLDOWN = 0.3
    _G.LAVA_SURFACE_DELAY = 1.5
    _G.LAVA_PORTAL_FIRE_LOCK = 5
    _G.LAVA_SAFE_HEIGHT = 500
    _G.LAVA_BUFF_LIST = {"Kaioken", "SSJ", "SSJ2", "SSJ3", "SSJG", "SSJB"}
    function Lava_GetMethodFarm(height)
        height = height or _G.LAVA_AIM_HEIGHT
        return CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-90), 0, 0)
    end
    function Lava_FindThanosTool()
	    if not _G.UseThanosF then return nil, "none" end
        local char = LocalPlayer.Character
        if not char then return nil, "character" end
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name == "thanos" or name:find("thanos") then
                    return tool, "character"
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, tool in ipairs(bp:GetChildren()) do
                if tool:IsA("Tool") then
                    local name = tool.Name:lower()
                    if name == "thanos" or name:find("thanos") then
                        return tool, "backpack"
                    end
                end
            end
        end
        return nil, "none"
    end
    function Lava_EnsureThanosEquipped()
        local char = LocalPlayer.Character
        if not char then return false end
        local tool, location = Lava_FindThanosTool()
        if not tool then return false end
        if location == "character" then return true end
        local hum = char:FindFirstChild("Humanoid")
        if hum then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.2)
            return true
        end
        return false
    end
    function Lava_FindBuffTool()
        local char = LocalPlayer.Character
        if not char then return nil, nil end
        for _, buffName in ipairs(_G.LAVA_BUFF_LIST) do
            for _, tool in ipairs(char:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                    return tool, buffName
                end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, buffName in ipairs(_G.LAVA_BUFF_LIST) do
                for _, tool in ipairs(bp:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower() == buffName:lower() then
                        return tool, buffName
                    end
                end
            end
        end
        return nil, nil
    end
    function Lava_BuffSpamLoop()
        local tool, buffName = Lava_FindBuffTool()
        if not tool then return false end
        local startTime = tick()
        local lastFTime = 0
        while tick() - startTime < 15 do
            local now = tick()
            if now - lastFTime >= 0.3 then
                lastFTime = now
                local char = LocalPlayer.Character
                if not char then break end
                local currentTool = nil
                for _, t in ipairs(char:GetChildren()) do
                    if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                        currentTool = t
                        break
                    end
                end
                if not currentTool then
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    if bp then
                        for _, t in ipairs(bp:GetChildren()) do
                            if t:IsA("Tool") and t.Name:lower() == buffName:lower() then
                                char.Humanoid:EquipTool(t)
                                task.wait(0.3)
                                currentTool = t
                                break
                            end
                        end
                    end
                end
                if not currentTool then break end
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local skillList = main and main:FindFirstChild("Frame_SkillList_" .. buffName)
                local fOnCooldown = false
                if skillList then
                    local border = skillList:FindFirstChild("Border")
                    local mainFrame = border and border:FindFirstChild("Main")
                    local fFrame = mainFrame and mainFrame:FindFirstChild("F")
                    if fFrame then
                        local readyLabel = fFrame:FindFirstChild("Ready")
                        local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                        local isUnready = readyLabel and readyLabel.Text == "UnReady"
                        local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                        if isUnready or isCooldownVisible then fOnCooldown = true end
                    end
                end
                if fOnCooldown then break end
                if Action then
                    pcall(function() Action:FireServer(currentTool.Name, "f") end)
                end
            end
            task.wait(0.1)
        end
        return true
    end
    function Lava_TryUseThanosF(hrp)
        if not hrp then return "no_tool" end
        local char = LocalPlayer.Character
        if not char then return "no_tool" end
        if not Lava_EnsureThanosEquipped() then return "no_tool" end
        local thanosTool = nil
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name == "thanos" or name:find("thanos") then
                    thanosTool = tool
                    break
                end
            end
        end
        if not thanosTool then return "no_tool" end
        local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
        local main = hud and hud:FindFirstChild("Main")
        local skillList = main and main:FindFirstChild("Frame_SkillList_Thanos")
        if skillList then
            local border = skillList:FindFirstChild("Border")
            local mainFrame = border and border:FindFirstChild("Main")
            local fFrame = mainFrame and mainFrame:FindFirstChild("F")
            if fFrame then
                local readyLabel = fFrame:FindFirstChild("Ready")
                local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                local isUnready = readyLabel and readyLabel.Text == "UnReady"
                local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                if isUnready or isCooldownVisible then return "cooldown" end
            end
        end
        task.wait(0.3)
        if Action then
            pcall(function() Action:FireServer("Thanos", "f") end)
            task.wait(0.3)
            return "success"
        end
        return "no_tool"
    end
    function Lava_OnAlert(text)
        if not text then return end
        local lower = text:lower()
        if lower:find("lava is rising", 1, true) or lower:find("get on the center platform", 1, true) then
            if not _G.LavaPhase2Active then _G.LavaPhase2Active = true end
        end
    end
    function Lava_HookText(container)
        for _, obj in ipairs(container:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                Lava_OnAlert(obj.Text)
                obj:GetPropertyChangedSignal("Text"):Connect(function()
                    Lava_OnAlert(obj.Text)
                end)
            end
        end
    end
    function Lava_IsBossUnderLava(bossHrp)
        if not bossHrp then return false end
        return bossHrp.Position.Y < _G.LAVA_UNDER_LAVA_Y
    end
    function Lava_GetBoss()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return nil, nil, nil end
        local lavaFolder = bf:FindFirstChild("LavaTitan")
        if not lavaFolder then return nil, nil, nil end
        for _, obj in ipairs(lavaFolder:GetChildren()) do
            if obj:IsA("Model") then
                local hum = obj:FindFirstChild("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp then return obj, hrp, hum end
            end
        end
        return nil, nil, nil
    end
    function Lava_GetAnyBoss()
        local bf = workspace:FindFirstChild("Boss Fight")
        if not bf then return nil, nil, nil end
        local baconFolder = bf:FindFirstChild("Bacon of Grudge")
        if baconFolder then
            local a1 = baconFolder:FindFirstChild("ArmorBall1")
            local a2 = baconFolder:FindFirstChild("ArmorBall2")
            local bb = baconFolder:FindFirstChild("Boss Bacon Sad")
            local a1A = a1 and a1:FindFirstChild("Humanoid") and a1.Humanoid.Health > 0
            local a2A = a2 and a2:FindFirstChild("Humanoid") and a2.Humanoid.Health > 0
            local bbA = bb and bb:FindFirstChild("Humanoid") and bb.Humanoid.Health > 0
            if a1A then return a1, a1.HumanoidRootPart, a1.Humanoid end
            if a2A then return a2, a2.HumanoidRootPart, a2.Humanoid end
            if bbA then return bb, bb.HumanoidRootPart, bb.Humanoid end
        end
        local dragonFolder = bf:FindFirstChild("Dragon")
        if dragonFolder then
            local bossModel = dragonFolder:FindFirstChild("Dragon Boss")
            if bossModel then
                local hrp = bossModel:FindFirstChild("HumanoidRootPart")
                local hum = bossModel:FindFirstChild("Humanoid")
                if hrp and hum and hum.Health > 0 then
                    return bossModel, hrp, hum
                end
            end
        end
        for _, obj in ipairs(bf:GetDescendants()) do
            if obj:IsA("Model") then
                local hum = obj:FindFirstChild("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local n = obj.Name:lower()
                    if n:find("boss") or n:find("titan") or n:find("dragon") or n:find("bacon") then
                        return obj, hrp, hum
                    end
                end
            end
        end
        return nil, nil, nil
    end
    function Lava_FallbackSmart(bossModel, bossHrp, bossHum, myHrp, now)
        if not bossModel or not bossHrp or not bossHum or not myHrp then return end
        _G.CanAutoSkill = true
        _G.LavaBuffSpamActive = false
        local bf = workspace:FindFirstChild("Boss Fight")
        local bType = "Generic"
        if bf then
            local baconFolder = bf:FindFirstChild("Bacon of Grudge")
            local dragonFolder = bf:FindFirstChild("Dragon")
            if baconFolder and bossModel:IsDescendantOf(baconFolder) then
                bType = "Bacon"
            elseif dragonFolder and bossModel:IsDescendantOf(dragonFolder) then
                bType = "Dragon"
            end
        end
        if _G.LavaFbBossName ~= bossModel.Name then _G.LavaFbBossName = bossModel.Name end
        _G.LavaFbType = bType
        bossHum.WalkSpeed = 0
        bossHum.JumpPower = 0
        local hpPct = (bossHum.Health / bossHum.MaxHealth) * 100
        if bType == "Bacon" then
            local isArmorBall = bossModel.Name:find("ArmorBall") ~= nil
            if isArmorBall then
                _G.LavaFbBaconThanosStart = 0
                _G.LavaFbBaconHoverPos = nil
                _G.LavaFbBaconHoverStart = 0
                local mF = Lava_GetMethodFarm(25)
                myHrp.CFrame = bossHrp.CFrame * mF
                myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                myHrp.AssemblyAngularVelocity = Vector3.zero
                if now - _G.LavaLastEquip >= 0.5 then
                    _G.LavaLastEquip = now
                    EquipWeapon()
                end
                if now - _G.LavaLastAttack >= 0.15 then
                    _G.LavaLastAttack = now
                    local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                    if hs then AutoSkill() else Attack() end
                end
                return
            end
            if hpPct <= 50 then
                if _G.DragonFbBaconWaiting then
                    if _G.DragonFbBaconSafePos then
                        myHrp.CFrame = CFrame.new(_G.DragonFbBaconSafePos, bossHrp.Position)
                        myHrp.AssemblyLinearVelocity = Vector3.zero
                        myHrp.AssemblyAngularVelocity = Vector3.zero
                    end
                    return
                end
                if not Dragon_FindThanosTool() then
                    _G.CanAutoSkill = true
                    _G.DragonFbBaconThanosStart = 0
                    _G.DragonFbBaconWaiting = false
                    _G.DragonFbBaconSafePos = nil
                    local mF = Dragon_GetMethodFarm(_G.BaconBossHeight or 55)
                    myHrp.CFrame = bossHrp.CFrame * mF
                    myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.DragonLastEquip >= 0.5 then
                        _G.DragonLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.DragonLastAttack >= 0.15 then
                        _G.DragonLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                _G.CanAutoSkill = false
                if _G.DragonFbBaconThanosStart == 0 then
                    _G.DragonFbBaconThanosStart = now
                    _G.DragonFbBaconThanosCount = 0
                end
                local thanosTool = Dragon_EnsureThanosEquipped()
                if not thanosTool then return end
                local tPos = bossHrp.Position + Vector3.new(0, _G.BaconBossHeight or 55, 0)
                myHrp.CFrame = CFrame.new(tPos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local sl = main and main:FindFirstChild("Frame_SkillList_Thanos")
                local fCd = false
                if sl then
                    local b = sl:FindFirstChild("Border")
                    local mf = b and b:FindFirstChild("Main")
                    local fF = mf and mf:FindFirstChild("F")
                    if fF then
                        local rd = fF:FindFirstChild("Ready")
                        local cd = fF:FindFirstChild("CooldownFrame")
                        if (rd and rd.Text == "UnReady") or (cd and cd.Visible) then fCd = true end
                    end
                end
                if fCd and _G.DragonFbBaconThanosCount > 0 then
                    _G.DragonFbBaconWaiting = true
                    _G.DragonFbBaconSafePos = Vector3.new(
                        myHrp.Position.X,
                        bossHrp.Position.Y + 120,
                        myHrp.Position.Z
                    )
                    myHrp.CFrame = CFrame.new(_G.DragonFbBaconSafePos, bossHrp.Position)
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    return
                end
                if not fCd and now - _G.DragonLastThanosTime >= 0.5 then
                    _G.DragonLastThanosTime = now
                    _G.DragonFbBaconThanosCount = _G.DragonFbBaconThanosCount + 1
                    local ok, err = pcall(function() Action:FireServer(thanosTool.Name, "f") end)
                    if ok then
                    else
                        warn("[Dragon] ❌ Bacon F fail: " .. tostring(err))
                    end
                end
                return
            else
                _G.CanAutoSkill = true
                _G.DragonFbBaconThanosStart = 0
                _G.DragonFbBaconWaiting = false
                _G.DragonFbBaconSafePos = nil
                local mF = Dragon_GetMethodFarm(_G.BaconBossHeight or 55)
                myHrp.CFrame = bossHrp.CFrame * mF
                myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                myHrp.AssemblyAngularVelocity = Vector3.zero
                if now - _G.DragonLastEquip >= 0.5 then
                    _G.DragonLastEquip = now
                    EquipWeapon()
                end
                if now - _G.DragonLastAttack >= 0.15 then
                    _G.DragonLastAttack = now
                    local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                    if hs then AutoSkill() else Attack() end
                end
                return
            end
        end
        if bType == "Dragon" then
            local safePart = nil
            if _G.LavaFbDragonSafePart and _G.LavaFbDragonSafePart.Parent then
                safePart = _G.LavaFbDragonSafePart
            else
                local vfx = workspace:FindFirstChild("VFX")
                if vfx then
                    local bp, by = nil, math.huge
                    for _, obj in ipairs(vfx:GetChildren()) do
                        if obj:IsA("BasePart") and obj.Name == "Part" then
                            local c = obj.Color
                            if math.abs(c.R - 0.27) < 0.05 and math.abs(c.G - 1.00) < 0.05
                                and math.abs(c.B - 0.55) < 0.05 then
                                if obj.Position.Y < by then
                                    by = obj.Position.Y
                                    bp = obj
                                end
                            end
                        end
                    end
                    if bp then
                        _G.LavaFbDragonSafePart = bp
                        safePart = bp
                    end
                end
            end
            if safePart then
                if not _G.LavaFbDragonSafeActive then _G.LavaFbDragonSafeActive = true end
                local safePos = safePart.Position + Vector3.new(0, 500, 0)
                myHrp.CFrame = CFrame.new(safePos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                return
            else
                _G.LavaFbDragonSafeActive = false
                _G.LavaFbDragonSafePart = nil
            end
            if hpPct <= 50 then
                if not Lava_FindThanosTool() then
                    _G.LavaFbDragonThanosStart = 0
                    _G.LavaFbDragonFlyPos = nil
                    local mF = Lava_GetMethodFarm(25)
                    myHrp.CFrame = bossHrp.CFrame * mF
                    myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                    if now - _G.LavaLastEquip >= 0.5 then
                        _G.LavaLastEquip = now
                        EquipWeapon()
                    end
                    if now - _G.LavaLastAttack >= 0.15 then
                        _G.LavaLastAttack = now
                        local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                        if hs then AutoSkill() else Attack() end
                    end
                    return
                end
                if _G.LavaFbDragonThanosStart == 0 then
                    _G.LavaFbDragonThanosStart = now
                    _G.LavaFbDragonFlyPos = nil
                end
                local thanosTool = Lava_EnsureThanosEquipped()
                if not thanosTool then return end
                local tPos = bossHrp.Position + Vector3.new(0, 25, 0)
                myHrp.CFrame = CFrame.new(tPos, bossHrp.Position)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.AssemblyAngularVelocity = Vector3.zero
                local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                local main = hud and hud:FindFirstChild("Main")
                local sl = main and main:FindFirstChild("Frame_SkillList_Thanos")
                local fCd = false
                if sl then
                    local b = sl:FindFirstChild("Border")
                    local mf = b and b:FindFirstChild("Main")
                    local fF = mf and mf:FindFirstChild("F")
                    if fF then
                        local rd = fF:FindFirstChild("Ready")
                        local cd = fF:FindFirstChild("CooldownFrame")
                        if (rd and rd.Text == "UnReady") or (cd and cd.Visible) then fCd = true end
                    end
                end
                if not fCd and now - _G.LavaLastThanosTime >= 0.5 then
                    _G.LavaLastThanosTime = now
                    local ok, err = pcall(function() Action:FireServer("Thanos", "f") end)
                    if ok then
                        _G.LavaFbDragonFFailCount = 0
                    else
                        warn("[LavaTitan] ❌ Dragon F fire failed: " .. tostring(err))
                        _G.LavaFbDragonFFailCount = (_G.LavaFbDragonFFailCount or 0) + 1
                    end
                end
                if (_G.LavaFbDragonFFailCount or 0) >= 5 then
                    _G.LavaFbDragonFFailCount = 0
                    local safeY = bossHrp.Position.Y + _G.LAVA_SAFE_HEIGHT
                    myHrp.CFrame = CFrame.new(
                        Vector3.new(myHrp.Position.X, safeY, myHrp.Position.Z),
                        bossHrp.Position
                    )
                    myHrp.AssemblyLinearVelocity = Vector3.zero
                    myHrp.AssemblyAngularVelocity = Vector3.zero
                end
                return
            else
                _G.LavaFbDragonThanosStart = 0
                _G.LavaFbDragonFlyPos = nil
            end
            local mF = Lava_GetMethodFarm(25)
            myHrp.CFrame = bossHrp.CFrame * mF
            myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
            myHrp.AssemblyAngularVelocity = Vector3.zero
            if now - _G.LavaLastEquip >= 0.5 then
                _G.LavaLastEquip = now
                EquipWeapon()
            end
            if now - _G.LavaLastAttack >= 0.15 then
                _G.LavaLastAttack = now
                local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
                if hs then AutoSkill() else Attack() end
            end
            return
        end
        local mF = Lava_GetMethodFarm(25)
        myHrp.CFrame = bossHrp.CFrame * mF
        myHrp.AssemblyLinearVelocity = Vector3.new(0, myHrp.AssemblyLinearVelocity.Y, 0)
        myHrp.AssemblyAngularVelocity = Vector3.zero
        if now - _G.LavaLastEquip >= 0.5 then
            _G.LavaLastEquip = now
            EquipWeapon()
        end
        if now - _G.LavaLastAttack >= 0.15 then
            _G.LavaLastAttack = now
            local hs = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC or _G.AutoSkillV or _G.AutoSkillF
            if hs then AutoSkill() else Attack() end
        end
    end
    function Lava_CloseFrame(frame)
        if not frame then return false end
        local closeBtn = frame:FindFirstChild("Close_") or frame:FindFirstChild("Close")
            or frame:FindFirstChild("CloseButton") or frame:FindFirstChild("Exit")
            or frame:FindFirstChildWhichIsA("ImageButton", true)
            or frame:FindFirstChildWhichIsA("TextButton", true)
        if closeBtn then
            pcall(function()
                if firesignal then firesignal(closeBtn.MouseButton1Click)
                elseif fireclickdetector then fireclickdetector(closeBtn)
                else closeBtn:Activate() end
            end)
            return true
        end
        pcall(function() frame.Visible = false end)
        return true
    end
    function Lava_OpenPortal()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        if tick() < _G.LavaPortalFireLock then return false end
        local bf = workspace:FindFirstChild("Boss Fight")
        if bf and bf:FindFirstChild("LavaTitan") then
            _G.LavaPortalPhase = "IDLE"
            return true
        end
        if not _G.LavaBuffUsed then
            _G.LavaBuffUsed = true
            local tool, buffName = Lava_FindBuffTool()
            if tool then
                _G.LavaBuffSpamStartTime = tick()
                _G.LavaBuffFinishTime = 0
                _G.LavaBuffSpamActive = true
                task.spawn(function()
                    Lava_BuffSpamLoop()
                    _G.LavaBuffSpamActive = false
                    task.wait(0.3)
                    _G.LavaBuffFinishTime = tick()
                    _G.LavaPortalPhase = "IDLE"
                    _G.LavaLastFireTime = 0
                end)
                return false
            else
                _G.LavaBuffFinishTime = tick()
                _G.LavaBuffSpamActive = false
            end
        end
        if _G.LavaBuffFinishTime == 0 then return false end
        if tick() - _G.LavaBuffFinishTime < 0.3 then return false end
        local tz = workspace:FindFirstChild("TeleportBossFightZone")
        if tz and tz:FindFirstChild("Hitbox") then
            if _G.LavaPortalPhase ~= "ENTERED" then
                hrp.CFrame = tz.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.LavaEnterTime = tick()
                _G.LavaPortalPhase = "ENTERED"
                _G.LavaPortalFireLock = tick() + _G.LAVA_PORTAL_FIRE_LOCK
            end
            return true
        end
        if _G.LavaPortalPhase == "IDLE" then
            if tick() - _G.LavaLastFireTime >= _G.LAVA_MIN_FIRE_GAP then
                _G.LavaLastFireTime = tick()
                _G.LavaPortalPhase = "GUI_OPENING"
                _G.LavaPortalStartTime = tick()
                local ok, name = _G.SummonRaidBoss("Lava")
                if ok then
                else
                    _G.LavaPortalPhase = "IDLE"
                end
                return true
            end
        end
        if _G.LavaPortalPhase == "GUI_OPENING" then
            local tz2 = workspace:FindFirstChild("TeleportBossFightZone")
            if tz2 and tz2:FindFirstChild("Hitbox") then
                hrp.CFrame = tz2.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.LavaEnterTime = tick()
                _G.LavaPortalPhase = "ENTERED"
                _G.LavaPortalFireLock = tick() + _G.LAVA_PORTAL_FIRE_LOCK
                return true
            end
            if tick() - _G.LavaPortalStartTime > 5 then
                _G.LavaPortalPhase = "IDLE"
            end
            return true
        end
        if _G.LavaPortalPhase == "WAITING" then
            local elapsed = tick() - _G.LavaPortalStartTime
            local tz3 = workspace:FindFirstChild("TeleportBossFightZone")
            if tz3 and tz3:FindFirstChild("Hitbox") then
                hrp.CFrame = tz3.Hitbox.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                _G.LavaEnterTime = tick()
                _G.LavaPortalPhase = "ENTERED"
                _G.LavaPortalFireLock = tick() + _G.LAVA_PORTAL_FIRE_LOCK
                return true
            end
            if bf and bf:FindFirstChild("LavaTitan") then
                _G.LavaPortalPhase = "ENTERED"
                _G.LavaEnterTime = tick()
                _G.LavaPortalFireLock = tick() + _G.LAVA_PORTAL_FIRE_LOCK
                return true
            end
            if elapsed > _G.LAVA_PORTAL_TIMEOUT then
                _G.LavaPortalPhase = "IDLE"
                _G.LavaLastFireTime = 0
            end
            return true
        end
        return false
    end
    LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(1)
        if not _G.AutoRaidLava then return end
        _G.LavaBuffUsed = false
        _G.LavaBuffFinishTime = 0
        _G.LavaBuffSpamActive = false
        _G.LavaPortalPhase = "IDLE"
        _G.LavaPortalFireLock = 0
        _G.LavaEnterTime = 0
        _G.LavaBossDeadHandled = false
        _G.LavaPhase2Active = false
        _G.LavaThanosFlyPos = nil
        _G.LavaThanosSpamStartTime = 0
        _G.LavaThanosFSuccessCount = 0
        _G.LavaFbBossName = nil
        _G.LavaFbType = nil
        _G.LavaFbBaconThanosStart = 0
        _G.LavaFbBaconHoverPos = nil
        _G.LavaFbBaconHoverStart = 0
        _G.LavaFbDragonSafeActive = false
        _G.LavaFbDragonSafePart = nil
        _G.LavaFbDragonThanosStart = 0
        _G.LavaFbDragonFlyPos = nil
        _G.LavaFbDragonFFailCount = 0
    end)
    Lava_HookText(LocalPlayer.PlayerGui)
    LocalPlayer.PlayerGui.DescendantAdded:Connect(function(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            task.wait(0.1)
            Lava_OnAlert(obj.Text)
            obj:GetPropertyChangedSignal("Text"):Connect(function()
                Lava_OnAlert(obj.Text)
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                if not _G.AutoRaidLava then
                    _G.LavaPhase2Active = false
                    _G.LavaPortalPhase = "IDLE"
                    _G.LavaBossOriginPos = nil
                    _G.LavaWaitingSurface = false
                    _G.LavaBossSurfacedTime = 0
                    _G.LavaThanosUsed = false
                    _G.LavaThanosLockUntil = 0
                    _G.LavaThanosFlyPos = nil
                    _G.LavaBossDeadHandled = false
                    _G.LavaThanosSpamStartTime = 0
                    _G.LavaThanosFSuccessCount = 0
                    _G.LavaBuffUsed = false
                    _G.LavaBuffFinishTime = 0
                    _G.LavaBuffSpamActive = false
                    _G.LavaFbBossName = nil
                    _G.LavaFbType = nil
                    _G.LavaFbBaconThanosStart = 0
                    _G.LavaFbBaconHoverPos = nil
                    _G.LavaFbBaconHoverStart = 0
                    _G.LavaFbDragonSafeActive = false
                    _G.LavaFbDragonSafePart = nil
                    _G.LavaFbDragonThanosStart = 0
                    _G.LavaFbDragonFlyPos = nil
                    _G.LavaFbDragonFFailCount = 0
                    return
                end
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChild("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hum or not hrp or hum.Health <= 0 then return end
                local bossModel, bossHrp, bossHum = Lava_GetBoss()
                if not bossModel or not bossHrp or not bossHum then
                    local anyBoss, anyHrp, anyHum = Lava_GetAnyBoss()
                    if anyBoss and anyHrp and anyHum then
                        _G.LavaBuffSpamActive = false
                        _G.CanAutoSkill = true
                        Lava_FallbackSmart(anyBoss, anyHrp, anyHum, hrp, tick())
                        return
                    end
                    _G.LavaFbBossName = nil
                    _G.LavaFbType = nil
                    if _G.LavaPortalPhase ~= "ENTERED" then
                        Lava_OpenPortal()
                    end
                    return
                end
                if _G.LavaFbBossName then
                    _G.LavaFbBossName = nil
                    _G.LavaFbType = nil
                    _G.LavaFbBaconThanosStart = 0
                    _G.LavaFbBaconHoverPos = nil
                    _G.LavaFbBaconHoverStart = 0
                    _G.LavaFbDragonSafeActive = false
                    _G.LavaFbDragonSafePart = nil
                    _G.LavaFbDragonThanosStart = 0
                    _G.LavaFbDragonFlyPos = nil
                    _G.LavaFbDragonFFailCount = 0
                    _G.LavaBuffSpamActive = false
                    _G.LavaFbBaconLastHp = nil
                    _G.LavaFbBaconNoDamageCount = 0
                end
                if bossHum.Health <= 0 then
                    if not _G.LavaBossDeadHandled then
                        _G.LavaBossDeadHandled = true
                        _G.LavaPortalPhase = "IDLE"
                        _G.LavaPortalFireLock = tick() + _G.LAVA_PORTAL_FIRE_LOCK
                        _G.LavaThanosUsed = false
                        _G.LavaThanosLockUntil = 0
                        _G.LavaThanosFlyPos = nil
                        _G.LavaPhase2Active = false
                        _G.LavaThanosSpamStartTime = 0
                        _G.LavaThanosFSuccessCount = 0
                        _G.LavaBuffUsed = false
                        _G.LavaBuffFinishTime = 0
                        _G.LavaBuffSpamActive = false
                        task.spawn(function()
                            local startTime = tick()
                            local clicked = false
                            while tick() - startTime < 5 do
                                task.wait(0.2)
                                if clicked then break end
                                pcall(function()
                                    local hud3 = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                                    local main3 = hud3 and hud3:FindFirstChild("Main")
                                    if not main3 then return end
                                    local rewardFrame = main3:FindFirstChild("Frame_RaidbossItem")
                                        or main3:FindFirstChild("Frame_RaidBossItem")
                                        or main3:FindFirstChild("Frame_RaidBoss")
                                        or main3:FindFirstChild("Frame_Raidboss")
                                    if not rewardFrame then return end
                                    if not rewardFrame.Visible then return end
                                    local titleLabel = rewardFrame:FindFirstChild("TitleLabel")
                                    local isVictory = titleLabel and titleLabel.Text == "Victory"
                                    local closeBtn = rewardFrame:FindFirstChild("Close_")
                                        or rewardFrame:FindFirstChild("Close")
                                        or rewardFrame:FindFirstChild("CloseButton")
                                    if closeBtn then
                                        pcall(function()
                                            if firesignal then firesignal(closeBtn.MouseButton1Click)
                                            else closeBtn:Activate() end
                                        end)
                                    end
                                    task.wait(0.2)
                                    if rewardFrame.Visible then
                                        pcall(function() rewardFrame.Visible = false end)
                                    end
                                    clicked = true
                                end)
                            end
                        end)
                    end
                    return
                end
                _G.LavaBossDeadHandled = false
                if _G.LavaEnterTime == 0 then _G.LavaEnterTime = tick() end
                bossHum.WalkSpeed = 0
                bossHum.JumpPower = 0
                local now = tick()
                if not _G.LavaBossOriginPos then
                    _G.LavaBossOriginPos = bossHrp.Position
                end
                local hpPercent = (bossHum.Health / bossHum.MaxHealth) * 100
                local threshold = _G.LavaThanosHPPercent or 50
                local isThanosPriority = hpPercent <= threshold
                if isThanosPriority then
                    if not Lava_FindThanosTool() then
                        local methodFarm = Lava_GetMethodFarm(_G.LAVA_AIM_HEIGHT)
                        hrp.CFrame = bossHrp.CFrame * methodFarm
                        hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        if now - _G.LavaLastAttack >= 0.15 then
                            _G.LavaLastAttack = now
                            local hasSkill = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC
                                or _G.AutoSkillV or _G.AutoSkillF
                            if hasSkill then AutoSkill() else Attack() end
                        end
                        return
                    end
                    local thanosEquipped = Lava_EnsureThanosEquipped()
                    if not thanosEquipped then
                        local methodFarm = Lava_GetMethodFarm(_G.LAVA_AIM_HEIGHT)
                        hrp.CFrame = bossHrp.CFrame * methodFarm
                        hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        if now - _G.LavaLastAttack >= 0.15 then
                            _G.LavaLastAttack = now
                            local hasSkill = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC
                                or _G.AutoSkillV or _G.AutoSkillF
                            if hasSkill then AutoSkill() else Attack() end
                        end
                        return
                    end
                    if _G.LavaThanosSpamStartTime == 0 then
                        _G.LavaThanosSpamStartTime = now
                        _G.LavaThanosFSuccessCount = 0
                    end
                    local hud = LocalPlayer.PlayerGui:FindFirstChild("HUD")
                    local main = hud and hud:FindFirstChild("Main")
                    local skillList = main and main:FindFirstChild("Frame_SkillList_Thanos")
                    local fOnCooldown = false
                    if skillList then
                        local border = skillList:FindFirstChild("Border")
                        local mainFrame = border and border:FindFirstChild("Main")
                        local fFrame = mainFrame and mainFrame:FindFirstChild("F")
                        if fFrame then
                            local readyLabel = fFrame:FindFirstChild("Ready")
                            local cooldownFrame = fFrame:FindFirstChild("CooldownFrame")
                            local isUnready = readyLabel and readyLabel.Text == "UnReady"
                            local isCooldownVisible = cooldownFrame and cooldownFrame.Visible
                            if isUnready or isCooldownVisible then fOnCooldown = true end
                        end
                    end
                    if fOnCooldown then
                        if not _G.LavaThanosFlyPos then
                            _G.LavaThanosFlyPos = Vector3.new(
                                hrp.Position.X,
                                hrp.Position.Y + _G.LAVA_SAFE_HEIGHT,
                                hrp.Position.Z
                            )
                        end
                        hrp.CFrame = CFrame.new(_G.LavaThanosFlyPos, bossHrp.Position)
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        return
                    end
                    if now - _G.LavaLastThanosTime >= _G.LAVA_THANOS_COOLDOWN then
                        local bossPos = bossHrp.Position
                        local targetPos = bossPos + Vector3.new(0, _G.LAVA_AIM_HEIGHT, 0)
                        hrp.CFrame = CFrame.new(targetPos, bossPos)
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        _G.LavaLastThanosTime = now
                        local result = Lava_TryUseThanosF(hrp)
                        if result == "success" then
                            _G.LavaThanosFSuccessCount = _G.LavaThanosFSuccessCount + 1
                            _G.LavaThanosUsed = true
                            _G.LavaThanosFlyPos = Vector3.new(
                                hrp.Position.X,
                                hrp.Position.Y + _G.LAVA_SAFE_HEIGHT,
                                hrp.Position.Z
                            )
                            hrp.CFrame = CFrame.new(_G.LavaThanosFlyPos, bossHrp.Position)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                            if _G.LavaThanosFSuccessCount <= 5
                                or _G.LavaThanosFSuccessCount % 5 == 0 then
                            end
                        end
                    end
                    return
                else
                    if _G.LavaThanosUsed then _G.LavaThanosUsed = false end
                    if _G.LavaThanosLockUntil > 0 then _G.LavaThanosLockUntil = 0 end
                    _G.LavaThanosFlyPos = nil
                    _G.LavaThanosSpamStartTime = 0
                    _G.LavaThanosFSuccessCount = 0
                end
                local bossUnderLava = Lava_IsBossUnderLava(bossHrp)
                if bossUnderLava then
                    if not _G.LavaWaitingSurface then
                        _G.LavaWaitingSurface = true
                        _G.LavaBossSurfacedTime = 0
                    end
                    local originPos = _G.LavaBossOriginPos or bossHrp.Position
                    local safePos = originPos + Vector3.new(0, _G.LAVA_AIM_HEIGHT, 0)
                    hrp.CFrame = CFrame.new(safePos, originPos)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    return
                else
                    if _G.LavaWaitingSurface then
                        if _G.LavaBossSurfacedTime == 0 then
                            _G.LavaBossSurfacedTime = now
                        end
                        if now - _G.LavaBossSurfacedTime < _G.LAVA_SURFACE_DELAY then
                            local originPos = _G.LavaBossOriginPos or bossHrp.Position
                            local safePos = originPos + Vector3.new(0, _G.LAVA_AIM_HEIGHT, 0)
                            hrp.CFrame = CFrame.new(safePos, originPos)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                            return
                        end
                        _G.LavaWaitingSurface = false
                        _G.LavaBossSurfacedTime = 0
                    end
                end
                local methodFarm = Lava_GetMethodFarm(_G.LAVA_AIM_HEIGHT)
                hrp.CFrame = bossHrp.CFrame * methodFarm
                hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                hrp.AssemblyAngularVelocity = Vector3.zero
                if now - _G.LavaLastEquip >= 0.5 then
                    _G.LavaLastEquip = now
                    EquipWeapon()
                end
                if now - _G.LavaLastAttack >= 0.15 then
                    _G.LavaLastAttack = now
                    local hasSkill = _G.AutoSkillZ or _G.AutoSkillX or _G.AutoSkillC
                        or _G.AutoSkillV or _G.AutoSkillF
                    if hasSkill then AutoSkill() else Attack() end
                end
            end)
        end
    end)
    task.spawn(function()
        while task.wait() do
            pcall(function()
                local anyActive = _G.AutoFarm or _G.AutoFarmLevel or _G.AutoFarmMaterial
                    or _G.AutoBossFull or _G.AutoPiccolo or _G.AutoDevilBoat or _G.AutoKraken
                    or _G.AutoDuckFull or _G.AutoThiefChest or _G.AutoRaidMoon or _G.AutoDungeon
                    or _G.AutoRaidRunning or _G.AutoRaidDragon or _G.AutoRaidLava
                    or _G.CraftAutoRunning or _G.AutoCraftWeaponRunning or _G.AutoFarmCraftItems
                    or _G.PortalAutoRunning or _G.AutoFarm_Set or _G.Auto_CraftWeapon
                    or _G.Auto_Farm_Level or _G.Auto_Farm_Material or _G.Auto_FarmBoss
                    or _G.Auto_Piccolo or _G.Auto_DevilBoat or _G.Auto_Kraken
                    or _G.Auto_DuckAutomatically or _G.Auto_BaconThief or _G.Auto_Dungeon
                    or _G.Auto_Raid
                if not anyActive then return end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                AntiLaunchFix(hrp)
                for _, child in ipairs(hrp:GetChildren()) do
                    if child:IsA("BodyVelocity") or child:IsA("BodyGyro")
                        or child:IsA("AlignPosition") or child:IsA("AlignOrientation")
                        or child:IsA("BodyThrust") or child:IsA("BodyForce") then
                        pcall(function() child:Destroy() end)
                    end
                end
            end)
        end
    end)
    task.spawn(function()
        pcall(function()
            RunService.Stepped:Connect(function()
                local anyActive = _G.AutoFarm or _G.AutoFarmLevel or _G.AutoFarmMaterial
                    or _G.AutoBossFull or _G.AutoPiccolo or _G.AutoDevilBoat or _G.AutoKraken
                    or _G.AutoDuckFull or _G.AutoThiefChest or _G.AutoRaidMoon or _G.AutoDungeon
                    or _G.AutoRaidRunning or _G.AutoRaidDragon or _G.AutoRaidLava
                    or _G.CraftAutoRunning or _G.AutoCraftWeaponRunning or _G.AutoFarmCraftItems
                    or _G.PortalAutoRunning or _G.AutoFarm_Set or _G.Auto_CraftWeapon
                    or _G.Auto_Farm_Level or _G.Auto_Farm_Material or _G.Auto_FarmBoss
                    or _G.Auto_Piccolo or _G.Auto_DevilBoat or _G.Auto_Kraken
                    or _G.Auto_DuckAutomatically or _G.Auto_BaconThief or _G.Auto_Dungeon
                    or _G.Auto_Raid
                if not anyActive then return end
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
        end)
    end)
end
end
do
if IS_RAID_TOP_MAP then
    local MainTab = Window:CreateTab("Main", true, false)
    BuildRaidTOPPage(MainTab)
    local SettingsTab = Window:CreateTab("Settings", false, false)
    local SettingsPage = SettingsTab:CreatePage("Main Settings")
    local WeaponSection = SettingsPage:CreateSection("🗡️ Chọn vũ khí", "Left")
    local AutoSkillsSection = SettingsPage:CreateSection("⚔️ Auto Skills", "Right")
    WeaponSection:Dropdown({
        Title = "Main Weapon (Attack)",
        Options = TypeTool, Multi = false, Value = "Melee",
        Callback = function(value) _G.MainWeapon = value end
    })
    WeaponSection:Dropdown({
        Title = "Select Support Weapon",
        Options = TypeTool, Multi = true,
        Callback = function(value) _G.Select_EquipWeapon = value end
    })
    AutoSkillsSection:Toggle({Title = "Auto Skill Z", Id = "SKILLZ", Value = false, Callback = function(v) _G.AutoSkillZ = v end})
    AutoSkillsSection:Toggle({Title = "Auto Skill X", Id = "SKILLX", Value = false, Callback = function(v) _G.AutoSkillX = v end})
    AutoSkillsSection:Toggle({Title = "Auto Skill C", Id = "SKILLC", Value = false, Callback = function(v) _G.AutoSkillC = v end})
    AutoSkillsSection:Toggle({Title = "Auto Skill V", Id = "SKILLV", Value = false, Callback = function(v) _G.AutoSkillV = v end})
    AutoSkillsSection:Toggle({Title = "Auto Skill F", Id = "SKILLF", Value = false, Callback = function(v) _G.AutoSkillF = v end})
    local ConfigTab = Window:CreateTab("Config", false, false)
    if MySaveManager then
        pcall(function()
            MySaveManager:SetFolder("MarvenRiz_RaidTOP")
            MySaveManager:BuildConfigTab(ConfigTab)
        end)
        task.spawn(function()
            task.wait(1)
            pcall(function() MySaveManager:LoadAutoloadConfig() end)
        end)
    else
        warn("[Raid T.O.P] SaveManager unavailable; Config tab is empty")
    end
end
end
