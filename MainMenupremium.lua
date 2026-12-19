-- ============================================================
-- SAKURA | Jood Piece | MarvenRiz UI Lib
-- ESP + Auto Farm + Auto Skills Z/X/C/V + Auto Roll
-- UI: MarvenRizLib (loaded from GitHub)
local Players, RunService, Workspace, ReplicatedStorage, npcPosition, LP, Camera, okLib, Library, CONFIG, MAX_WEAPONS, ATTACK_INTERVAL, ROLL_INTERVAL, getMobsRoot, isMobModel, getHP, getMobPart, getMyRoot, clearAllESP, updateBillboards, scanAndApply, vfxConn, bindCamShake, applyVFXFilter, currentTarget, lastAttack, raidFarmActive, lastWildFind, VON, SB, GI, WOU, HL, GYU, GR, farmEngaged, farmStatusCallback, farmStatus, setTargetMobName, getBackpack, refreshingWeapons, listWeaponNames, selectedSet, skillLock, skillWindowUntil, lastBossSelection, lastBossName, holdCFrame, bossLocked, isAliveModel, autoFarmStep, isHackRunning, rollPara, autoRollStep, islandESP, islandFolder, getIslandPoints, clearIslandESP, buildIslandESP, selectedIsland, tpDropdown, lastIslandNames, getIslandNames, teleportToIsland, goToIsland, STORE, getInvRemote, invokeTimeout, storeOnce, alive, STATS, RANK_ORDER, ARS, arsStatus, arsKeyCount, CASTLE, castlePara, castleStatus, setRaidFarm, CRAFT, craftDropdown, craftPara, dataValue, fmtNum, refreshCraftList, updateCraftPara, craftSelected, conns, skillDbg, islandPara, MySaveManager, Window, IN_RAID_MAP, tabMain, tabSetting, tabOther, tabCfg, BOSSAUTO, setTog, bossRefreshLocks, targetPara, mobPara, mobDropdown, weaponDropdown, labelToMob, refreshingDropdown, soulAmount, itemCount
do
-- ============================================================

Players           = game:GetService("Players")
RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
Workspace         = game:GetService("Workspace")
ReplicatedStorage = game:GetService("ReplicatedStorage")

-- NPC entries in Workspace.NPC can be Models OR plain Folders (GetPivot does not exist on a Folder)
function npcPosition(npc)
    if npc:IsA("BasePart") then return npc.Position end
    if npc:IsA("Model") then return npc:GetPivot().Position end
    local p = npc:FindFirstChildWhichIsA("BasePart", true)
    return p and p.Position or Vector3.zero
end

LP     = Players.LocalPlayer
Camera = Workspace.CurrentCamera

end
do
-- =================== LOAD MARVENRIZ UI LIB ===================
do
    local env = (getgenv and getgenv()) or _G
    local function def(name, fn)
        if rawget(env, name) == nil and rawget(_G, name) == nil then pcall(function() env[name] = fn end) end
    end
    def("cloneref", function(o) return o end)
    def("keyrelease", function() end)
end
-- Embedded Redz UI, no need to download NeoHub.lua
local function fetchLib()
-- Redz Library V5 UI (original), keeping the API that Jood_Piece.lua calls
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

print("[LOAD] " .. os.clock() .. " loading Redz library"); local source = game:HttpGet("https://raw.githubusercontent.com/tlredz/Library/refs/heads/main/V5/Source.lua")
local function rep(a, b) local i, j = source:find(a, 1, true); if i then source = source:sub(1, i - 1) .. b .. source:sub(j + 1) end end
rep('local function MakeDrag(Instance)', 'local DragTw = setmetatable({}, {__mode = "k"})\nlocal function MakeDrag(Instance)')
rep('Size = UDim2.new(1, 0, 0, 28),\n\t\tBackgroundTransparency = 1,\n\t\tName = "Top Bar"', 'Size = UDim2.new(1, 0, 0, 38),\n\t\tBackgroundTransparency = 1,\n\t\tName = "Top Bar"') -- taller title bar
rep('})MakeDrag(MainFrame)', '})') -- fixed menu, dragging disabled
rep('CreateTween({Instance, "Position", Position, 0.35})', 'do local o = DragTw[Instance]; if o then o:Cancel() end; DragTw[Instance] = CreateTween({Instance, "Position", Position, 0.12}) end') -- slight 0.12s drag smoothing; the old tween is cancelled so it never jitters
rep('CreateTween({MainFrame, "Size", SaveSize, 0.25, true})', 'if DragTw[MainFrame] then DragTw[MainFrame]:Cancel() end; MainFrame.Size = SaveSize; MainFrame.Position = UDim2.new(0.5, -SaveSize.X.Offset / 2, 0.5, -SaveSize.Y.Offset / 2)') -- open menu: appears instantly at screen center
rep('CreateTween({MainFrame, "Size", UDim2.fromOffset(MainFrame.Size.X.Offset, 28), 0.25, true})', 'if DragTw[MainFrame] then DragTw[MainFrame]:Cancel() end; MainFrame.Size = UDim2.fromOffset(200, 38); MainFrame.Position = UDim2.new(0.5, -100, 0, 10)') -- minimize instantly
rep('return UDim2.fromOffset(152, ScrollSize)', 'return UDim2.fromOffset(152, ScrollSize + 26)') -- room for the dropdown search box
-- multi dropdown limit: block the extra pick before it is selected
rep('Option.Stats = not Option.Stats', 'if not Option.Stats and Configs.MaxSelect then local n = 0; for _, v in pairs(Selected) do if v then n = n + 1 end end; if n >= Configs.MaxSelect then if Configs.OnMax then Configs.OnMax() end return end end; Option.Stats = not Option.Stats')
rep('New.MouseEnter:Connect(function()\n\t\tNew.BackgroundTransparency = 0.4\n\tend)\n\tNew.MouseLeave:Connect(function()\n\t\tNew.BackgroundTransparency = 0\n\tend)', 'New.MouseEnter:Connect(function() TweenService:Create(New, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.45}):Play() end)\n\tNew.MouseLeave:Connect(function() TweenService:Create(New, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {BackgroundTransparency = 0}):Play() end)') -- smooth hover
rep('Font = Enum.Font.GothamBold,\n\t\t\t\tTextScaled = true,', 'Font = Enum.Font.GothamMedium,\n\t\t\t\tTextScaled = false, TextSize = 10, TextTruncate = "AtEnd",') -- dropdown value: normal size instead of huge scaled text
source = source:gsub("Comnection", "Connection") -- fix typo in Redz SetTheme
print("[LOAD] " .. os.clock() .. " loaded, running library"); local redz = loadstring(source)()

local Library = {}
local SaveManager = { Folder = "MarvenRizSave" }
Library.SaveManager = SaveManager
local Win

local function guiParent()
	local ok, p = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
	return ok and p or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function findRedzGui()
	local g = game:GetService("CoreGui"):FindFirstChild("redz-library-v5")
	return g or guiParent():FindFirstChild("redz-library-v5")
end

---------------------------------------------------------------- i18n (EN / VI / TH)
local I18N = { langs = { "English", "Tiếng Việt", "ไทย" }, cur = "en", recs = {}, tabs = {}, listeners = {} }
local LANG_CODE = { ["English"] = "en", ["Tiếng Việt"] = "vi", ["ไทย"] = "th", en = "en", vi = "vi", th = "th" }
local LANG_NAME = { en = "English", vi = "Tiếng Việt", th = "ไทย" }
local LANG_FILE = "MarvenRiz_Lang.txt"
pcall(function()
	if isfile and isfile(LANG_FILE) then
		local raw = tostring(readfile(LANG_FILE)):gsub("%s", "")
		if LANG_CODE[raw] then I18N.cur = LANG_CODE[raw] end
	end
end)

-- phrase table {English, Tiếng Việt, ไทย}; matched longest-first at word boundaries, anything missing stays English
local PHRASES = {
	-- tabs / pages / sections
	{"Setting","Cài đặt","ตั้งค่า"}, {"Other","Khác","อื่น ๆ"}, {"Main","Chính","หลัก"}, {"Config","Cấu hình","คอนฟิก"},
	{"Profiles","Hồ sơ","โปรไฟล์"}, {"Profile","Hồ sơ","โปรไฟล์"}, {"New profile","Hồ sơ mới","โปรไฟล์ใหม่"},
	{"Island & Store","Đảo & Kho","เกาะและคลัง"}, {"Weapon Craft","Chế tạo vũ khí","คราฟต์อาวุธ"},
	{"Fishing","Câu cá","ตกปลา"}, {"Random","Random","สุ่ม"}, {"Guarantee","Đảm bảo","การันตี"}, {"Progress","Tiến độ","ความคืบหน้า"},
	{"Status","Trạng thái","สถานะ"}, {"Farm","Farm","ฟาร์ม"}, {"Boss","Boss","บอส"}, {"Raid Gate","Cổng Raid","ประตูเรด"},
	{"Language","Ngôn ngữ","ภาษา"}, {"Automation","Tự động hóa","ระบบอัตโนมัติ"}, {"Utilities","Tiện ích","ยูทิลิตี้"}, {"Settings","Cài đặt","ตั้งค่า"},
	{"Combat","Chiến đấu","การต่อสู้"}, {"Interface","Giao diện","อินเทอร์เฟซ"},
	-- farm / mob
	{"Auto Farm Items","Tự động farm vật phẩm","ฟาร์มไอเทมอัตโนมัติ"}, {"Auto Farm","Tự động farm","ฟาร์มอัตโนมัติ"},
	{"Auto Farm / Auto Boss is OFF","Auto Farm / Auto Boss đang TẮT","Auto Farm / Auto Boss ปิดอยู่"},
	{"Auto Farm teleports to the nearest mob with this name.","Auto Farm dịch chuyển đến quái gần nhất có tên này.","Auto Farm จะวาร์ปไปหามอนสเตอร์ที่ใกล้ที่สุดที่มีชื่อนี้"},
	{"Auto Farm will attack: ","Auto Farm sẽ đánh: ","Auto Farm จะโจมตี: "},
	{"Select Mob","Chọn quái","เลือกมอนสเตอร์"}, {"Target Mob","Quái mục tiêu","มอนสเตอร์เป้าหมาย"},
	{"Target selected","Đã chọn mục tiêu","เลือกเป้าหมายแล้ว"}, {"Target: ","Mục tiêu: ","เป้าหมาย: "}, {"(none)","(chưa có)","(ไม่มี)"},
	{"Pick a mob from the list on the right.","Chọn quái từ danh sách bên phải.","เลือกมอนสเตอร์จากรายการด้านขวา"},
	{"Pick a weapon on the left.","Chọn vũ khí ở bên trái.","เลือกอาวุธทางด้านซ้าย"},
	{"Scanning...","Đang quét...","กำลังสแกน..."}, {"Wait 1-2 seconds.","Chờ 1-2 giây.","รอ 1-2 วินาที"},
	{"Loading drop list...","Đang tải danh sách vật phẩm rơi...","กำลังโหลดรายการดรอป..."}, {"Reading...","Đang đọc...","กำลังอ่าน..."},
	{"Showing: ","Đang hiện: ","แสดง: "}, {" groups / "," nhóm / "," กลุ่ม / "}, {" mobs"," quái"," มอนสเตอร์"},
	{"Farming","Đang farm","กำลังฟาร์ม"}, {"farming","đang farm","กำลังฟาร์ม"},
	-- boss
	{"Boss Selection","Chọn boss","เลือกบอส"}, {"Select bosses","Chọn các boss","เลือกบอส (หลายตัว)"}, {"Select boss","Chọn boss","เลือกบอส"},
	{"Auto Boss Summon","Tự động gọi boss","เรียกบอสอัตโนมัติ"}, {"Auto Boss","Tự động đánh boss","ตีบอสอัตโนมัติ"},
	{"Boss spawn: ","Boss xuất hiện: ","บอสเกิด: "}, {"Boss spawn","Boss xuất hiện","บอสเกิด"},
	{"Fighting ","Đang đánh ","กำลังสู้กับ "}, {"Boss defeated - next round","Đã hạ boss - vòng tiếp theo","ฆ่าบอสแล้ว - รอบถัดไป"},
	{"Boss killed instantly - next round","Boss chết ngay - vòng tiếp theo","บอสตายทันที - รอบถัดไป"},
	{"Boss defeated - checking materials","Đã hạ boss - kiểm tra nguyên liệu","ฆ่าบอสแล้ว - ตรวจสอบวัตถุดิบ"},
	{"Summoned - waiting for the boss","Đã gọi - chờ boss xuất hiện","เรียกแล้ว - รอบอสเกิด"},
	{"Boss did not appear - rechecking materials (no blind re-summon)","Boss không xuất hiện - kiểm tra lại nguyên liệu (không gọi mù)","บอสไม่เกิด - ตรวจสอบวัตถุดิบอีกครั้ง (ไม่เรียกซ้ำมั่ว)"},
	{"Boss did not appear - retrying","Boss không xuất hiện - thử lại","บอสไม่เกิด - ลองใหม่"},
	{"Boss did not appear - rechecking","Boss không xuất hiện - kiểm tra lại","บอสไม่เกิด - ตรวจสอบอีกครั้ง"},
	{"Boss did not spawn (missing items?) - retry ","Boss không xuất hiện (thiếu vật phẩm?) - thử lại ","บอสไม่เกิด (ไอเทมไม่พอ?) - ลองใหม่ "},
	{"Summon failed 3 times - pausing 10s","Gọi thất bại 3 lần - tạm dừng 10 giây","เรียกล้มเหลว 3 ครั้ง - หยุดพัก 10 วินาที"},
	{"Summon not accepted (no boss, nothing consumed) - retry ","Gọi không được chấp nhận (không có boss, không mất đồ) - thử lại ","เรียกไม่สำเร็จ (ไม่มีบอส ไม่เสียของ) - ลองใหม่ "},
	{"Summon not accepted (nothing consumed) - retry ","Gọi không được chấp nhận (không mất đồ) - thử lại ","เรียกไม่สำเร็จ (ไม่เสียของ) - ลองใหม่ "},
	{"Summon not registered - retry ","Gọi chưa được ghi nhận - thử lại ","เรียกยังไม่ถูกบันทึก - ลองใหม่ "},
	{"Summon remote not found","Không tìm thấy remote gọi boss","ไม่พบ remote สำหรับเรียกบอส"},
	{"Summon NPC not available","NPC gọi không khả dụng","NPC เรียกบอสใช้งานไม่ได้"},
	{"Summon Raid prompt not available","Prompt Summon Raid không khả dụng","Prompt Summon Raid ใช้งานไม่ได้"},
	{"Summoning ","Đang gọi ","กำลังเรียก "}, {"Summoned","Đã gọi","เรียกแล้ว"},
	{"Server ignored the packet - trying next to the NPC...","Server bỏ qua gói tin - thử đứng cạnh NPC...","เซิร์ฟเวอร์ไม่สนใจแพ็กเก็ต - ลองยืนข้าง NPC..."},
	{"Going to the summon NPC...","Đang đi đến NPC gọi boss...","กำลังไปหา NPC เรียกบอส..."}, {"Going to ","Đang đi đến ","กำลังไปที่ "},
	{"Could not stay at the NPC - retry ","Không thể đứng ở NPC - thử lại ","ยืนที่ NPC ไม่ได้ - ลองใหม่ "},
	{"Clicked the NPC - checking...","Đã bấm NPC - đang kiểm tra...","คลิก NPC แล้ว - กำลังตรวจสอบ..."},
	{"Taking Sun + Cloud out of the inventory...","Đang lấy Sun + Cloud ra khỏi túi...","กำลังนำ Sun + Cloud ออกจากช่องเก็บของ..."},
	{"Could not take Sun / Cloud out - retry ","Không lấy được Sun / Cloud - thử lại ","นำ Sun / Cloud ออกไม่ได้ - ลองใหม่ "},
	{"Missing Sun/Cloud - fighting Cloud Pirate","Thiếu Sun/Cloud - đánh Cloud Pirate","ขาด Sun/Cloud - สู้กับ Cloud Pirate"},
	{"No Von Soul - farming Jester","Không có Von Soul - farm Jester","ไม่มี Von Soul - ฟาร์ม Jester"},
	{"No Von Soul (Backpack or storage)","Không có Von Soul (túi hoặc kho)","ไม่มี Von Soul (กระเป๋าหรือคลัง)"},
	{"Taking 1 Von Soul...","Đang lấy 1 Von Soul...","กำลังนำ Von Soul 1 ชิ้นออก..."},
	{"Executor has no fireclickdetector","Executor không có fireclickdetector","Executor ไม่มี fireclickdetector"},
	{"Turn off the other Auto Boss toggles first","Hãy tắt các Auto Boss khác trước","ปิด Auto Boss อื่นก่อน"},
	{"Paused: boss did not spawn in ","Tạm dừng: boss không xuất hiện trong ","หยุดชั่วคราว: บอสไม่เกิดภายใน "},
	{"(check materials)","(kiểm tra nguyên liệu)","(ตรวจสอบวัตถุดิบ)"},
	{"STOPPED: one summon consumed ","ĐÃ DỪNG: một lần gọi đã tiêu tốn ","หยุดแล้ว: การเรียกหนึ่งครั้งใช้ไป "},
	{"STOPPED summoning: ","ĐÃ DỪNG gọi: ","หยุดเรียกแล้ว: "}, {"(expected ","(dự kiến ","(คาดว่า "},
	{"Materials protected.","Nguyên liệu được bảo vệ.","วัตถุดิบถูกป้องกันไว้"},
	{"Waiting for ","Đang chờ ","กำลังรอ "}, {"Waiting","Đang chờ","กำลังรอ"}, {"Need ","Cần ","ต้องการ "}, {"(have ","(đang có ","(มี "},
	{" - farming "," - đang farm "," - ฟาร์ม "}, {"Godzilla + ","Godzilla + ","Godzilla + "}, {"retry ","thử lại ","ลองใหม่ "},
	{"not found","không tìm thấy","ไม่พบ"}, {"Error: ","Lỗi: ","ข้อผิดพลาด: "},
	-- raid gate / castle
	{"Auto Open Raid Gate","Tự động mở cổng Raid","เปิดประตูเรดอัตโนมัติ"}, {"Auto Open Gate","Tự động mở cổng","เปิดประตูอัตโนมัติ"},
	{"Auto ALL Raid","Tự động tất cả Raid","เรดทั้งหมดอัตโนมัติ"}, {"Auto Skip Wave","Tự động bỏ qua wave","ข้ามเวฟอัตโนมัติ"},
	{"Auto Replay","Tự động chơi lại","เล่นซ้ำอัตโนมัติ"}, {"(until out of tickets)","(đến khi hết vé)","(จนกว่าตั๋วจะหมด)"},
	{"Auto Claim","Tự động nhận","รับอัตโนมัติ"}, {"(when cur/max is full)","(khi cur/max đầy)","(เมื่อ cur/max เต็ม)"},
	{"Check / claim now","Kiểm tra / nhận ngay","ตรวจสอบ / รับทันที"}, {"Gate","Cổng","ประตู"},
	{"Turn off Auto Farm / Auto Boss first","Hãy tắt Auto Farm / Auto Boss trước","ปิด Auto Farm / Auto Boss ก่อน"},
	{"Gate open - waiting to enter the raid","Cổng đã mở - chờ vào raid","ประตูเปิดแล้ว - รอเข้าเรด"},
	{"Gate used - waiting for the teleport (no new ticket)","Đã dùng cổng - chờ dịch chuyển (không tốn vé mới)","ใช้ประตูแล้ว - รอวาร์ป (ไม่เสียตั๋วใหม่)"},
	{"Out of ","Hết ","หมด "}, {"Inventory remote not found","Không tìm thấy remote túi đồ","ไม่พบ remote ของช่องเก็บของ"},
	{"Could not take out ","Không lấy ra được ","นำออกไม่ได้ "}, {"Opening ","Đang mở ","กำลังเปิด "}, {" gate..."," cổng..."," ประตู..."},
	{"Ticket used - waiting for the teleport","Đã dùng vé - chờ dịch chuyển","ใช้ตั๋วแล้ว - รอวาร์ป"},
	{"Gate did not appear","Cổng không xuất hiện","ประตูไม่ปรากฏ"},
	{"Stopped after 3 failures - toggle off/on to retry","Đã dừng sau 3 lần thất bại - tắt/bật lại để thử","หยุดหลังล้มเหลว 3 ครั้ง - ปิด/เปิดใหม่เพื่อลองอีกครั้ง"},
	{"ON - Auto Start / Farm / Replay","BẬT - Tự động Start / Farm / Replay","เปิด - Start / Farm / Replay อัตโนมัติ"},
	{"Opening Rush gate...","Đang mở cổng Rush...","กำลังเปิดประตู Rush..."}, {"Opening Raid gate...","Đang mở cổng Raid...","กำลังเปิดประตู Raid..."},
	{"Leaving raid map... (","Đang rời map raid... (","กำลังออกจากแมพเรด... ("}, {"Could not leave the raid map","Không rời được map raid","ออกจากแมพเรดไม่ได้"},
	{"Raiding (no Gold task attached)","Đang raid (không có nhiệm vụ Gold)","กำลังเรด (ไม่มีงาน Gold)"},
	{"[TEST] would ","[TEST] sẽ ","[TEST] จะ "}, {"(spending is off)","(tắt chi tiêu)","(ปิดการใช้จ่าย)"},
	{"ON","BẬT","เปิด"}, {"OFF","TẮT","ปิด"},
	-- weapons / skills
	{"Weapon lock","Khóa vũ khí","ล็อกอาวุธ"}, {"Weapons","Vũ khí","อาวุธ"}, {"Weapon","Vũ khí","อาวุธ"},
	{"(max ","(tối đa ","(สูงสุด "}, {"(select up to ","(chọn tối đa ","(เลือกได้สูงสุด "},
	{" weapons allowed."," vũ khí được phép."," อาวุธที่อนุญาต"}, {"Only ","Chỉ ","เพียง "},
	{"Deselect one to pick another.","Bỏ chọn một cái để chọn cái khác.","ยกเลิกเลือกอันหนึ่งเพื่อเลือกอันอื่น"},
	{"Removed weapons you no longer have.","Đã gỡ các vũ khí bạn không còn.","นำอาวุธที่คุณไม่มีแล้วออก"},
	{"Auto Skills","Tự động kỹ năng","สกิลอัตโนมัติ"}, {"(every selected weapon)","(mọi vũ khí đã chọn)","(ทุกอาวุธที่เลือก)"},
	{"Skill status","Trạng thái kỹ năng","สถานะสกิล"}, {"Last cast: ","Lần dùng cuối: ","ใช้ล่าสุด: "},
	{"Autu Transform","Tự động biến hình","แปลงร่างอัตโนมัติ"}, {"Auto Transform","Tự động biến hình","แปลงร่างอัตโนมัติ"},
	{"Farm Position","Vị trí farm","ตำแหน่งฟาร์ม"}, {"Attack Position","Vị trí đánh","ตำแหน่งโจมตี"},
	{"Follow Distance","Khoảng cách bám","ระยะติดตาม"}, {"Scan Range","Phạm vi quét","ระยะสแกน"},
	-- ESP / island
	{"Enable ESP","Bật ESP","เปิด ESP"}, {"Highlight Color","Màu viền sáng","สีไฮไลต์"}, {"Highlight","Viền sáng","ไฮไลต์"},
	{"(outline)","(viền)","(เส้นขอบ)"}, {"Billboard","Bảng tên","ป้ายชื่อ"}, {"(HP + name)","(HP + tên)","(HP + ชื่อ)"},
	{"Island Color","Màu đảo","สีเกาะ"}, {"Island","Đảo","เกาะ"}, {"Nearest islands","Đảo gần nhất","เกาะที่ใกล้ที่สุด"},
	{"Teleport to Island","Dịch chuyển đến đảo","วาร์ปไปเกาะ"}, {"Teleport","Dịch chuyển","วาร์ป"},
	{"Select an island first.","Hãy chọn đảo trước.","กรุณาเลือกเกาะก่อน"}, {"No islands found.","Không tìm thấy đảo.","ไม่พบเกาะ"},
	{"Current: ","Hiện tại: ","ปัจจุบัน: "}, {"Turn on Island ESP to see them.","Bật Island ESP để xem.","เปิด Island ESP เพื่อดู"},
	-- menu / graphics
	{"Menu & Graphics","Menu & Đồ họa","เมนูและกราฟิก"}, {"Layout","Bố cục","เลย์เอาต์"}, {"Menu Size","Kích thước menu","ขนาดเมนู"},
	{"Farm, Boss and Raid Gate pages","Các trang Farm, Boss và Cổng Raid","หน้า Farm, Boss และ Raid Gate"},
	{"Small / Medium / Large","Nhỏ / Vừa / Lớn","เล็ก / กลาง / ใหญ่"},
	{"Disable VFX, Disable Screen Shake","Tắt VFX, tắt rung màn hình","ปิด VFX, ปิดจอสั่น"}, {"Disable VFX","Tắt VFX","ปิด VFX"},
	{"Ultra Low VFX","VFX siêu thấp","VFX ต่ำสุด"}, {"(max FPS)","(FPS tối đa)","(FPS สูงสุด)"},
	{"Strongest: shadows, bloom/blur, materials, textures, water, fog. For weak devices","Mạnh nhất: bóng đổ, bloom/blur, vật liệu, texture, nước, sương mù. Dành cho máy yếu","แรงสุด: เงา, bloom/blur, วัสดุ, เท็กซ์เจอร์, น้ำ, หมอก สำหรับเครื่องสเปกต่ำ"},
	{"Map Culling","Ẩn map xa","ซ่อนแมพที่ไกล"}, {"(keep current area only)","(chỉ giữ khu vực hiện tại)","(เก็บเฉพาะพื้นที่ปัจจุบัน)"},
	{"Hides far map pieces, restores them automatically when an Auto feature teleports you. Terrain is not affected","Ẩn các phần map ở xa, tự khôi phục khi tính năng Auto dịch chuyển bạn. Terrain không bị ảnh hưởng","ซ่อนส่วนแมพที่ไกล และคืนค่าอัตโนมัติเมื่อฟีเจอร์ Auto วาร์ปคุณ ไม่กระทบ Terrain"},
	{"Map Keep Radius","Bán kính giữ map","รัศมีเก็บแมพ"},
	{"Smaller = more FPS, larger = safer","Nhỏ hơn = nhiều FPS hơn, lớn hơn = an toàn hơn","เล็กลง = FPS มากขึ้น, ใหญ่ขึ้น = ปลอดภัยกว่า"},
	{"Auto-load after map change","Tự tải lại sau khi đổi map","โหลดอัตโนมัติหลังเปลี่ยนแมพ"},
	{"OFF = the script will not reload / resume Auto Rank by itself after you leave or rejoin a map (Auto Rank raids then need a manual re-execute)","TẮT = script sẽ không tự tải lại / tiếp tục Auto Rank sau khi bạn rời hoặc vào lại map (raid Auto Rank khi đó cần chạy lại thủ công)","ปิด = สคริปต์จะไม่โหลด/ทำ Auto Rank ต่อเองหลังคุณออกหรือเข้าแมพใหม่ (เรด Auto Rank ต้องรันสคริปต์ใหม่เอง)"},
	-- random / stats / rank
	{"Auto Random Chance","Tự động Random Chance","สุ่ม Random Chance อัตโนมัติ"}, {"Auto Random Stats","Tự động random chỉ số","สุ่มสเตตัสอัตโนมัติ"},
	{"Stats Status","Trạng thái chỉ số","สถานะสเตตัส"}, {"Stats Key","Chìa khóa chỉ số","กุญแจสเตตัส"},
	{"Stats","Chỉ số","สเตตัส"}, {"(multi-select)","(chọn nhiều)","(เลือกหลายรายการ)"},
	{"Amount per roll","Số lượng mỗi lần quay","จำนวนต่อการสุ่ม"}, {"Use Gems when out of","Dùng Gems khi hết","ใช้ Gems เมื่อหมด"},
	{"Remaining: ","Còn lại: ","คงเหลือ: "}, {"No rolls yet.","Chưa quay lần nào.","ยังไม่ได้สุ่ม"},
	{"Auto Rank Up","Tự động lên Rank","อัพแรงก์อัตโนมัติ"}, {"Auto Rank","Tự động Rank","แรงก์อัตโนมัติ"},
	{"Rank up","Lên Rank","อัพแรงก์"}, {"Target rank","Rank mục tiêu","แรงก์เป้าหมาย"},
	-- items / store
	{"Auto Store Items","Tự động cất vật phẩm","เก็บไอเทมอัตโนมัติ"}, {"Auto Store","Tự động cất đồ","เก็บของอัตโนมัติ"},
	{"Items","Vật phẩm","ไอเทม"}, {"(empty = all)","(để trống = tất cả)","(ว่าง = ทั้งหมด)"}, {"Select items","Chọn vật phẩm","เลือกไอเทม"},
	{"Item status","Trạng thái vật phẩm","สถานะไอเทม"}, {"Refresh item list","Làm mới danh sách vật phẩm","รีเฟรชรายการไอเทม"},
	{"Select at least one item.","Hãy chọn ít nhất một vật phẩm.","เลือกอย่างน้อยหนึ่งไอเทม"},
	{"Waiting for a boss that drops the selected items.","Đang chờ boss rơi vật phẩm đã chọn.","กำลังรอบอสที่ดรอปไอเทมที่เลือก"},
	{"Drop list ready.","Danh sách vật phẩm rơi đã sẵn sàng.","รายการดรอปพร้อมแล้ว"}, {"Items found: ","Đã tìm thấy vật phẩm: ","พบไอเทม: "},
	-- fishing / craft / grimoire
	{"Auto Fishing","Tự động câu cá","ตกปลาอัตโนมัติ"}, {"Auto walk to fishing spot","Tự động đi đến điểm câu cá","เดินไปจุดตกปลาอัตโนมัติ"},
	{"Paused: boss / farm target active.","Tạm dừng: đang có mục tiêu boss / farm.","หยุดชั่วคราว: มีเป้าหมายบอส / ฟาร์มอยู่"},
	{"No 'Fishing' prompt found.","Không tìm thấy prompt 'Fishing'.","ไม่พบ prompt 'Fishing'"},
	{"Too far - walk closer.","Quá xa - hãy lại gần hơn.","ไกลเกินไป - เดินเข้าไปใกล้ ๆ"},
	{"Moved to the fishing spot.","Đã đến điểm câu cá.","ไปถึงจุดตกปลาแล้ว"}, {"Fishing...","Đang câu cá...","กำลังตกปลา..."},
	{"FishingEvent remote not found.","Không tìm thấy remote FishingEvent.","ไม่พบ remote FishingEvent"}, {"Clicking: ","Đang bấm: ","กำลังคลิก: "},
	{"Craft x1","Chế tạo x1","คราฟต์ x1"}, {"Cannot craft","Không thể chế tạo","คราฟต์ไม่ได้"}, {"Craft","Chế tạo","คราฟต์"},
	{"Recipe","Công thức","สูตร"}, {"ready to craft","sẵn sàng chế tạo","พร้อมคราฟต์"}, {"missing items","thiếu vật phẩm","ไอเทมไม่ครบ"},
	{"Grimoire status","Trạng thái Grimoire","สถานะ Grimoire"}, {"Auto Grimoire","Tự động Grimoire","Grimoire อัตโนมัติ"},
	{"(craft, farm missing orbs)","(chế tạo, farm orb còn thiếu)","(คราฟต์ ฟาร์มออร์บที่ขาด)"},
	{"You already have ","Bạn đã có ","คุณมี "}, {" - Auto is blocked"," - Auto bị chặn"," - Auto ถูกบล็อก"},
	{"You already own ","Bạn đã sở hữu ","คุณมี "}, {"Needs: ","Cần: ","ต้องการ: "}, {"Crafting ","Đang chế tạo ","กำลังคราฟต์ "},
	{"No farm source for ","Không có nguồn farm cho ","ไม่มีแหล่งฟาร์มสำหรับ "},
	{"Waiting for you to get: ","Đang chờ bạn lấy: ","กำลังรอให้คุณหา: "}, {"(no auto farm for it)","(không có auto farm cho nó)","(ไม่มีฟาร์มอัตโนมัติ)"},
	{"Last claimed: ","Nhận lần cuối: ","รับล่าสุด: "}, {"(total ","(tổng ","(รวม "},
	-- config tab
	{"How to use","Cách dùng","วิธีใช้"},
	{"Pick a profile, press Save to store all your current settings, and Load to restore them later. Turn on Auto-load to restore it every time the script starts.","Chọn một hồ sơ, bấm Save để lưu toàn bộ cài đặt hiện tại và Load để khôi phục sau. Bật Auto-load để tự khôi phục mỗi khi script khởi động.","เลือกโปรไฟล์ กด Save เพื่อบันทึกการตั้งค่าทั้งหมด และ Load เพื่อโหลดกลับมา เปิด Auto-load เพื่อโหลดอัตโนมัติทุกครั้งที่สคริปต์เริ่มทำงาน"},
	{"Which saved setup to use","Dùng cấu hình đã lưu nào","ใช้การตั้งค่าที่บันทึกไว้อันไหน"},
	{"Save current settings into the selected profile","Lưu cài đặt hiện tại vào hồ sơ đã chọn","บันทึกการตั้งค่าปัจจุบันลงในโปรไฟล์ที่เลือก"},
	{"Apply the selected profile","Áp dụng hồ sơ đã chọn","ใช้โปรไฟล์ที่เลือก"},
	{"Auto-load on start","Tự tải khi khởi động","โหลดอัตโนมัติเมื่อเริ่ม"},
	{"Load the selected profile automatically next time","Tự tải hồ sơ đã chọn vào lần sau","โหลดโปรไฟล์ที่เลือกอัตโนมัติในครั้งถัดไป"},
	{"Type a name, press Enter","Nhập tên, bấm Enter","พิมพ์ชื่อแล้วกด Enter"},
	{"Saved profile: ","Đã lưu hồ sơ: ","บันทึกโปรไฟล์แล้ว: "}, {"Loaded profile: ","Đã tải hồ sơ: ","โหลดโปรไฟล์แล้ว: "},
	{"Auto-load: ","Tự tải: ","โหลดอัตโนมัติ: "}, {"Auto-load turned off","Đã tắt tự tải","ปิดการโหลดอัตโนมัติแล้ว"},
	{"Failed (your executor may not support file saving)","Thất bại (executor của bạn có thể không hỗ trợ lưu file)","ล้มเหลว (executor ของคุณอาจไม่รองรับการบันทึกไฟล์)"},
	{" selected - press Save to create it"," đã chọn - bấm Save để tạo"," ถูกเลือกแล้ว - กด Save เพื่อสร้าง"},
	{"Pick a color: ","Chọn màu: ","เลือกสี: "}, {" - click to open the palette"," - bấm để mở bảng màu"," - คลิกเพื่อเปิดจานสี"},
	{"Save","Lưu","บันทึก"}, {"Load","Tải","โหลด"},
}

local cache, ccount = {}, 0
local EXACT, BYFIRST = {}, {}
for _, p in ipairs(PHRASES) do EXACT[p[1]] = p end
do
	for en, p in pairs(EXACT) do
		local b = en:byte(1)
		BYFIRST[b] = BYFIRST[b] or {}
		table.insert(BYFIRST[b], p)
	end
	for _, list in pairs(BYFIRST) do table.sort(list, function(a, b) return #a[1] > #b[1] end) end
end
local function isAlnum(b) return b and ((b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122)) end

local function translate(s, idx)
	local ex = EXACT[s]
	if ex then return ex[idx] end
	local out, i, n = {}, 1, #s
	while i <= n do
		local hit
		local list = BYFIRST[s:byte(i)]
		if list then
			for _, p in ipairs(list) do
				local en = p[1]
				local len = #en
				if s:sub(i, i + len - 1) == en
					and not (isAlnum(en:byte(1)) and isAlnum(s:byte(i - 1)))
					and not (isAlnum(en:byte(len)) and isAlnum(s:byte(i + len))) then
					hit = p
					break
				end
			end
		end
		if hit then
			out[#out + 1] = hit[idx]
			i = i + #hit[1]
		else
			out[#out + 1] = s:sub(i, i)
			i = i + 1
		end
	end
	return table.concat(out)
end

local function T(s)
	if type(s) ~= "string" or s == "" or I18N.cur == "en" then return s end
	local hit = cache[s]
	if hit then return hit end
	local out = translate(s, I18N.cur == "vi" and 2 or 3)
	if ccount > 1500 then cache, ccount = {}, 0 end
	cache[s] = out
	ccount = ccount + 1
	return out
end

function I18N.track(title, desc, ph)
	local rec = { title = title, desc = desc, ph = ph, lt = T(title), ld = T(desc), lp = T(ph) }
	I18N.recs[#I18N.recs + 1] = rec
	return rec
end

local function relabel(rec)
	local fr = rec.frame
	if not (fr and fr.Parent) then return end
	local nt, nd, np = T(rec.title), T(rec.desc), T(rec.ph)
	for _, d in ipairs(fr:GetDescendants()) do
		if d:IsA("TextLabel") then
			if rec.lt and rec.lt ~= "" and d.Text == rec.lt then d.Text = nt
			elseif rec.ld and rec.ld ~= "" and d.Text == rec.ld then d.Text = nd end
		elseif d:IsA("TextBox") and rec.lp and rec.lp ~= "" and d.PlaceholderText == rec.lp then
			d.PlaceholderText = np
		end
	end
	rec.lt, rec.ld, rec.lp = nt, nd, np
end

function I18N.name() return LANG_NAME[I18N.cur] end
function I18N.set(v)
	local code = LANG_CODE[v]
	if not code or code == I18N.cur then return end
	I18N.cur = code
	cache, ccount = {}, 0
	pcall(function() if writefile then writefile(LANG_FILE, code) end end)
	for _, rec in ipairs(I18N.recs) do pcall(relabel, rec) end
	for _, t in ipairs(I18N.tabs) do
		pcall(function() if t.label and t.label.Parent then t.label.Text = T(t.name) end end)
	end
	for _, fn in ipairs(I18N.listeners) do pcall(fn) end
end
Library.I18N, Library.T = I18N, T

---------------------------------------------------------------- notifications
local noteGui
function Library:Notify(o)
	o = o or {}
	if not (noteGui and noteGui.Parent) then
		noteGui = Instance.new("ScreenGui")
		noteGui.Name, noteGui.ResetOnSpawn, noteGui.DisplayOrder = "RedzNotify", false, 1000
		noteGui.Parent = guiParent()
		local holder = Instance.new("Frame", noteGui)
		holder.Name, holder.BackgroundTransparency = "Holder", 1
		holder.Size, holder.Position = UDim2.new(0, 240, 1, -20), UDim2.new(1, -250, 0, 0)
		local l = Instance.new("UIListLayout", holder)
		l.VerticalAlignment, l.Padding = Enum.VerticalAlignment.Bottom, UDim.new(0, 6)
	end
	local f = Instance.new("TextLabel")
	f.Size, f.AutomaticSize = UDim2.new(1, 0, 0, 40), Enum.AutomaticSize.Y
	f.BackgroundColor3, f.BorderSizePixel = Color3.fromRGB(25, 25, 25), 0
	f.TextColor3, f.Font, f.TextSize = Color3.fromRGB(240, 240, 240), Enum.Font.GothamMedium, 12
	f.TextWrapped, f.TextXAlignment = true, Enum.TextXAlignment.Left
	f.Text = T(tostring(o.Title or "Notification")) .. "\n" .. T(tostring(o.Description or ""))
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
	local pad = Instance.new("UIPadding", f)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	f.Parent = noteGui.Holder
	task.delay(o.Duration or 3, function() f:Destroy() end)
end

---------------------------------------------------------------- color palette popup
local ColorPopup
local function openColorPopup(title, color, onChange)
	local UIS = game:GetService("UserInputService")
	local accent = Win and Win.Accent or Color3.fromRGB(20, 85, 230)
	local h, sat, val = color:ToHSV()
	local P = ColorPopup
	if not P or not P.frame.Parent then
		local gui = findRedzGui()
		if not gui then return end
		P = {}
		ColorPopup = P
		local function corner(o, r) local c = Instance.new("UICorner", o); c.CornerRadius = UDim.new(0, r); return c end
		local function stroke(o, col, th) local st = Instance.new("UIStroke", o); st.Color, st.Thickness = col, th; return st end

		local f = Instance.new("Frame")
		f.Name, f.Active, f.BorderSizePixel, f.ZIndex = "ColorPalette", true, 0, 100
		f.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(250, 216)
		corner(f, 10); stroke(f, accent, 1.5)
		f.Parent = gui
		P.frame = f

		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromOffset(12, 6), UDim2.fromOffset(200, 22)
		t.Font, t.TextSize, t.TextXAlignment = Enum.Font.GothamBold, 12, Enum.TextXAlignment.Left
		t.TextColor3, t.Text = Color3.fromRGB(238, 242, 250), "Color"
		t.Parent = f
		P.title = t

		local x = Instance.new("TextButton")
		x.Text, x.Font, x.TextSize, x.AutoButtonColor = "X", Enum.Font.GothamBold, 12, false
		x.TextColor3, x.BackgroundTransparency = Color3.fromRGB(150, 165, 195), 1
		x.AnchorPoint, x.Position, x.Size = Vector2.new(1, 0), UDim2.new(1, -6, 0, 6), UDim2.fromOffset(22, 22)
		x.Parent = f
		x.Activated:Connect(function() f.Visible = false end)

		-- saturation / value square
		local sv = Instance.new("Frame")
		sv.Name, sv.BorderSizePixel = "SV", 0
		sv.Position, sv.Size = UDim2.fromOffset(12, 34), UDim2.fromOffset(192, 132)
		corner(sv, 4)
		sv.Parent = f
		local white = Instance.new("Frame")
		white.BorderSizePixel, white.Size, white.BackgroundColor3 = 0, UDim2.fromScale(1, 1), Color3.new(1, 1, 1)
		corner(white, 4)
		local wg = Instance.new("UIGradient", white)
		wg.Transparency = NumberSequence.new(0, 1)
		white.Parent = sv
		local black = Instance.new("Frame")
		black.BorderSizePixel, black.Size, black.BackgroundColor3 = 0, UDim2.fromScale(1, 1), Color3.new(0, 0, 0)
		corner(black, 4)
		local bg = Instance.new("UIGradient", black)
		bg.Rotation, bg.Transparency = 90, NumberSequence.new(1, 0)
		black.Parent = sv
		local svCur = Instance.new("Frame")
		svCur.BackgroundTransparency, svCur.Size, svCur.AnchorPoint = 1, UDim2.fromOffset(12, 12), Vector2.new(0.5, 0.5)
		corner(svCur, 6); stroke(svCur, Color3.new(1, 1, 1), 2)
		svCur.Parent = sv
		P.sv, P.svCur = sv, svCur

		-- hue bar
		local hue = Instance.new("Frame")
		hue.Name, hue.BorderSizePixel, hue.BackgroundColor3 = "Hue", 0, Color3.new(1, 1, 1)
		hue.Position, hue.Size = UDim2.fromOffset(212, 34), UDim2.fromOffset(24, 132)
		corner(hue, 4)
		local hg = Instance.new("UIGradient", hue)
		hg.Rotation = 90
		hg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)), ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)), ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
		})
		hue.Parent = f
		local hueCur = Instance.new("Frame")
		hueCur.BackgroundColor3, hueCur.Size, hueCur.AnchorPoint = Color3.new(1, 1, 1), UDim2.new(1, 6, 0, 4), Vector2.new(0.5, 0.5)
		hueCur.BorderSizePixel = 0
		corner(hueCur, 2); stroke(hueCur, Color3.new(0, 0, 0), 1)
		hueCur.Parent = hue
		P.hueCur = hueCur

		-- preview + hex + done
		local prev = Instance.new("Frame")
		prev.BorderSizePixel, prev.Position, prev.Size = 0, UDim2.fromOffset(12, 176), UDim2.fromOffset(40, 28)
		corner(prev, 6); stroke(prev, Color3.fromRGB(60, 70, 90), 1)
		prev.Parent = f
		P.prev = prev
		local hex = Instance.new("TextBox")
		hex.BackgroundColor3, hex.BorderSizePixel = Color3.fromRGB(18, 22, 32), 0
		hex.Position, hex.Size = UDim2.fromOffset(60, 176), UDim2.fromOffset(108, 28)
		hex.Font, hex.TextSize, hex.TextColor3 = Enum.Font.GothamMedium, 12, Color3.fromRGB(238, 242, 250)
		hex.PlaceholderText, hex.ClearTextOnFocus = "#RRGGBB", false
		corner(hex, 6)
		hex.Parent = f
		P.hex = hex
		local done = Instance.new("TextButton")
		done.Text, done.Font, done.TextSize, done.AutoButtonColor = "Done", Enum.Font.GothamBold, 12, false
		done.TextColor3, done.BackgroundColor3, done.BorderSizePixel = Color3.new(1, 1, 1), accent, 0
		done.Position, done.Size = UDim2.fromOffset(176, 176), UDim2.fromOffset(62, 28)
		corner(done, 6)
		done.Parent = f
		done.Activated:Connect(function() f.Visible = false end)

		-- keep children above the popup background (ZIndexBehavior.Global)
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("GuiObject") then
				local depth, p = 0, d
				while p ~= f do depth, p = depth + 1, p.Parent end
				d.ZIndex = f.ZIndex + depth
			end
		end
		black.ZIndex = white.ZIndex + 1
		svCur.ZIndex = black.ZIndex + 1

		local function render(fire)
			local c = Color3.fromHSV(P.h, P.s, P.v)
			sv.BackgroundColor3 = Color3.fromHSV(P.h, 1, 1)
			svCur.Position = UDim2.fromScale(P.s, 1 - P.v)
			hueCur.Position = UDim2.fromScale(0.5, P.h)
			prev.BackgroundColor3 = c
			hex.Text = string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
			if fire and P.onChange then P.onChange(c) end
		end
		P.render = render

		local function frac(v, a, size) return math.clamp((v - a) / size, 0, 1) end
		local dragSV, dragHue, dragWin
		local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
		local function setSV(i)
			P.s = frac(i.Position.X, sv.AbsolutePosition.X, sv.AbsoluteSize.X)
			P.v = 1 - frac(i.Position.Y, sv.AbsolutePosition.Y, sv.AbsoluteSize.Y)
			render(true)
		end
		local function setHue(i)
			P.h = math.min(frac(i.Position.Y, hue.AbsolutePosition.Y, hue.AbsoluteSize.Y), 0.999)
			render(true)
		end
		sv.InputBegan:Connect(function(i) if isPress(i) then dragSV = true; setSV(i) end end)
		hue.InputBegan:Connect(function(i) if isPress(i) then dragHue = true; setHue(i) end end)
		local winStart
		t.InputBegan:Connect(function(i)
			if isPress(i) then dragWin = { Vector2.new(i.Position.X, i.Position.Y), f.Position } end
		end)
		local conns = {}
		conns[1] = UIS.InputChanged:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
			if dragSV then setSV(i) elseif dragHue then setHue(i)
			elseif dragWin then
				local k = f.AbsoluteSize.X / f.Size.X.Offset
				local d = (Vector2.new(i.Position.X, i.Position.Y) - dragWin[1]) / k
				local p0 = dragWin[2]
				f.Position = UDim2.new(p0.X.Scale, p0.X.Offset + d.X, p0.Y.Scale, p0.Y.Offset + d.Y)
			end
		end)
		conns[2] = UIS.InputEnded:Connect(function(i)
			if isPress(i) then dragSV, dragHue, dragWin = false, false, nil end
		end)
		f.Destroying:Connect(function() for _, c in ipairs(conns) do c:Disconnect() end end)
		hex.FocusLost:Connect(function()
			local r, g, b = hex.Text:match("^#?(%x%x)(%x%x)(%x%x)$")
			if r then
				P.h, P.s, P.v = Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)):ToHSV()
				render(true)
			else
				render(false)
			end
		end)
	end
	P.onChange = onChange
	P.title.Text = T("Pick a color: ") .. T(tostring(title))
	P.h, P.s, P.v = h, sat, val
	P.render(false)
	P.frame.Visible = true
end

---------------------------------------------------------------- style
local STYLE = {
	accent = Color3.fromRGB(20, 85, 230), accent2 = Color3.fromRGB(70, 150, 255),
	cardBg = Color3.fromRGB(12, 16, 27), line = Color3.fromRGB(24, 40, 80),
}
local function tw(o, t, props)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
-- every element: rounded card with a thin outline that lights up smoothly on hover
function STYLE.card(frame)
	if not frame or not frame:IsA("TextButton") or frame:FindFirstChild("CardStroke") then return end
	frame.BackgroundColor3 = STYLE.cardBg
	local st = Instance.new("UIStroke")
	st.Name, st.Color, st.Thickness, st.Transparency = "CardStroke", STYLE.line, 1, 0.2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = frame
	frame.MouseEnter:Connect(function() tw(st, 0.18, { Color = STYLE.accent, Transparency = 0 }) end)
	frame.MouseLeave:Connect(function() tw(st, 0.25, { Color = STYLE.line, Transparency = 0.2 }) end)
end
-- section header: accent bar on the left + fading underline
function STYLE.section(frame)
	if not frame then return end
	frame.Size = UDim2.new(1, 0, 0, 28)
	local lbl = frame:FindFirstChildWhichIsA("TextLabel")
	if lbl then lbl.Position, lbl.TextSize = UDim2.new(0, 14, 0, 0), 13 end
	local bar = Instance.new("Frame")
	bar.Name, bar.BorderSizePixel, bar.BackgroundColor3 = "AccentBar", 0, STYLE.accent2
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, 0.5), UDim2.new(0, 3, 0.5, 0), UDim2.fromOffset(3, 14)
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	bar.Parent = frame
	local ln = Instance.new("Frame")
	ln.Name, ln.BorderSizePixel, ln.BackgroundColor3 = "Underline", 0, STYLE.accent
	ln.AnchorPoint, ln.Position, ln.Size = Vector2.new(0, 1), UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1)
	local g = Instance.new("UIGradient", ln)
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	ln.Parent = frame
end

---------------------------------------------------------------- elements
local function newSection(tab, index, title)
	local container, count = tab.Cont, 0
	-- each section has its own LayoutOrder range so elements added later stay in place
	local function place(create, order)
		if not order then
			count = count + 1
			order = index * 1000 + count
		end
		local handle = create()
		local kids = container:GetChildren()
		local frame = kids[#kids]
		frame.LayoutOrder = order
		STYLE.card(frame)
		return handle, frame, order
	end

	if title and title ~= "" then
		local secH, secF = place(function() return tab:AddSection({ T(title) }) end)
		STYLE.section(secF)
		I18N.listeners[#I18N.listeners + 1] = function() secH:Set(T(title)) end
	end

	local S = {}
	local function register(name, api)
		if name then Win.ConfigElements[name] = api end
		return api
	end

	function S:Button(c)
		local rec = I18N.track(c.Title, c.Desc)
		local _, bf = place(function() return tab:AddButton({ Name = T(c.Title), Desc = T(c.Desc), Callback = function() if c.Callback then c.Callback() end end }) end)
		rec.frame = bf
	end

	function S:Paragraph(c)
		local ot, oc = c.Title or "", c.Content or ""
		local p, frame = place(function() return tab:AddParagraph({ T(ot), T(oc) }) end)
		I18N.listeners[#I18N.listeners + 1] = function() p:SetTitle(T(ot)); p:SetDesc(T(oc)) end
		return {
			Frame = frame,
			SetTitle = function(a, b) ot = tostring(b == nil and a or b); p:SetTitle(T(ot)) end,
			SetContent = function(a, b) oc = tostring(b == nil and a or b); p:SetDesc(T(oc)) end,
		}
	end

	function S:Toggle(c)
		local state, disabled, t = c.Value == true, false, nil
		local rec, tf = I18N.track(c.Title, c.Desc)
		t, tf = place(function()
			return tab:AddToggle({ Name = T(c.Title), Desc = T(c.Desc), Default = state, Callback = function(v)
				if disabled and v then
					task.defer(function() t:Set(false, true) end)
					return
				end
				if SaveManager.Loading and v == state then return end
				state = v
				if c.Callback then c.Callback(v) end
			end })
		end)
		rec.frame = tf
		return register(not c.NoConfig and c.Title or nil, {
			Set = function(v)
				v = v == true
				if (disabled and v) or v == state then return end
				state = v
				t:Set(v, true)
				if SaveManager.Loading and c.Callback then c.Callback(v) end
			end,
			Get = function() return state end,
			SetDisabled = function(v)
				disabled = v and true or false
				if disabled and state then state = false; t:Set(false, true) end
			end,
		})
	end

	-- Redz has no stable API to reset a value, so the element is recreated in place
	local function rebuildable(create, rec)
		local handle, frame, order = place(create)
		if rec then rec.frame = frame end
		return function()
			local old = frame
			handle, frame = place(create, order)
			if rec then rec.frame = frame end
			old:Destroy()
		end
	end

	function S:Slider(c)
		local value = c.Value or c.Min or 0
		local rec = I18N.track(c.Title, c.Desc)
		local rebuild = rebuildable(function()
			return tab:AddSlider({ Name = T(c.Title), Desc = T(c.Desc), Min = c.Min or 0, Max = c.Max or 100, Increase = 1, Default = value, Callback = function(v)
				value = v
				if c.Callback then c.Callback(v) end
			end })
		end, rec)
		return register(not c.NoConfig and c.Title or nil, {
			Set = function(v) value = tonumber(v) or value; rebuild(); if SaveManager.Loading and c.Callback then c.Callback(value) end end,
			Get = function() return value end,
		})
	end

	local function dropdown(c)
		local multi, options = c.Multi == true, c.Options or {}
		local value = c.Value
		if multi then
			value = type(value) == "table" and value or {}
		elseif value == nil then
			value = options[1]
		end
		local function normalize()
			if multi then
				local kept = {}
				for _, v in ipairs(options) do
					if table.find(value, v) then kept[#kept + 1] = v end
				end
				value = kept
			elseif not table.find(options, value) then
				value = options[1]
			end
		end
		normalize()
		local generation, popup = 0, nil
		local rec = I18N.track(c.Title, c.Desc)
		local rebuild = rebuildable(function()
			generation = generation + 1
			local mine = generation
			local default = value
			if multi then
				default = {}
				for _, v in ipairs(value) do default[v] = true end
			end
			if popup then popup:Destroy(); popup = nil end -- old option list
			local gui = findRedzGui()
			local holder = gui and gui:FindFirstChild("Dropdown")
			local added
			local conn = holder and holder.ChildAdded:Connect(function(x) added = x end)
			task.defer(function() if conn then conn:Disconnect() end; if mine == generation then popup = added end end)
			return tab:AddDropdown({ Name = T(c.Title), Desc = T(c.Desc), Options = options, Default = default, MultiSelect = multi, MaxSelect = c.Max, OnMax = c.OnMax, Callback = function(sel)
				if mine ~= generation then return end
				if multi then
					local list = {}
					for _, v in ipairs(options) do
						if sel[v] then list[#list + 1] = v end
					end
					value = list
				else
					value = sel
				end
				if c.Callback then c.Callback(value) end
			end })
		end, rec)
		local api = {
			Get = function() return value end,
			Set = function(v) value = v; normalize(); rebuild(); if SaveManager.Loading and c.Callback then c.Callback(value) end end,
			Refresh = function(_, new) options = new or options; normalize(); rebuild() end,
		}
		return api
	end

	function S:Dropdown(c)
		if c.NoConfig then return dropdown(c) end
		return register(c.Title, dropdown(c))
	end

	-- Redz has no color picker: a button with a color swatch that opens a real palette popup
	function S:ColorPicker(c)
		local col = typeof(c.Value) == "Color3" and c.Value or Color3.new(1, 1, 1)
		local function hexOf(x) return string.format("%02X%02X%02X", math.floor(x.R * 255 + 0.5), math.floor(x.G * 255 + 0.5), math.floor(x.B * 255 + 0.5)) end
		local swatch, btn
		local function refresh()
			if swatch then swatch.BackgroundColor3 = col end
			if btn then btn:Set(T(c.Title), "#" .. hexOf(col) .. T(" - click to open the palette")) end
		end
		local frame
		btn, frame = place(function()
			return tab:AddButton({ Name = T(c.Title), Desc = "", Callback = function()
				openColorPopup(c.Title, col, function(nc)
					col = nc
					refresh()
					if c.Callback then c.Callback(nc) end
				end)
			end })
		end)
		swatch = Instance.new("Frame")
		swatch.Name, swatch.BorderSizePixel = "Swatch", 0
		swatch.AnchorPoint, swatch.Position, swatch.Size = Vector2.new(1, 0.5), UDim2.new(1, -34, 0.5, 0), UDim2.fromOffset(28, 16)
		Instance.new("UICorner", swatch).CornerRadius = UDim.new(0, 4)
		local st = Instance.new("UIStroke", swatch)
		st.Color, st.Thickness = Color3.fromRGB(70, 80, 105), 1
		swatch.Parent = frame
		refresh()
		I18N.listeners[#I18N.listeners + 1] = refresh
		return register(c.Title, {
			Get = function() return hexOf(col) end,
			Set = function(h)
				local r, g, b = tostring(h):match("^#?(%x%x)(%x%x)(%x%x)$")
				if not r then return end
				col = Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
				refresh()
				if c.Callback then c.Callback(col) end
			end,
		})
	end

	function S:Textbox(c)
		local text = c.Value or ""
		local rec = I18N.track(c.Title, nil, c.Placeholder)
		local _, tbf = place(function()
			return tab:AddTextBox({ Name = T(c.Title), Default = text, PlaceholderText = T(c.Placeholder), Callback = function(v)
				text = v
				if c.Callback then c.Callback(v) end
			end })
		end)
		rec.frame = tbf
		return { Get = function() return text end }
	end

	return S
end

-- pages that can be split into 2 columns: section 1 = left, section 2 = right
local SPLIT_PAGES = { Farm = true, Boss = true, ["Raid Gate"] = true }
local LAYOUT_FILE = "MarvenRiz_Layout.txt"
local splitPages, layoutMode = {}, "2 Columns"
pcall(function()
	if isfile(LAYOUT_FILE) and readfile(LAYOUT_FILE) == "1 Column" then layoutMode = "1 Column" end
end)

-- narrow columns need a smaller dropdown box, otherwise the title gets hidden
local function compact(frame, on)
	local holder, box
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("Frame") then
			if c:FindFirstChildOfClass("ImageLabel") then box = c else holder = c end
		end
	end
	if not (holder and box) then return end
	holder.Size = UDim2.new(1, on and -105 or -180, holder.Size.Y.Scale, holder.Size.Y.Offset)
	box.Size = UDim2.fromOffset(on and 85 or 150, 18)
end

local function splitPage(cont)
	local row, cols
	local function move(f)
		if not row or f == row or f.Parent ~= cont or not f:IsA("GuiObject") then return end
		if f.LayoutOrder >= 3000 then return end -- sections 3+ (Auto Farm Items) stay full width, below the columns
		compact(f, true)
		f.Parent = cols[f.LayoutOrder >= 2000 and 2 or 1]
	end
	local function apply()
		if layoutMode == "2 Columns" and not row then
			row = Instance.new("Frame")
			row.Name, row.BackgroundTransparency = "Columns", 1
			row.Size, row.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
			cols = {}
			for i = 1, 2 do
				local col = Instance.new("Frame")
				col.Name, col.BackgroundTransparency = "Column" .. i, 1
				col.Position = UDim2.new((i - 1) * 0.5, (i - 1) * 3, 0, 0)
				col.Size, col.AutomaticSize = UDim2.new(0.5, -3, 0, 0), Enum.AutomaticSize.Y
				local l = Instance.new("UIListLayout", col)
				l.Padding, l.SortOrder = UDim.new(0, 5), Enum.SortOrder.LayoutOrder
				col.Parent = row
				cols[i] = col
			end
			row.Parent = cont
			for _, f in ipairs(cont:GetChildren()) do move(f) end
		elseif layoutMode == "1 Column" and row then
			local old = row
			row = nil
			for _, col in ipairs(cols) do
				for _, f in ipairs(col:GetChildren()) do
					if f:IsA("GuiObject") then compact(f, false); f.Parent = cont end
				end
			end
			old:Destroy()
		end
	end
	cont.ChildAdded:Connect(function(f) task.defer(move, f) end) -- new / rebuilt elements
	splitPages[#splitPages + 1] = apply
	apply()
end

local function setLayout(mode)
	layoutMode = mode
	if writefile then pcall(writefile, LAYOUT_FILE, mode) end
	for _, apply in ipairs(splitPages) do apply() end
end

local function newPage(name)
	local gui0, before = findRedzGui(), {}
	if gui0 then for _, d in ipairs(gui0:GetDescendants()) do if d:IsA("TextLabel") then before[d] = true end end end
	local tab = Win.Redz:MakeTab({ T(name) })
	if gui0 then
		for _, d in ipairs(gui0:GetDescendants()) do
			if d:IsA("TextLabel") and not before[d] and d.Text == T(name) and d.Parent and d.Parent:IsA("GuiButton") then
				I18N.tabs[#I18N.tabs + 1] = { label = d, name = name }
				break
			end
		end
	end
	local layout = tab.Cont:FindFirstChildOfClass("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	local n = 0
	if SPLIT_PAGES[name] then splitPage(tab.Cont) end
	return {
		CreateSection = function(_, title)
			n = n + 1
			print("[LOAD] " .. os.clock() .. " section " .. tostring(title)); return newSection(tab, n, title)
		end,
	}
end

---------------------------------------------------------------- window
function Library:CreateWindow(o)
	o = o or {}

	print("[LOAD] " .. os.clock() .. " creating window"); local ACCENT = Color3.fromRGB(20, 85, 230) -- deep blue accent (change here if you like)
	local TOPH, MINIW = 38, 200 -- title bar height, width when minimized
	do
		local T = redz.Themes.Darker
		T["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(4, 4, 6)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(10, 13, 22)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 4, 6)),
		})
		T["Color Hub 2"] = Color3.fromRGB(9, 11, 17)
		T["Color Stroke"] = Color3.fromRGB(20, 34, 70)
		T["Color Theme"] = ACCENT
		T["Color Text"] = Color3.fromRGB(238, 242, 250)
		T["Color Dark Text"] = Color3.fromRGB(140, 155, 185)
	end
	redz:SetTheme("Darker")
	local window = redz:MakeWindow({
		Title = o.Title or "MarvenRiz Hub",
		SubTitle = (o.Subtitle and o.Subtitle ~= "") and o.Subtitle or "by MarvenRiz",
		SaveFolder = false,
	})

	local gui = findRedzGui()
	Win = { Redz = window, ConfigElements = {}, MainFrame = gui and gui:FindFirstChild("Hub") }
	Win.Accent = ACCENT

	-- title bar: round icon, status dot, play time + FPS
	local topBar = Win.MainFrame and Win.MainFrame:FindFirstChild("Top Bar", true)
	if topBar then
		local main = Win.MainFrame
		local RunService = game:GetService("RunService")

		local title
		for _, c in ipairs(topBar:GetChildren()) do
			if c:IsA("TextLabel") then title = c end
		end
		if title then
			title.Position = UDim2.new(0, 36, 0.5, 0)
			local sub = title:FindFirstChild("SubTitle")
			if sub then sub.Visible = false end -- hide the "by ..." line
		end

		-- round icon next to the left border
		local icon = Instance.new("ImageLabel")
		icon.Name, icon.BackgroundTransparency = "HubIcon", 1
		icon.Image = "rbxassetid://91752692737186"
		icon.AnchorPoint, icon.Position = Vector2.new(0, 0.5), UDim2.new(0, 5, 0.5, 0)
		icon.Size = UDim2.fromOffset(26, 26)
		Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)
		local iconStroke = Instance.new("UIStroke", icon)
		iconStroke.Color, iconStroke.Thickness = ACCENT, 1.5
		icon.Parent = topBar

		-- blue border around the menu
		local frameStroke = Instance.new("UIStroke", main)
		frameStroke.Color, frameStroke.Thickness, frameStroke.Transparency = ACCENT, 1.5, 0.3
		frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local sg = Instance.new("UIGradient", frameStroke)
		sg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ACCENT),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(8, 18, 45)),
			ColorSequenceKeypoint.new(1, ACCENT),
		})
		sg.Rotation = 45

		-- gradient line under the title bar
		local line = Instance.new("Frame")
		line.Name, line.BorderSizePixel = "AccentLine", 0
		line.AnchorPoint, line.Position = Vector2.new(0, 1), UDim2.new(0, 0, 1, 0)
		line.Size, line.BackgroundColor3 = UDim2.new(1, 0, 0, 1), Color3.new(1, 1, 1)
		local lg = Instance.new("UIGradient", line)
		lg.Color = ColorSequence.new(ACCENT)
		lg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1),
		})
		line.Parent = topBar

		-- play time + FPS, centered on the bar
		local info = Instance.new("Frame")
		info.Name, info.BackgroundTransparency = "Info", 1
		info.AnchorPoint, info.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0)
		info.AutomaticSize, info.Size = Enum.AutomaticSize.X, UDim2.fromOffset(0, 20)
		local il = Instance.new("UIListLayout", info)
		il.FillDirection, il.Padding = Enum.FillDirection.Horizontal, UDim.new(0, 6)
		il.VerticalAlignment, il.HorizontalAlignment = Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center
		il.SortOrder = Enum.SortOrder.LayoutOrder
		info.Parent = topBar

		-- status dot: green -> yellow -> red as play time grows
		local dot = Instance.new("Frame")
		dot.Name, dot.BorderSizePixel, dot.LayoutOrder = "StatusDot", 0, 1
		dot.Size = UDim2.fromOffset(10, 10)
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		dot.Parent = info
		local YELLOW_AT, RED_AT = 30 * 60, 60 * 60 -- seconds: yellow after 30 min, red after 60 min

		local clock = Instance.new("TextLabel")
		clock.Name, clock.BackgroundTransparency, clock.LayoutOrder = "Clock", 1, 2
		clock.AutomaticSize, clock.Size = Enum.AutomaticSize.X, UDim2.fromOffset(0, 16)
		clock.Font, clock.TextSize = Enum.Font.GothamMedium, 10
		clock.TextColor3 = Color3.fromRGB(190, 205, 235)
		clock.Text = "00:00:00 | 0 FPS"
		clock.Parent = info

		-- menu size (chosen from Setting > Menu)
		local SIZES = { Small = { 470, 300 }, Medium = { 510, 340 }, Large = { 550, 380 } }
		local SIZE_ORDER = { "Small", "Medium", "Large" }
		local SIZE_FILE = "MarvenRiz_MenuSize.txt"
		local sizeHandle = main:FindFirstChild("Control Hub Size")
		local curSize = "Large"
		local function applySize(name, save)
			local sz = SIZES[name]
			if not sz or not sizeHandle or main.Size.Y.Offset <= TOPH then return end -- ignored while minimized
			curSize = name
			sizeHandle.Position = UDim2.fromOffset(sz[1], sz[2])
			main.Size = UDim2.fromOffset(sz[1], sz[2])
			main.Position = UDim2.new(0.5, -sz[1] / 2, 0.5, -sz[2] / 2)
			if save and writefile then pcall(writefile, SIZE_FILE, name) end
		end
		Win.MenuSizes = SIZE_ORDER
		Win.SetMenuSize = function(name) applySize(name, true) end
		Win.GetMenuSize = function() return curSize end
		local startName = "Large"
		pcall(function()
			if isfile and isfile(SIZE_FILE) then
				local raw = readfile(SIZE_FILE)
				startName = SIZES[raw] and raw or SIZE_ORDER[tonumber(raw) or 3] or "Large"
			end
		end)
		applySize(startName, false)

		-- smooth open / hide: scale "pop" around the menu center
		local TweenService = game:GetService("TweenService")
		local uiScale = Instance.new("UIScale")
		uiScale.Scale = 1
		uiScale.Parent = main
		local MINI_SCALE = 0.85 -- minimized bar is drawn smaller
		local restScale, appliedX, appliedY = 1, 0, 0
		local hovering, pressing, dragging, miniPos = false, false, false, nil
		local animToken, animating, home = 0, false, nil
		local function animate(fromS, toS, dur, style, dir, done)
			animToken = animToken + 1
			local tok = animToken
			if not animating then
				home = UDim2.new(main.Position.X.Scale, main.Position.X.Offset - appliedX, main.Position.Y.Scale, main.Position.Y.Offset - appliedY)
				appliedX, appliedY = 0, 0
			end
			animating = true
			local w, h = main.Size.X.Offset, main.Size.Y.Offset
			local function apply(sc)
				local base = home
				uiScale.Scale = sc
				main.Position = UDim2.new(base.X.Scale, base.X.Offset + w * (1 - sc) / 2, base.Y.Scale, base.Y.Offset + h * (1 - sc) / 2)
			end
			local nv = Instance.new("NumberValue")
			nv.Value = fromS
			apply(fromS)
			nv:GetPropertyChangedSignal("Value"):Connect(function()
				if tok == animToken then apply(nv.Value) end
			end)
			local tw = TweenService:Create(nv, TweenInfo.new(dur, style, dir), { Value = toS })
			tw.Completed:Connect(function()
				nv:Destroy()
				if tok == animToken then
					animating = false
					local base = home
					uiScale.Scale = restScale
					appliedX, appliedY = w * (1 - restScale) / 2, h * (1 - restScale) / 2
					main.Position = UDim2.new(base.X.Scale, base.X.Offset + appliedX, base.Y.Scale, base.Y.Offset + appliedY)
					if done then done() end
				end
			end)
			tw:Play()
		end
		Win.ToggleMenu = function()
			if main.Visible then
				animate(restScale, restScale * 0.9, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function() main.Visible = false end)
			else
				main.Visible = true
				animate(restScale * 0.9, restScale, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			end
		end
		window.Minimize = function() Win.ToggleMenu() end -- the hotkey calls window:Minimize()

		-- minimized: hide the title; small pop when minimizing / restoring
		local lastMini = main.Size.Y.Offset <= TOPH
		main:GetPropertyChangedSignal("Size"):Connect(function()
			local mini = main.Size.Y.Offset <= TOPH
			if title then title.Visible = not mini end
			if mini ~= lastMini then
				lastMini = mini
				hovering, pressing, dragging = false, false, false
				restScale = mini and MINI_SCALE or 1
				task.defer(function()
					animating = false -- Position was just set by the library: re-capture it
					appliedX, appliedY = 0, 0
					if mini then
						if miniPos then main.Position = miniPos end
						animate(1, restScale, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					else
						animate(0.9, 1, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					end
				end)
			end
		end)

		-- minimized bar: grows a little on hover, squeezes on press; the + / x buttons react too
		local function settleMini()
			if main.Size.Y.Offset > TOPH then return end
			local target = (pressing and not dragging) and 0.8 or ((hovering or dragging) and 0.92 or MINI_SCALE)
			restScale = target
			animate(uiScale.Scale, target, pressing and 0.08 or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			tw(frameStroke, 0.16, { Transparency = (hovering or pressing) and 0 or 0.3, Thickness = hovering and 2.2 or 1.5 })
		end
		local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
		-- drag the minimized bar: follows the cursor 1:1 (no tween), clamped to the screen
		local UIS = game:GetService("UserInputService")
		local lastPos
		local function overButtons(pos)
			for _, bname in ipairs({ "Close", "Minimize" }) do
				local b = main:FindFirstChild(bname, true)
				if b then
					local ap, as = b.AbsolutePosition, b.AbsoluteSize
					if pos.X >= ap.X - 6 and pos.X <= ap.X + as.X + 6 and pos.Y >= ap.Y - 6 and pos.Y <= ap.Y + as.Y + 6 then return true end
				end
			end
			return false
		end
		local function endDrag()
			if dragging then
				local P = main.Position
				miniPos = animating and home or UDim2.new(P.X.Scale, P.X.Offset - appliedX, P.Y.Scale, P.Y.Offset - appliedY)
			end
			dragging, pressing, lastPos = false, false, nil
			settleMini()
		end
		UIS.InputChanged:Connect(function(i)
			if not lastPos or main.Size.Y.Offset > TOPH then return end
			if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
			local cur = Vector2.new(i.Position.X, i.Position.Y)
			local dx, dy = cur.X - lastPos.X, cur.Y - lastPos.Y
			if not dragging then
				if math.abs(dx) + math.abs(dy) < 2 then return end
				dragging = true
				settleMini()
			end
			local cam = workspace.CurrentCamera
			if cam then
				local vp, ap, as = cam.ViewportSize, main.AbsolutePosition, main.AbsoluteSize
				dx = math.clamp(ap.X + dx, 4, math.max(4, vp.X - as.X - 4)) - ap.X
				dy = math.clamp(ap.Y + dy, 0, math.max(0, vp.Y - as.Y - 4)) - ap.Y
			end
			lastPos = cur
			local P = main.Position
			main.Position = UDim2.new(P.X.Scale, P.X.Offset + dx, P.Y.Scale, P.Y.Offset + dy)
			if animating and home then home = UDim2.new(home.X.Scale, home.X.Offset + dx, home.Y.Scale, home.Y.Offset + dy) end
		end)
		UIS.InputEnded:Connect(function(i)
			if lastPos and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then endDrag() end
		end)
		main.MouseEnter:Connect(function() hovering = true; settleMini() end)
		main.MouseLeave:Connect(function() hovering = false; if not pressing then settleMini() end end)
		topBar.InputBegan:Connect(function(i)
			if isPress(i) and main.Size.Y.Offset <= TOPH and not overButtons(Vector2.new(i.Position.X, i.Position.Y)) then
				pressing, lastPos = true, Vector2.new(i.Position.X, i.Position.Y)
				settleMini()
			end
		end)
		-- release is handled globally above (the cursor may leave the bar while dragging)
		for _, bname in ipairs({ "Close", "Minimize" }) do
			local b = main:FindFirstChild(bname, true)
			if b and b:IsA("ImageButton") then
				local sc = Instance.new("UIScale", b)
				local over = false
				b.MouseEnter:Connect(function() over = true; tw(sc, 0.14, { Scale = 1.2 }); tw(b, 0.14, { ImageColor3 = STYLE.accent2 }) end)
				b.MouseLeave:Connect(function() over = false; tw(sc, 0.18, { Scale = 1 }); tw(b, 0.18, { ImageColor3 = Color3.new(1, 1, 1) }) end)
				b.MouseButton1Down:Connect(function() tw(sc, 0.08, { Scale = 0.82 }) end)
				b.MouseButton1Up:Connect(function() tw(sc, 0.12, { Scale = over and 1.2 or 1 }) end)
			end
		end

		-- FPS + play time
		local frames = 0
		local fpsConn = RunService.Heartbeat:Connect(function() frames = frames + 1 end)
		local start = os.clock()
		task.spawn(function()
			while clock.Parent and gui.Parent do
				local t = math.floor(os.clock() - start)
				if main.Size.Y.Offset <= TOPH then
					clock.Text = string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
				else
					clock.Text = string.format("%02d:%02d:%02d | %d FPS", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60, frames)
				end
				frames = 0
				dot.BackgroundColor3 = (t >= RED_AT and Color3.fromRGB(235, 60, 60))
					or (t >= YELLOW_AT and Color3.fromRGB(245, 200, 40))
					or Color3.fromRGB(60, 220, 110)
				task.wait(1)
			end
			fpsConn:Disconnect()
		end)
	end

	---------------------------------------------------------------- search
	local function searchBox(parent, hint)
		local b = Instance.new("TextBox")
		b.Name, b.PlaceholderText, b.Text, b.ClearTextOnFocus = "SearchBox", hint, "", false
		b.Font, b.TextSize = Enum.Font.GothamMedium, 10
		b.TextColor3, b.PlaceholderColor3 = Color3.fromRGB(238, 242, 250), Color3.fromRGB(140, 155, 185)
		b.BackgroundColor3, b.BorderSizePixel = Color3.fromRGB(16, 22, 38), 0
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
		b.Parent = parent
		return b
	end
	local function matches(text, q) return text:lower():find(q:lower(), 1, true) ~= nil end
	local function firstText(o)
		local l = o:FindFirstChildWhichIsA("TextLabel", true)
		return l and l.Text or ""
	end

	local comps = Win.MainFrame and Win.MainFrame:FindFirstChild("Components")
	local tabScroll = comps and comps:FindFirstChild("Tab Scroll")
	local containers = comps and comps:FindFirstChild("Containers")
	if tabScroll and containers then
		local box = searchBox(comps, "🔍 Search...")
		box.Position = UDim2.fromOffset(10, TOPH + 6)

		local results = Instance.new("ScrollingFrame")
		results.Name, results.BackgroundTransparency, results.BorderSizePixel = "SearchResults", 1, 0
		results.AnchorPoint, results.Position = containers.AnchorPoint, containers.Position
		results.AutomaticCanvasSize, results.CanvasSize = Enum.AutomaticSize.Y, UDim2.new()
		results.ScrollBarThickness, results.Visible = 2, false
		local layout = Instance.new("UIListLayout", results)
		layout.Padding, layout.SortOrder = UDim.new(0, 4), Enum.SortOrder.LayoutOrder
		local pad = Instance.new("UIPadding", results)
		pad.PaddingTop, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 10), UDim.new(0, 10)
		results.Parent = comps

		local function fit()
			local want = UDim2.new(0, tabScroll.Size.X.Offset, 1, -(TOPH + 30))
			if tabScroll.Size ~= want then tabScroll.Size = want end
			box.Size = UDim2.fromOffset(tabScroll.Size.X.Offset - 20, 24)
			results.Size = containers.Size
			local mini = Win.MainFrame.Size.Y.Offset <= TOPH
			tabScroll.Visible = not mini -- hide the tab list while minimized
			box.Visible = not mini
			results.Visible = not mini and box.Text ~= ""
			containers.Visible = not results.Visible
		end

		local function open(tab, frame)
			box.Text = ""
			tab.func:Enable()
			if not frame then return end
			task.delay(0.35, function()
				local c = tab.Cont
				if frame.Parent then
					c.CanvasPosition = Vector2.new(0, math.max(0, c.CanvasPosition.Y + frame.AbsolutePosition.Y - c.AbsolutePosition.Y - 10))
				end
			end)
		end

		local count = 0
		local function addResult(text, tab, frame)
			count = count + 1
			local r = Instance.new("TextButton")
			r.Size, r.LayoutOrder = UDim2.new(1, 0, 0, 26), count
			r.BackgroundColor3, r.BorderSizePixel = Color3.fromRGB(16, 22, 38), 0
			r.Font, r.TextSize = Enum.Font.GothamMedium, 10
			r.TextColor3, r.TextXAlignment = Color3.fromRGB(238, 242, 250), Enum.TextXAlignment.Left
			r.TextTruncate, r.Text = Enum.TextTruncate.AtEnd, "  " .. text
			Instance.new("UICorner", r).CornerRadius = UDim.new(0, 5)
			r.Activated:Connect(function() open(tab, frame) end)
			r.Parent = results
		end

		box:GetPropertyChangedSignal("Text"):Connect(function()
			for _, c in ipairs(results:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			count = 0
			results.CanvasPosition = Vector2.new()
			local q = box.Text
			if q ~= "" then
				for _, tab in ipairs(redz.Tabs) do
					local tabName = tab.TabInfo.Name
					if matches(tabName, q) then addResult(tabName, tab) end
					local kids = {}
					for _, f in ipairs(tab.Cont:GetDescendants()) do
						if f.Name == "Option" and f:IsA("GuiObject") and f.Visible then kids[#kids + 1] = f end
					end
					table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
					for _, f in ipairs(kids) do
						local text = firstText(f)
						if matches(text, q) then addResult(text .. "  •  " .. tabName, tab, f) end
					end
				end
			end
			fit()
		end)
		tabScroll:GetPropertyChangedSignal("Size"):Connect(fit)
		containers:GetPropertyChangedSignal("Size"):Connect(fit)
		Win.MainFrame:GetPropertyChangedSignal("Size"):Connect(fit)
		fit()
	end

	-- search box inside every dropdown list
	local holder = gui and gui:FindFirstChild("Dropdown")
	if holder then
		local function attach(drop)
			if drop.Name ~= "DropdownFrame" then return end
			task.defer(function()
				local list = drop:FindFirstChildOfClass("ScrollingFrame")
				if not list then return end
				local box = searchBox(drop, "🔍 Search...")
				box.Position, box.Size = UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 22)
				list.Position, list.Size = UDim2.fromOffset(0, 28), UDim2.new(1, 0, 1, -28)
				local function filter()
					list.CanvasPosition = Vector2.new()
					for _, o in ipairs(list:GetChildren()) do
						if o:IsA("GuiObject") then o.Visible = matches(firstText(o), box.Text) end
					end
				end
				box:GetPropertyChangedSignal("Text"):Connect(filter)
				list.ChildAdded:Connect(function() task.defer(filter) end)
				drop.Parent:GetPropertyChangedSignal("Visible"):Connect(function()
					if not drop.Parent.Visible then box.Text = "" end
				end)
			end)
		end
		holder.DescendantAdded:Connect(attach)
		for _, d in ipairs(holder:GetDescendants()) do attach(d) end
	end

	local key = o.Key or Enum.KeyCode.RightControl
	local conn = game:GetService("UserInputService").InputBegan:Connect(function(i, processed)
		if not processed and i.KeyCode == key then window:Minimize() end
	end)
	if gui then
		gui.Destroying:Connect(function()
			conn:Disconnect()
			if noteGui then noteGui:Destroy() end
		end)
	end

	function Win:CreateTab(tabName)
		return {
			Name = tabName,
			CreatePage = function(_, pageName) return newPage(pageName) end,
		}
	end

	Win.Layouts = { "2 Columns", "1 Column" }
	Win.SetLayout = setLayout
	Win.GetLayout = function() return layoutMode end
	-- sidebar: ordered groups with small headers. groups = { {"Title", {"Page", ...}}, ... }
	function Win.ApplyTabLayout(groups)
		local comps = Win.MainFrame and Win.MainFrame:FindFirstChild("Components")
		local scroll = comps and comps:FindFirstChild("Tab Scroll")
		if not scroll then return end
		local layout = scroll:FindFirstChildOfClass("UIListLayout")
		if layout then layout.SortOrder, layout.Padding = Enum.SortOrder.LayoutOrder, UDim.new(0, 4) end
		local byName = {}
		for _, t in ipairs(I18N.tabs) do
			if t.label and t.label.Parent then byName[t.name] = t.label.Parent; t.label.Parent.LayoutOrder = 9999 end
		end
		for gi, g in ipairs(groups) do
			local any = false
			for pi, name in ipairs(g[2]) do
				local b = byName[name]
				if b then b.LayoutOrder = gi * 100 + pi; any = true end
			end
			if any then
				local h = Instance.new("TextLabel")
				h.Name, h.BackgroundTransparency, h.LayoutOrder = "GroupHeader", 1, gi * 100
				h.Size = UDim2.new(1, 0, 0, 20)
				h.Font, h.TextSize, h.TextXAlignment = Enum.Font.GothamBold, 9, Enum.TextXAlignment.Left
				h.TextColor3, h.TextTransparency = STYLE.accent2, 0.2
				h.Text = "  " .. T(g[1])
				h.Parent = scroll
				I18N.listeners[#I18N.listeners + 1] = function() h.Text = "  " .. T(g[1]) end
			end
		end
	end
	SaveManager.Window = Win
	return Win
end

---------------------------------------------------------------- config
local canFile = writefile and readfile and isfile and makefolder and isfolder

function SaveManager:SetFolder(folder)
	if folder and folder ~= "" then self.Folder = folder end
end

local function ensureFolder()
	if not isfolder(SaveManager.Folder) then makefolder(SaveManager.Folder) end
end

local function path(name)
	return SaveManager.Folder .. "/" .. name .. ".json"
end

function SaveManager:Save(name)
	if not canFile then return false end
	local data = {}
	for k, el in pairs(Win.ConfigElements) do data[k] = el.Get() end
	return (pcall(function()
		ensureFolder()
		writefile(path(name), HttpService:JSONEncode(data))
	end))
end

function SaveManager:Load(name)
	if not canFile then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path(name))) end)
	if not ok or type(data) ~= "table" then return false end
	for k, v in pairs(data) do
		local el = Win.ConfigElements[k]
		if el then
			self.Loading = true
			pcall(el.Set, v)
			self.Loading = false
		end
	end
	return true
end

function SaveManager:LoadAutoloadConfig()
	if not canFile then return false end
	local function current()
		local ok, n = pcall(readfile, self.Folder .. "/autoload.txt")
		return ok and n ~= "" and n or nil
	end
	local n = current()
	if n then self:Load(n) end
	-- auto-save the auto-load profile
	task.spawn(function()
		while Win.MainFrame and Win.MainFrame.Parent do
			task.wait(3)
			local p = current()
			if p then self:Save(p) end
		end
	end)
end

function SaveManager:BuildConfigTab()
	local s = newPage("Config"):CreateSection("Profiles")
	local name = "default"
	if canFile then
		local ok, n = pcall(readfile, self.Folder .. "/autoload.txt")
		if ok and n ~= "" then name = n end
	end
	local function notify(ok, text)
		Library:Notify({ Title = "Config", Description = ok and text or "Failed (your executor may not support file saving)" })
	end
	local function profiles()
		local out = { "default" }
		if canFile and listfiles then
			pcall(function()
				for _, f in ipairs(listfiles(self.Folder)) do
					local n = f:match("([^/\\]+)%.json$")
					if n and not table.find(out, n) then out[#out + 1] = n end
				end
			end)
		end
		if not table.find(out, name) then out[#out + 1] = name end
		return out
	end
	local function isAutoload(n)
		local ok, cur = pcall(function() return readfile(self.Folder .. "/autoload.txt") end)
		return ok and cur == n
	end

	s:Paragraph({ Title = "How to use", Content = "Pick a profile, press Save to store all your current settings, and Load to restore them later. Turn on Auto-load to restore it every time the script starts." })

	local autoTog
	local dd = s:Dropdown({ Title = "Profile", Desc = "Which saved setup to use", NoConfig = true, Options = profiles(), Value = name, Callback = function(v)
		name = v
		if autoTog then autoTog.Set(isAutoload(v) and true or false) end
	end })

	s:Button({ Title = "Save", Desc = "Save current settings into the selected profile", Callback = function()
		notify(self:Save(name), "Saved profile: " .. name)
	end })
	s:Button({ Title = "Load", Desc = "Apply the selected profile", Callback = function()
		notify(self:Load(name), "Loaded profile: " .. name)
	end })
	autoTog = s:Toggle({ Title = "Auto-load on start", Desc = "Load the selected profile automatically next time", NoConfig = true, Value = isAutoload(name) and true or false, Callback = function(v)
		local ok = canFile and pcall(function()
			ensureFolder()
			writefile(self.Folder .. "/autoload.txt", v and name or "")
		end)
		notify(ok, v and ("Auto-load: " .. name) or "Auto-load turned off")
	end })
	s:Textbox({ Title = "New profile", Placeholder = "Type a name, press Enter", Callback = function(v)
		local clean = v:gsub("[^%w_%-]", "")
		if clean == "" then return end
		name = clean
		dd:Refresh(profiles())
		dd.Set(name)
		notify(true, "Profile \"" .. name .. "\" selected - press Save to create it")
	end })
end

return Library
end
okLib, Library = pcall(fetchLib)
if not okLib then
    warn("[MarvenRiz] UI lib failed: " .. tostring(Library))
    return
end

end
do
-- ================= CONFIG =================
CONFIG = {
    Enabled        = true,
    MaxDistance    = 2000,
    ShowHighlight  = true,
    ShowBillboard  = true,
    HighlightColor = Color3.fromRGB(255, 80, 110),

    AutoFarm       = false,
    AutoBoss       = false,
    BossNames      = {}, -- selected boss order
    TargetMobName  = nil,
    FarmPosition   = "Above", -- Above | Below | Behind | Front
    FarmDistance   = 6,       -- studs from the mob
    WeaponNames    = {},      -- selected weapons (Tool names); empty = default behavior

    IslandESP      = false,
    IslandColor    = Color3.fromRGB(80, 200, 255),

    DisableVFX     = false,
    UltraVFX       = false, -- strongest cleanup for weak devices

    Skills = {
        Z = { enabled = false, keyCode = Enum.KeyCode.Z },
        X = { enabled = false, keyCode = Enum.KeyCode.X },
        C = { enabled = false, keyCode = Enum.KeyCode.C },
        V = { enabled = false, keyCode = Enum.KeyCode.V },
    },

    AutoTransform = false, -- cast a weapon's transform skill once when it is not transformed

    -- Auto Roll (Random Chance)
    AutoRoll   = false,
    RollAmount = 5,   -- 1 or 5 (only 5 was confirmed from the scan log)
	    -- Auto Random Stats
    AutoStats          = false,
    StatsTargets       = {"Luck"}, -- multiple allowed: Melee | Health | Weapon | Special | Luck
    StatsGoalRank      = "SSS",
	StatsUseGems       = false,    -- true = use Gems to keep rolling when out of Stats Keys
}
MAX_WEAPONS     = 2    -- weapon lock: at most this many weapons can be used
ATTACK_INTERVAL = 0.05 -- fixed attack speed (seconds)
ROLL_INTERVAL   = 1.0  -- fixed delay between rolls (seconds)

end
do
-- ================= HELPERS =================
function getMobsRoot() return Workspace:FindFirstChild("Mobs") end

function isMobModel(inst)
    if not inst or not inst:IsA("Model") then return false end
    if not inst:FindFirstChildOfClass("Humanoid") then return false end
    if Players:GetPlayerFromCharacter(inst) then return false end
    return true
end

function getHP(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return 0, 0 end
    return hum.Health, hum.MaxHealth
end

function getMobPart(model)
    return model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Head")
        or model:FindFirstChildWhichIsA("BasePart")
end

function getMyRoot()
    if LP.Character then
        return LP.Character:FindFirstChild("HumanoidRootPart")
    end
    return nil
end

end
do
-- ================= ESP =================
local activeESP = {}

local function clearESP(model)
    local data = activeESP[model]
    if not data then return end
    if data.highlight then data.highlight:Destroy() end
    if data.billboard then data.billboard:Destroy() end
    activeESP[model] = nil
end

function clearAllESP()
    for model in pairs(activeESP) do clearESP(model) end
    activeESP = {}
end

local function createESP(model)
    if CONFIG.ShowHighlight then
        local hl = Instance.new("Highlight")
        hl.FillColor = CONFIG.HighlightColor
        hl.OutlineColor = CONFIG.HighlightColor
        hl.FillTransparency = 0.75
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = model
        activeESP[model] = activeESP[model] or {}
        activeESP[model].highlight = hl
    end
    if CONFIG.ShowBillboard then
        local adornee = getMobPart(model)
        if adornee then
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.new(0, 200, 0, 60)
            bb.StudsOffset = Vector3.new(0, 3, 0)
            bb.AlwaysOnTop = true
            bb.MaxDistance = CONFIG.MaxDistance
            bb.Adornee = adornee
            bb.Parent = adornee

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Name = "NameLbl"
            nameLbl.Size = UDim2.new(1, 0, 0.5, 0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.TextColor3 = Color3.new(1,1,1)
            nameLbl.TextStrokeTransparency = 0.2
            nameLbl.Font = Enum.Font.GothamBold
            nameLbl.TextScaled = true
            nameLbl.Text = model.Name
            nameLbl.Parent = bb

            local infoLbl = Instance.new("TextLabel")
            infoLbl.Name = "InfoLbl"
            infoLbl.Size = UDim2.new(1, 0, 0.5, 0)
            infoLbl.Position = UDim2.new(0, 0, 0.5, 0)
            infoLbl.BackgroundTransparency = 1
            infoLbl.TextColor3 = Color3.fromRGB(255, 230, 120)
            infoLbl.TextStrokeTransparency = 0.2
            infoLbl.Font = Enum.Font.Gotham
            infoLbl.TextScaled = true
            infoLbl.Parent = bb

            activeESP[model] = activeESP[model] or {}
            activeESP[model].billboard = bb
        end
    end
end

function updateBillboards()
    for model, data in pairs(activeESP) do
        if not model.Parent then clearESP(model); continue end
        local bb = data.billboard
        if not bb or not bb.Parent then continue end
        local info = bb:FindFirstChild("InfoLbl")
        if not info then continue end
        local hp, maxhp = getHP(model)
        local root = getMyRoot()
        local mp = getMobPart(model)
        local distStr = ""
        if root and mp then
            distStr = string.format(" | %.0fm", (root.Position - mp.Position).Magnitude)
        end
        info.Text = string.format("HP: %d/%d%s", math.floor(hp), math.floor(maxhp), distStr)
    end
end

function scanAndApply()
    if not CONFIG.Enabled then clearAllESP(); return end
    local root = getMobsRoot()
    if not root then return end
    local seen = {}
    local myRoot = getMyRoot()
    local myPos = myRoot and myRoot.Position or Vector3.zero
    for _, island in ipairs(root:GetChildren()) do
        if island:IsA("Folder") then
            for _, mob in ipairs(island:GetChildren()) do
                if isMobModel(mob) then
                    local mp = getMobPart(mob)
                    if mp and (mp.Position - myPos).Magnitude <= CONFIG.MaxDistance then
                        seen[mob] = true
                        if not activeESP[mob] then createESP(mob) end
                    end
                end
            end
        end
    end
    for model in pairs(activeESP) do
        if not seen[model] then clearESP(model) end
    end
end

end
do
-- ================= DISABLE VFX + CAMERA SHAKE =================
local VFX_CLASSES = {
    ParticleEmitter = true, Beam = true, Trail = true, Fire = true,
    Smoke = true, Sparkles = true, Explosion = true,
    PointLight = true, SpotLight = true, SurfaceLight = true,
}

local function stripVFX(inst)
    if VFX_CLASSES[inst.ClassName] then pcall(function() inst:Destroy() end) end
end

-- Camera shake cancel: capture CFrame right after the Camera module (priority 200), restore at 250.
-- The game's standard CameraShaker binds at priority 201 -> gets nullified. Player-driven camera
-- rotation still works (it happens at priority 200, before we capture).
local camCapture, camBound = nil, false
local function camCaptureFn()
    camCapture = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame or nil
end
local function camRestoreFn()
    if not (CONFIG.DisableVFX or CONFIG.UltraVFX) then return end
    local cam = Workspace.CurrentCamera
    if cam and camCapture then cam.CFrame = camCapture end
end
function bindCamShake(on)
    if on == camBound then return end
    camBound = on
    if on then
        RunService:BindToRenderStep("SakuraCamCap", Enum.RenderPriority.Camera.Value, camCaptureFn)
        RunService:BindToRenderStep("SakuraCamFix", Enum.RenderPriority.Camera.Value + 50, camRestoreFn)
    else
        pcall(function() RunService:UnbindFromRenderStep("SakuraCamCap") end)
        pcall(function() RunService:UnbindFromRenderStep("SakuraCamFix") end)
        camCapture = nil
    end
end

local Lighting = game:GetService("Lighting")
local postOrig = setmetatable({}, { __mode = "k" })
local lightOrig, vfxGen = nil, 0

local function ultraStrip(d)
    pcall(function()
        if d:IsA("PostEffect") then
            if postOrig[d] == nil then postOrig[d] = d.Enabled end
            d.Enabled = false
        elseif d:IsA("Atmosphere") then
            if postOrig[d] == nil then postOrig[d] = { d.Density, d.Haze, d.Glare } end
            d.Density, d.Haze, d.Glare = 0, 0, 0
        elseif d:IsA("Clouds") then
            if postOrig[d] == nil then postOrig[d] = d.Enabled end
            d.Enabled = false
        elseif d:IsA("Sky") then
            if postOrig[d] == nil then postOrig[d] = d.Parent end
            d.Parent = nil
        elseif d:IsA("BasePart") then
            if d:IsA("Terrain") then return end
            d.CastShadow = false
            d.Reflectance = 0
            d.Material = Enum.Material.SmoothPlastic
            if d:IsA("MeshPart") then
                d.RenderFidelity = Enum.RenderFidelity.Performance
                d.TextureID = ""
            end
        elseif d:IsA("SpecialMesh") then
            d.TextureId = ""
        elseif d:IsA("SurfaceAppearance") or d:IsA("ForceField") then
            d:Destroy()
        elseif d:IsA("Accessory") or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("CharacterMesh") then
            -- other players: strip clothes / hats (own character is left alone)
            local ch = d:FindFirstAncestorOfClass("Model")
            while ch and ch.Parent and not ch:FindFirstChildOfClass("Humanoid") do ch = ch:FindFirstAncestorOfClass("Model") end
            if ch and ch ~= LP.Character and Players:GetPlayerFromCharacter(ch) then d:Destroy() end
        elseif d:IsA("Humanoid") then
            d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        elseif (d:IsA("Decal") or d:IsA("Texture")) and d.Name ~= "face" then
            d:Destroy()
        end
    end)
end

local function ultraLightingOn()
    if not lightOrig then
        lightOrig = { GlobalShadows = Lighting.GlobalShadows }
        pcall(function() lightOrig.Diffuse, lightOrig.Specular = Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale end)
        pcall(function() lightOrig.Soft = Lighting.ShadowSoftness end)
        pcall(function() lightOrig.Quality = settings().Rendering.QualityLevel end)
    end
    pcall(function()
        lightOrig.Bright, lightOrig.Ambient, lightOrig.Outdoor = Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient
        lightOrig.FogEnd, lightOrig.FogStart, lightOrig.Clock = Lighting.FogEnd, Lighting.FogStart, Lighting.ClockTime
    end)
    pcall(function() lightOrig.Tech = Lighting.Technology end)
    Lighting.GlobalShadows = false
    pcall(function()
        Lighting.Brightness = 2
        Lighting.Ambient = Color3.fromRGB(150, 150, 150)
        Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
        Lighting.FogStart, Lighting.FogEnd = 1e6, 1e6
    end)
    pcall(function()
        if sethiddenproperty then sethiddenproperty(Lighting, "Technology", Enum.Technology.Compatibility) end
    end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04 end)
    pcall(function() Workspace.Terrain.WaterTransparency = 1 end)
    pcall(function() Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0, 0 end)
    pcall(function() Lighting.ShadowSoftness = 0 end)
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function()
        local t = Workspace.Terrain
        t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance = 0, 0, 0
        t.Decoration = false
    end)
end

local function ultraLightingOff()
    if not lightOrig then return end
    local o = lightOrig
    lightOrig = nil
    pcall(function() Lighting.GlobalShadows = o.GlobalShadows end)
    pcall(function() if o.Diffuse then Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = o.Diffuse, o.Specular end end)
    pcall(function() if o.Soft then Lighting.ShadowSoftness = o.Soft end end)
    pcall(function() if o.Quality then settings().Rendering.QualityLevel = o.Quality end end)
    pcall(function() Workspace.Terrain.Decoration = true end)
    pcall(function()
        Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = o.Bright, o.Ambient, o.Outdoor
        Lighting.FogEnd, Lighting.FogStart = o.FogEnd, o.FogStart
    end)
    pcall(function() if o.Tech and sethiddenproperty then sethiddenproperty(Lighting, "Technology", o.Tech) end end)
    pcall(function() Workspace.Terrain.WaterTransparency = 0.3 end)
    for inst, v in pairs(postOrig) do
        pcall(function()
            if typeof(v) == "Instance" then inst.Parent = v
            elseif typeof(v) == "table" then inst.Density, inst.Haze, inst.Glare = v[1], v[2], v[3]
            else inst.Enabled = v end
        end)
    end
    table.clear(postOrig)
end

-- Reads CONFIG.DisableVFX / CONFIG.UltraVFX (no argument needed)
function applyVFXFilter()
    if vfxConn then pcall(function() vfxConn:Disconnect() end); vfxConn = nil end
    vfxGen += 1
    local gen = vfxGen
    local basic, ultra = CONFIG.DisableVFX, CONFIG.UltraVFX
    bindCamShake(basic or ultra)
    if ultra then ultraLightingOn() else ultraLightingOff() end
    if not (basic or ultra) then return end

    local c1 = Workspace.DescendantAdded:Connect(function(d)
        stripVFX(d)
        if CONFIG.UltraVFX then ultraStrip(d) end
    end)
    local c2
    if ultra then c2 = Lighting.DescendantAdded:Connect(ultraStrip) end
    vfxConn = { Disconnect = function() c1:Disconnect(); if c2 then c2:Disconnect() end end }

    task.spawn(function()
        if ultra then for _, d in ipairs(Lighting:GetDescendants()) do ultraStrip(d) end end
        for i, d in ipairs(Workspace:GetDescendants()) do
            if gen ~= vfxGen then return end
            stripVFX(d)
            if ultra then ultraStrip(d) end
            if i % 400 == 0 then task.wait() end
        end
    end)
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if hum then hum.CameraOffset = Vector3.zero end
end

-- Humanoid.CameraOffset is often used for light shake (footsteps, hits) -> force to 0 when enabled
task.spawn(function()
    while alive and task.wait(0.1) do
        if not (CONFIG.DisableVFX or CONFIG.UltraVFX) then continue end
        local ch = LP.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if hum and hum.CameraOffset ~= Vector3.zero then
            pcall(function() hum.CameraOffset = Vector3.zero end)
        end
    end
end)

end
do
-- ================= AUTO FARM =================
currentTarget = nil
lastAttack = 0
local lastTargetName = nil
raidFarmActive = false   -- Auto Castle Raid: farm every mob in the raid map (independent of Auto Farm)
lastWildFind = 0
VON = { enabled = false, busy = false, status = "OFF", farmJester = false, lastIslandTp = 0, spawnSeq = 0, deathSeq = 0, spawnAtClick = 0, watched = setmetatable({}, { __mode = "k" }), gen = 0, runGen = 0, state = "idle", tries = 0, beat = 0 } -- Auto VON JOESTAR (own loop, see bottom)
SB = { enabled = false, busy = false, selected = "Jotaro", state = "idle", tries = 0, beat = 0, gen = 0, runGen = 0,
    spawnSeq = 0, spawnAtFire = 0, cooldownUntil = 0, pendingAt = 0, farmMob = nil, lastIslandTp = 0 } -- Auto Boss Summon (NPC "SummonBoss")
GI = { enabled = false, busy = false, selected = "Giorno", state = "idle", tries = 0, beat = 0, gen = 0, runGen = 0,
    spawnSeq = 0, spawnAtFire = 0, cooldownUntil = 0, pendingAt = 0, farmMob = nil, lastIslandTp = 0 } -- Auto Boss Summon (NPC GERSummon)
WOU = { enabled = false, busy = false, selected = "WoU", state = "idle", tries = 0, beat = 0, gen = 0, runGen = 0,
    spawnSeq = 0, spawnAtFire = 0, cooldownUntil = 0, pendingAt = 0, farmMob = nil, lastIslandTp = 0 } -- Auto Boss WoU (50 Stand Arrow)
HL = { enabled = false, busy = false, selected = "Homelander", state = "idle", tries = 0, beat = 0, gen = 0, runGen = 0,
    spawnSeq = 0, spawnAtFire = 0, cooldownUntil = 0, pendingAt = 0, farmMob = nil, lastIslandTp = 0 } -- Auto Boss Homelander
GYU = { enabled = false, busy = false, selected = "Gyutaro", state = "idle", tries = 0, beat = 0, gen = 0, runGen = 0,
    spawnSeq = 0, spawnAtFire = 0, cooldownUntil = 0, pendingAt = 0, farmMob = nil, lastIslandTp = 0 } -- Auto Boss Gyutaro
GZ = { enabled = false, fight = nil, locked = false } -- Auto Godzilla + Kaiju Hatchling
LU = { enabled = false, busy = false, selected = "Luffy", state = "idle", tries = 0, beat = 0, gen = 0, runGen = 0,
    spawnSeq = 0, spawnAtFire = 0, cooldownUntil = 0, pendingAt = 0, cp = false } -- Auto Boss Luffy (Gear5) (global on purpose: local limit)
DUO = { enabled = false, farmMob = nil, fight = nil, locked = false, lastIslandTp = 0 } -- Auto Crimson + Ragna
GR = { enabled = false, selected = "Wind Grimoire", farmMob = nil, lastIslandTp = 0, status = "OFF" } -- Auto Grimoires
ITEM = { enabled = false, selected = {}, target = nil, lastIslandTp = 0 } -- Auto Farm Items
farmEngaged = false      -- true only while a live target mob exists and we are on it
--  set by the UI (updates the Target paragraph)
local lastFarmMsg
function farmStatus(msg)
    if msg == lastFarmMsg then return end
    lastFarmMsg = msg
    if farmStatusCallback then pcall(farmStatusCallback, msg) end
end

function setTargetMobName(name)
    CONFIG.TargetMobName = name
    if name ~= lastTargetName then
        currentTarget = nil
        lastTargetName = name
    end
end

end
do
-- ================= WEAPONS (multi-equip) =================
-- Verified by scan: several Tools can stay in the Character at the same time
-- (EquipTool on the first one, then Tool.Parent = Character for the rest).
function getBackpack()
    return LP:FindFirstChildOfClass("Backpack") or LP:FindFirstChild("Backpack")
end

local knownWeapons = {}          -- weapon name -> last time it was seen in Character/Backpack
refreshingWeapons = false  -- true while the dropdown list is being refreshed
local WEAPON_FORGET_AFTER = 20   -- seconds a weapon must be missing (while alive) to be dropped

-- ===== Weapon type resolver + scan tool (CONFIG.WT) =====
-- Type sources, in order: seller NPC label (what the game shows) -> Tool attributes/ToolTip ->
-- ReplicatedStorage.Skill / Items entry (attributes, Value children, parent folder names).
-- Unknown stays "?" and is retried on the next refresh (never cached).
CONFIG.WT = { cache = {}, src = {}, report = "" }
do
    local WT = CONFIG.WT
    local CANON = { melee = "Melee", sword = "Sword", special = "Special", accessory = "Accessory",
        ["devil fruit"] = "Fruit", fruit = "Fruit", gun = "Gun", weapon = "Sword" }
    local KEYS = { "Type", "WeaponType", "Category", "Class", "ItemType", "Kind", "Slot" }

    function WT.norm(v)
        if type(v) ~= "string" then return nil end
        return CANON[(v:lower():gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))]
    end

    -- looks at one instance: attributes, ValueBase children, ToolTip, then ancestor folder names
    function WT.fromInstance(inst, rootStop)
        if not inst then return nil end
        for _, k in ipairs(KEYS) do
            local t = WT.norm(inst:GetAttribute(k))
            if t then return t, "attr " .. k end
            local c = inst:FindFirstChild(k)
            if c and c:IsA("ValueBase") then
                t = WT.norm(tostring(c.Value))
                if t then return t, "value " .. k end
            end
        end
        if inst:IsA("Tool") then
            local t = WT.norm(inst.ToolTip)
            if t then return t, "ToolTip" end
        end
        local a = inst.Parent
        while a and a ~= rootStop and a ~= game do
            local t = WT.norm(a.Name)
            if t then return t, "folder " .. a.Name end
            a = a.Parent
        end
        return nil
    end

    local function findTool(name)
        for _, c in ipairs({ LP.Character, getBackpack() }) do
            local t = c and c:FindFirstChild(name)
            if t and t:IsA("Tool") then return t end
        end
    end

    function WT.resolve(name)
        local c = WT.cache[name]
        if c then return c, WT.src[name] end
        local function done(t, src)
            if t then WT.cache[name] = t; WT.src[name] = src end
            return t, src
        end
        -- 1) seller NPC label (filled by the craft scan)
        if CRAFT and CRAFT.list then
            for _, w in ipairs(CRAFT.list) do
                local t = w.name == name and WT.norm(w.type)
                if t then return done(t, "seller NPC") end
            end
        end
        -- 2) the Tool itself
        local t, src = WT.fromInstance(findTool(name))
        if t then return done(t, "Tool " .. src) end
        -- 3) game data folders
        for _, fname in ipairs({ "Skill", "Items" }) do
            local root = ReplicatedStorage:FindFirstChild(fname)
            local inst = root and root:FindFirstChild(name, true)
            t, src = WT.fromInstance(inst, root)
            if t then return done(t, fname .. " " .. src) end
        end
        return nil
    end

    function WT.label(name)
        return name .. " [" .. (WT.resolve(name) or "?") .. "]"
    end

    -- returns label list (sorted by type, then name) + label->name map
    function WT.labels()
        local names, labels, map = listWeaponNames(), {}, {}
        local rank = {}
        for _, n in ipairs(names) do
            local l = WT.label(n)
            labels[#labels + 1] = l; map[l] = n; rank[l] = (WT.resolve(n) or "~") .. "|" .. n
        end
        table.sort(labels, function(a, b) return rank[a] < rank[b] end)
        return labels, map
    end

    local function dumpInstance(inst)
        if not inst then return "-" end
        local parts = { inst.ClassName }
        for k, v in pairs(inst:GetAttributes()) do parts[#parts + 1] = k .. "=" .. tostring(v) end
        for _, ch in ipairs(inst:GetChildren()) do
            parts[#parts + 1] = ch.Name .. ":" .. ch.ClassName .. (ch:IsA("ValueBase") and ("=" .. tostring(ch.Value)) or "")
        end
        return table.concat(parts, ", ")
    end

    -- full scan: every owned Tool, every weapon in ReplicatedStorage.Skill, every seller NPC
    function WT.scan()
        pcall(function() if refreshCraftList then refreshCraftList() end end)
        local names, seen = {}, {}
        local function add(n) if not seen[n] then seen[n] = true; names[#names + 1] = n end end
        for _, n in ipairs(listWeaponNames()) do add(n) end
        local skill = ReplicatedStorage:FindFirstChild("Skill")
        if skill then for _, ch in ipairs(skill:GetChildren()) do add(ch.Name) end end
        if CRAFT and CRAFT.list then for _, w in ipairs(CRAFT.list) do add(w.name) end end
        table.sort(names)
        local lines, unknown, byType = {}, {}, {}
        for _, n in ipairs(names) do
            local t, src = WT.resolve(n)
            lines[#lines + 1] = string.format("%s | %s | %s", n, t or "?", src or "not found")
            if t then byType[t] = (byType[t] or 0) + 1 else unknown[#unknown + 1] = n end
        end
        local head = {}
        for t, c in pairs(byType) do head[#head + 1] = t .. "=" .. c end
        table.sort(head)
        local out = { "Scanned " .. #names .. " weapons  (" .. table.concat(head, ", ") .. ", ?=" .. #unknown .. ")" }
        for _, l in ipairs(lines) do out[#out + 1] = l end
        if #unknown > 0 then
            out[#out + 1] = "--- raw data of unknown types (send this to fix the resolver) ---"
            for _, n in ipairs(unknown) do
                out[#out + 1] = n .. "\n  Tool : " .. dumpInstance(findTool(n))
                    .. "\n  Skill: " .. dumpInstance(skill and skill:FindFirstChild(n, true))
            end
        end
        WT.report = table.concat(out, "\n")
        pcall(print, "[WeaponScan]\n" .. WT.report)
        pcall(function() if setclipboard then setclipboard(WT.report) end end)
        return WT.report, #names, #unknown
    end
end

function listWeaponNames()
    local now = tick()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local bp = getBackpack()
    local present = {}
    local function add(container)
        if not container then return end
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") then
                present[t.Name] = true
                knownWeapons[t.Name] = now
            end
        end
    end
    add(char)
    add(bp)

    local alive = hum ~= nil and hum.Health > 0 and bp ~= nil
    for name, seen in pairs(knownWeapons) do
        if not present[name] then
            if alive then
                -- really gone (sold / stored / traded): forget it after a grace period
                if now - seen > WEAPON_FORGET_AFTER then knownWeapons[name] = nil end
            else
                -- dead or respawning: freeze the timer so death never removes options
                knownWeapons[name] = now
            end
        end
    end

    local names = {}
    for n in pairs(knownWeapons) do table.insert(names, n) end
    table.sort(names)
    return names
end

function selectedSet()
    local set = {}
    for _, n in ipairs(CONFIG.WeaponNames) do set[n] = true end
    return set
end

local lastEquipSync = 0
skillLock = false -- true while Auto Skills is swapping weapons (pauses syncWeapons)
local function syncWeapons()
    if skillLock then return end
    if #CONFIG.WeaponNames == 0 then return end
    local now = tick()
    if now - lastEquipSync < 0.4 then return end
    lastEquipSync = now
    pcall(function()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local bp = getBackpack()
        if not (char and hum and bp) then return end
        local want = selectedSet()
        -- put away tools that are not selected
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and not want[t.Name] then t.Parent = bp end
        end
        -- hold every selected tool
        local holding = false
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("Tool") then holding = true; break end
        end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and want[t.Name] then
                if holding then
                    t.Parent = char
                else
                    hum:EquipTool(t)
                    holding = true
                end
            end
        end
    end)
end

skillWindowUntil = 0 -- while tick() < this, basic attacks pause so a skill can start

local function tryAttack()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if tick() < skillWindowUntil then return end -- <<< new line

    -- Selected weapons: activate every selected tool currently held
    if #CONFIG.WeaponNames > 0 then
        local want = selectedSet()
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and want[t.Name] then
                pcall(function() t:Activate() end)
            end
        end
        return
    end

    -- No selection: default behavior (first available tool)
    local tool = char:FindFirstChildWhichIsA("Tool")
    if tool then pcall(function() tool:Activate() end); return end
    local bp = getBackpack()
    if bp then
        local t = bp:FindFirstChildWhichIsA("Tool")
        if t then
            pcall(function() hum:EquipTool(t) end)
            task.wait(0.05)
            pcall(function() t:Activate() end)
            return
        end
    end
end

local function findTarget(targetName)
    targetName = targetName or CONFIG.TargetMobName
    if not targetName then return nil end
    local myRoot = getMyRoot()
    if not myRoot then return nil end
    local wildcard = targetName == "*"
    if wildcard then
        if tick() - lastWildFind < 0.5 then return nil end -- throttle the wide scan
        lastWildFind = tick()
    end

    -- where to look: Workspace.Mobs (+ Workspace.Raid); in a raid map with neither, the whole Workspace
    local roots = {}
    local mobsRoot = getMobsRoot()
    if mobsRoot then roots[#roots + 1] = mobsRoot end
    if wildcard then
        local raidFolder = Workspace:FindFirstChild("Raid")
        if raidFolder then roots[#roots + 1] = raidFolder end
        if #roots == 0 then roots[1] = Workspace end
    end
    if #roots == 0 then return nil end

    local npcFolder = Workspace:FindFirstChild("NPC")
    local best, bestDist = nil, math.huge
    for _, root in ipairs(roots) do
        for _, mob in ipairs(root:GetDescendants()) do
            if (wildcard or mob.Name == targetName) and mob.Name ~= "Base" and mob:IsA("Model") and isMobModel(mob)
                and not (wildcard and npcFolder and mob:IsDescendantOf(npcFolder)) then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local mp = getMobPart(mob)
                    if mp then
                        local d = (mp.Position - myRoot.Position).Magnitude
                        if d < bestDist then best, bestDist = mob, d end
                    end
                end
            end
        end
    end
    return best
end

-- Where to stand relative to the mob (Setting > Farm)
local function getFarmCFrame(mobPart)
    local d = tonumber(CONFIG.FarmDistance) or 6
    local mode = CONFIG.FarmPosition
    local base = mobPart.CFrame
    local target = mobPart.Position
    if mode == "Above" then
        return CFrame.lookAt(target + Vector3.new(0, d, 0), target, Vector3.new(0, 0, 1))
    elseif mode == "Below" then
        return CFrame.lookAt(target - Vector3.new(0, d, 0), target, Vector3.new(0, 0, 1))
    elseif mode == "Behind" then
        return CFrame.lookAt((base * CFrame.new(0, 0, d)).Position, target)
    else -- Front
        return CFrame.lookAt((base * CFrame.new(0, 0, -d)).Position, target)
    end
end

lastBossSelection = ""
local lastFarmTargetName = nil
lastBossName = nil

local function getBossSelectionKey()
    local names = {}
    for _, name in ipairs(CONFIG.BossNames) do
        if type(name) == "string" then table.insert(names, name) end
    end
    table.sort(names)
    return table.concat(names, "|")
end

local function pickRandomAliveBoss()
    local candidates = {}
    for _, name in ipairs(CONFIG.BossNames) do
        local model = findTarget(name)
        if model then
            table.insert(candidates, {name = name, model = model})
        end
    end
    if #candidates == 0 then return nil, nil end

    -- Avoid immediately choosing the same boss again when another boss is alive.
    local alternatives = {}
    if #candidates > 1 then
        for _, candidate in ipairs(candidates) do
            if candidate.name ~= lastBossName then
                table.insert(alternatives, candidate)
            end
        end
    end
    local pool = (#alternatives > 0) and alternatives or candidates
    local chosen = pool[math.random(1, #pool)]
    lastBossName = chosen.name
    return chosen.name, chosen.model
end

CONFIG.FishCtl = false -- Auto Fishing is idle-time only: true while it may move the character (no boss/mob target engaged)
holdCFrame = nil -- last farm position: kept while there is no target so the character does not fall

bossLocked = false -- true while a boss is the locked target (prevents ping-pong with the mob)

function isAliveModel(m)
    local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0
end

-- the boss is named "Von Joestar" in the game: match case-insensitively, cache the model, rescan at most every 0.5s
local vonCache, vonScanAt = nil, 0
function VON.find()
    if vonCache and isAliveModel(vonCache) then return vonCache end
    vonCache = nil
    if tick() - vonScanAt < 0.3 then return nil end -- throttle: never scan every frame
    vonScanAt = tick()
    -- the real model name is "Von Joestar" (not upper case): match case-insensitively
    local function isVon(o)
        if not o:IsA("Model") then return false end
        local n = o.Name:lower()
        if not n:find("joestar", 1, true) or n:find("summon", 1, true) then return false end
        return isAliveModel(o) and getMobPart(o) ~= nil
    end
    local mr = getMobsRoot()
    if mr then
        for _, o in ipairs(mr:GetDescendants()) do
            if isVon(o) then vonCache = o; return o end
        end
    end
    for _, o in ipairs(Workspace:GetChildren()) do
        if isVon(o) then vonCache = o; return o end
    end
    return nil
end

local sbCache, sbScanAt = nil, 0
function SB.find()
    if sbCache and isAliveModel(sbCache) then return sbCache end
    sbCache = nil
    if tick() - sbScanAt < 0.3 then return nil end
    sbScanAt = tick()
    local want = tostring(SB.selected or ""):lower()
    if want == "" then return nil end
    local function isBoss(o)
        if not o:IsA("Model") or o:FindFirstChildOfClass("Humanoid") == nil then return false end
        local n = o.Name:lower()
        return (n == want or n:find(want, 1, true) ~= nil) and not n:find("summon", 1, true)
            and isAliveModel(o) and getMobPart(o) ~= nil
    end
    local mr = getMobsRoot()
    if mr then for _, o in ipairs(mr:GetDescendants()) do if isBoss(o) then sbCache = o; return o end end end
    for _, o in ipairs(Workspace:GetChildren()) do if isBoss(o) then sbCache = o; return o end end
    return nil
end

do
local giCache, giScanAt = nil, 0
function GI.find()
    if giCache and isAliveModel(giCache) then return giCache end
    giCache = nil
    if tick() - giScanAt < 0.3 then return nil end
    giScanAt = tick()
    local want = tostring(GI.selected or ""):lower()
    if want == "" then return nil end
    local function isBoss(o)
        if not o:IsA("Model") or o:FindFirstChildOfClass("Humanoid") == nil then return false end
        local n = o.Name:lower()
        return (n == want or n:find(want, 1, true) ~= nil) and not n:find("summon", 1, true)
            and isAliveModel(o) and getMobPart(o) ~= nil
    end
    local mr = getMobsRoot()
    if mr then for _, o in ipairs(mr:GetDescendants()) do if isBoss(o) then giCache = o; return o end end end
    for _, o in ipairs(Workspace:GetChildren()) do if isBoss(o) then giCache = o; return o end end
    return nil
end

end

do
local wouCache, wouScanAt = nil, 0
function WOU.find()
    if wouCache and isAliveModel(wouCache) then return wouCache end
    wouCache = nil
    if tick() - wouScanAt < 0.3 then return nil end
    wouScanAt = tick()
    local want = tostring(WOU.selected or ""):lower()
    if want == "" then return nil end
    local function isBoss(o)
        if not o:IsA("Model") or o:FindFirstChildOfClass("Humanoid") == nil then return false end
        local n = o.Name:lower()
        return (n == want or n:find("^" .. want .. "[%s_%-%d]") ~= nil) and not n:find("summon", 1, true)
            and isAliveModel(o) and getMobPart(o) ~= nil
    end
    local mr = getMobsRoot()
    if mr then for _, o in ipairs(mr:GetDescendants()) do if isBoss(o) then wouCache = o; return o end end end
    for _, o in ipairs(Workspace:GetChildren()) do if isBoss(o) then wouCache = o; return o end end
    return nil
end

end

do
local hlCache, hlScanAt = nil, 0
function HL.find()
    if hlCache and isAliveModel(hlCache) then return hlCache end
    hlCache = nil
    if tick() - hlScanAt < 0.3 then return nil end
    hlScanAt = tick()
    local want = tostring(HL.selected or ""):lower()
    if want == "" then return nil end
    local function isBoss(o)
        if not o:IsA("Model") or o:FindFirstChildOfClass("Humanoid") == nil then return false end
        local n = o.Name:lower()
        return (n == want or n:find("^" .. want .. "[%s_%-%d]") ~= nil) and not n:find("summon", 1, true)
            and isAliveModel(o) and getMobPart(o) ~= nil
    end
    local mr = getMobsRoot()
    if mr then for _, o in ipairs(mr:GetDescendants()) do if isBoss(o) then hlCache = o; return o end end end
    for _, o in ipairs(Workspace:GetChildren()) do if isBoss(o) then hlCache = o; return o end end
    return nil
end

end

do
local gyuCache, gyuScanAt = nil, 0
function GYU.find()
    if gyuCache and isAliveModel(gyuCache) then return gyuCache end
    gyuCache = nil
    if tick() - gyuScanAt < 0.3 then return nil end
    gyuScanAt = tick()
    local want = tostring(GYU.selected or ""):lower()
    if want == "" then return nil end
    local function isBoss(o)
        if not o:IsA("Model") or o:FindFirstChildOfClass("Humanoid") == nil then return false end
        local n = o.Name:lower()
        return (n == want or n:find("^" .. want .. "[%s_%-%d]") ~= nil) and not n:find("summon", 1, true)
            and isAliveModel(o) and getMobPart(o) ~= nil
    end
    local mr = getMobsRoot()
    if mr then for _, o in ipairs(mr:GetDescendants()) do if isBoss(o) then gyuCache = o; return o end end end
    for _, o in ipairs(Workspace:GetChildren()) do if isBoss(o) then gyuCache = o; return o end end
    return nil
end

end

local function autoFarmStepInner()
    farmEngaged = false
    if VON.busy or SB.busy or GI.busy or LU.busy or WOU.busy or HL.busy or GYU.busy then return end -- summon sequence is moving the character
    if not CONFIG.AutoFarm and not CONFIG.AutoBoss and not raidFarmActive and not VON.enabled and not SB.enabled and not GI.enabled and not LU.enabled and not WOU.enabled and not HL.enabled and not GYU.enabled and not DUO.enabled and not GZ.enabled and not GR.enabled and not ITEM.enabled then bossLocked = false; return end

    local wantBoss = CONFIG.AutoBoss and not raidFarmActive and #CONFIG.BossNames > 0
    local wantMob = CONFIG.AutoFarm or raidFarmActive
    local targetName = raidFarmActive and "*" or CONFIG.TargetMobName
    if ITEM.enabled and not raidFarmActive then
        wantMob = true; targetName = ITEM.target -- Auto Farm Items (summon / grimoire overrides below win)
    end
    if GR.enabled and GR.farmMob and not raidFarmActive then
        wantMob = true; targetName = GR.farmMob -- Auto Grimoires: farming a missing material (lowest priority override)
    end
    if VON.enabled and VON.farmJester and not raidFarmActive then
        wantMob = true; targetName = "Jester" -- no Von Soul left: farm Jester until one drops
    end

    if SB.enabled and SB.farmMob and not raidFarmActive then
        wantMob = true; targetName = SB.farmMob -- missing summon items: farm the mob that drops them
    end
    if GI.enabled and GI.farmMob and not raidFarmActive then
        wantMob = true; targetName = GI.farmMob -- missing summon items: farm the mob that drops them
    end

    if WOU.enabled and WOU.farmMob and not raidFarmActive then
        wantMob = true; targetName = WOU.farmMob -- not enough Stand Arrows: farm Morioh Student
    end

    if HL.enabled and HL.farmMob and not raidFarmActive then
        wantMob = true; targetName = HL.farmMob -- missing Summon Orb / Temp V: farm the mob that drops it
    end

    if GYU.enabled and GYU.farmMob and not raidFarmActive then
        wantMob = true; targetName = GYU.farmMob -- no Brother Head: farm Daki
    end

    if GZ.enabled and not raidFarmActive then
        wantMob = true; targetName = "Kaiju Hatchling"
    end

    if DUO.enabled and DUO.farmMob and not raidFarmActive then
        wantMob = true; targetName = DUO.farmMob
    end

    if CONFIG.AutoBoss and not raidFarmActive then
        local selectionKey = getBossSelectionKey()
        if selectionKey ~= lastBossSelection then
            lastBossSelection = selectionKey
            if bossLocked then currentTarget = nil; bossLocked = false end
            lastBossName = nil
        end
        if #CONFIG.BossNames == 0 and not wantMob then
            farmStatus("No boss selected.")
            currentTarget = nil
            return
        end
    end

    local char = LP.Character
    local myRoot = getMyRoot()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not myRoot or not hum or hum.Health <= 0 then return end

    -- 1) keep the locked boss until it dies (no switching back to the mob)
    if bossLocked then
        if isAliveModel(currentTarget) then
            targetName = lastBossName
        else
            bossLocked = false
            currentTarget = nil
        end
    end

    -- 2a) VON JOESTAR (own toggle) has the highest priority
    if not bossLocked and VON.enabled and not raidFarmActive then
        local vm = VON.find()
        if vm then
            bossLocked = true
            currentTarget = vm
            targetName = vm.Name
            lastBossName = vm.Name
        end
    end

    -- 2b) boss summoned through the "SummonBoss" NPC list
    if SB.locked and not (SB.enabled and SB.fight and isAliveModel(SB.fight)) then
        bossLocked, SB.locked, currentTarget = false, false, nil
        targetName = SB.farmMob or targetName
    end
    if SB.enabled and SB.selected == "Jotaro" and not raidFarmActive then
        if SB.fight and isAliveModel(SB.fight) then
            bossLocked, SB.locked = true, true
            currentTarget, targetName, lastBossName = SB.fight, SB.fight.Name, SB.fight.Name
        end
    elseif not bossLocked and SB.enabled and not raidFarmActive then
        local bm = SB.find()
        if bm then
            bossLocked = true
            currentTarget = bm
            targetName = bm.Name
            lastBossName = bm.Name
        end
    end

    -- 2c) boss summoned through the "SummonBoss" NPC list
    if not bossLocked and GI.enabled and not raidFarmActive then
        local bm = GI.find()
        if bm then
            bossLocked = true
            currentTarget = bm
            targetName = bm.Name
            lastBossName = bm.Name
        end
    end

    -- 2c2) Auto Boss Luffy (Gear5)
    if not bossLocked and LU.enabled and not raidFarmActive then
        local bm = LU.find()
        if bm then
            bossLocked = true
            currentTarget = bm
            targetName = bm.Name
            lastBossName = bm.Name
        end
    end

    -- 2d) Auto Boss WoU
    if not bossLocked and WOU.enabled and not raidFarmActive then
        local bm = WOU.find()
        if bm then
            bossLocked = true
            currentTarget = bm
            targetName = bm.Name
            lastBossName = bm.Name
        end
    end

    -- 2e) Auto Boss Homelander
    if not bossLocked and HL.enabled and not raidFarmActive then
        local bm = HL.find()
        if bm then
            bossLocked = true
            currentTarget = bm
            targetName = bm.Name
            lastBossName = bm.Name
        end
    end

    -- 2f) Auto Boss Gyutaro
    if not bossLocked and GYU.enabled and not raidFarmActive then
        local bm = GYU.find()
        if bm then
            bossLocked = true
            currentTarget = bm
            targetName = bm.Name
            lastBossName = bm.Name
        end
    end

    -- Crimson + Ragna: direct fight only for a boss that cannot be dragged
    local duoFight = DUO.enabled and not raidFarmActive and DUO.fight
    if duoFight and isAliveModel(duoFight) then
        bossLocked, DUO.locked = true, true
        currentTarget, targetName, lastBossName = duoFight, duoFight.Name, duoFight.Name
    elseif DUO.locked then
        bossLocked, DUO.locked, currentTarget = false, false, nil
        targetName = DUO.farmMob or targetName
    end

    -- Godzilla (or a hatchling being grabbed)
    local gzFight = GZ.enabled and not raidFarmActive and GZ.fight
    if gzFight and isAliveModel(gzFight) then
        bossLocked, GZ.locked = true, true
        currentTarget, targetName = gzFight, gzFight.Name
    elseif GZ.locked then
        bossLocked, GZ.locked, currentTarget = false, false, nil
        targetName = "Kaiju Hatchling"
    end

    -- 2) boss has priority: pick one as soon as any selected boss is alive
    if not bossLocked and wantBoss then
        local n, m = pickRandomAliveBoss()
        if m then
            bossLocked = true
            currentTarget = m
            targetName = n
        end
    end

    -- 3) otherwise farm the mob (also the "return to mob" step after a boss dies)
    if not bossLocked then
        if not wantMob then
            farmStatus("No selected boss is alive - waiting.")
            return
        end
        if targetName ~= lastFarmTargetName then
            currentTarget = nil
            lastFarmTargetName = targetName
        end
        if currentTarget and not isAliveModel(currentTarget) then currentTarget = nil end
        if not currentTarget and targetName then currentTarget = findTarget(targetName) end
    end

    if not targetName or not currentTarget then
        -- no mob left: autoFarmStep keeps holdCFrame (last farm spot), so we stay/return there safely
        farmStatus('No alive "' .. tostring(targetName) .. '" found - waiting. Skills paused.')
        return
    end

    local mobPart = getMobPart(currentTarget)
    if not mobPart then currentTarget = nil; bossLocked = false; return end

    farmEngaged = true
    syncWeapons()
    farmStatus(bossLocked and ("Boss: " .. tostring(targetName)) or (raidFarmActive and "Raid farm: nearest mob" or "Farming: " .. tostring(targetName)))
    pcall(function()
        local cf = getFarmCFrame(mobPart)
        -- keep the mob farm spot as the "home" position; a boss only sets it if none exists yet
        if not bossLocked or not holdCFrame then holdCFrame = cf end
        myRoot.CFrame = cf
        myRoot.Velocity = Vector3.zero
    end)
    if tick() - lastAttack >= ATTACK_INTERVAL then
        lastAttack = tick()
        tryAttack()
    end
end
function autoFarmStep()
    if VON.busy or SB.busy or GI.busy or LU.busy or WOU.busy or HL.busy or GYU.busy then return end
    autoFarmStepInner()
    if not (CONFIG.AutoFarm or CONFIG.AutoBoss or raidFarmActive or VON.enabled or SB.enabled or GI.enabled or LU.enabled or WOU.enabled or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled or GR.enabled) then
        holdCFrame = nil
        return
    end
    if farmEngaged or not holdCFrame or CONFIG.FishCtl then return end -- fishing owns the character while idle
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = getMyRoot()
    if not root or not hum or hum.Health <= 0 then holdCFrame = nil; return end
    pcall(function()
        root.CFrame = holdCFrame
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end
end
do
-- ================= AUTO SKILLS =================
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local function pressKey(keyCode)
    if VIM then
        pcall(function()
            VIM:SendKeyEvent(true, keyCode, false, game)
            task.wait(0.02)
            VIM:SendKeyEvent(false, keyCode, false, game)
        end)
        return true
    end
    if typeof(keypress) == "function" then
        pcall(function()
            keypress(keyCode.Value); task.wait(0.02); keyrelease(keyCode.Value)
        end)
        return true
    end
    if typeof(keyclick) == "function" then
        pcall(function() keyclick(keyCode.Value) end); return true
    end
    return false
end

-- Skills only fire while a hack feature (currently Auto Farm) is running
function isHackRunning()
    return (CONFIG.AutoFarm or CONFIG.AutoBoss or raidFarmActive or VON.enabled or SB.enabled or GI.enabled or LU.enabled or WOU.enabled or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled or GR.enabled or ITEM.enabled) and farmEngaged
end

end
do
-- ================= AUTO ROLL (Random Chance) =================
-- Remote: ReplicatedStorage.System.RandomItem, FireServer(5) = Open x5
local RandomItemRemote
local rollCount, lastRoll = 0, 0
--  assigned in the UI section

local function getRandomItemRemote()
    if RandomItemRemote and RandomItemRemote.Parent then return RandomItemRemote end
    local sys = ReplicatedStorage:FindFirstChild("System")
    RandomItemRemote = sys and sys:FindFirstChild("RandomItem")
    return RandomItemRemote
end

function autoRollStep()
    if not CONFIG.AutoRoll then return end
    local now = tick()
    if now - lastRoll < ROLL_INTERVAL then return end
    lastRoll = now
    local r = getRandomItemRemote()
    if not r then return end
    local ok = pcall(function() r:FireServer(CONFIG.RollAmount) end)
    if ok then
        rollCount = rollCount + 1
        if rollPara then
            rollPara:SetContent(string.format("Rolled %d times (x%d each)", rollCount, CONFIG.RollAmount))
        end
    end
end

end
do
-- ================= ISLAND ESP =================
-- ReplicatedStorage.Modules.IslandInfo = { [islandName] = { Position = Vector3, Range = number } }
-- (the game itself uses it to set the character's "Island" attribute)
local IslandInfo
pcall(function()
    local mod = ReplicatedStorage:FindFirstChild("Modules")
    mod = mod and mod:FindFirstChild("IslandInfo")
    if mod then IslandInfo = require(mod) end
end)

islandESP = {}      -- name -> { part, label, pos }

local ISLAND_LABEL_HEIGHT = 40 -- studs above the island point so the label is easy to see

function getIslandPoints()
    local list = {}
    if type(IslandInfo) == "table" then
        for name, info in pairs(IslandInfo) do
            local pos = type(info) == "table" and (info.Position or info.CFrame or info.Pos or info.Center) or info
            if typeof(pos) == "CFrame" then pos = pos.Position end
            if typeof(pos) == "Vector3" then
                table.insert(list, { name = tostring(name), pos = pos })
            end
        end
    end
    if #list == 0 then
        -- fallback: average position of the mobs of each island folder
        local root = getMobsRoot()
        if root then
            for _, island in ipairs(root:GetChildren()) do
                if island:IsA("Folder") then
                    local sum, n = Vector3.zero, 0
                    for _, mob in ipairs(island:GetChildren()) do
                        local mp = isMobModel(mob) and getMobPart(mob)
                        if mp then sum = sum + mp.Position; n = n + 1 end
                    end
                    if n > 0 then table.insert(list, { name = island.Name, pos = sum / n }) end
                end
            end
        end
    end
    return list
end

function clearIslandESP()
    for _, d in pairs(islandESP) do
        pcall(function() d.part:Destroy() end)
    end
    islandESP = {}
end

function buildIslandESP()
    clearIslandESP()
    if not islandFolder or not islandFolder.Parent then
        islandFolder = Instance.new("Folder")
        islandFolder.Name = "SakuraIslandESP"
        islandFolder.Parent = Workspace
    end
    for _, it in ipairs(getIslandPoints()) do
        local part = Instance.new("Part")
        part.Name = it.name
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Transparency = 1
        part.Size = Vector3.new(1, 1, 1)
        part.Position = it.pos + Vector3.new(0, ISLAND_LABEL_HEIGHT, 0)
        part.Parent = islandFolder

        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.new(0, 170, 0, 44)
        bb.AlwaysOnTop = true
        bb.MaxDistance = 1e9
        bb.ResetOnSpawn = false
        bb.Adornee = part
        bb.Parent = part

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.TextColor3 = CONFIG.IslandColor
        label.TextStrokeTransparency = 0.2
        label.Font = Enum.Font.GothamBold
        label.TextScaled = true
        label.Text = it.name
        label.Parent = bb

        islandESP[it.name] = { part = part, label = label, pos = it.pos }
    end
end

end
do
-- ================= ISLAND TELEPORT =================


lastIslandNames = {}

function getIslandNames()
    local names = {}
    for _, it in ipairs(getIslandPoints()) do table.insert(names, it.name) end
    table.sort(names)
    return names
end

function teleportToIsland(name)
    local root = getMyRoot()
    if not root or not name then return false end
    for _, it in ipairs(getIslandPoints()) do
        if it.name == name then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { LP.Character, islandFolder }
            local hit = Workspace:Raycast(it.pos + Vector3.new(0, 300, 0), Vector3.new(0, -1000, 0), params)
            local target = (hit and hit.Position or it.pos) + Vector3.new(0, 6, 0)
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(target)
            return true
        end
    end
    return false
end

-- Island change used by the auto features. The old "hold position" (holdCFrame = last farm spot, kept so the
-- character does not fall) pulled the character straight back to the previous island every frame while the
-- new island's mobs were not loaded yet -> endless TP / snap-back loop. So the hold point moves with us.
function goToIsland(name)
    if not teleportToIsland(name) then return false end
    currentTarget = nil
    local r = getMyRoot()
    holdCFrame = r and r.CFrame or nil
    return true
end

end
do
-- ================= AUTO STORE =================
-- MainGui.INVENTORY.BackpackFrame ("TO STORE"): each item Frame has a Button whose
-- MouseButton1Click handler (Monitor script) moves the item into storage.
STORE = {
    enabled  = false,
    interval = 1,    -- seconds between passes
    delay    = 0.15, -- seconds between items
    skip     = {},   -- item names to keep, e.g. { ["Seven"] = true }
}

local function getInventoryGui()
    local pg = LP:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("MainGui")
    local inv = main and main:FindFirstChild("INVENTORY")
    return inv, inv and inv:FindFirstChild("BackpackFrame")
end

function getInvRemote()
    local sys = ReplicatedStorage:FindFirstChild("System")
    local inv = sys and sys:FindFirstChild("Inv")
    return inv and inv:FindFirstChild("Inventory") -- RemoteFunction
end

-- RemoteFunction:InvokeServer can yield forever if the server never answers; that froze whole loops.
function invokeTimeout(remote, timeout, ...)
    local args = table.pack(...)
    local done, ok, res = false, false, nil
    task.spawn(function()
        ok, res = pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
        done = true
    end)
    local t = tick()
    while not done and tick() - t < timeout do task.wait(0.05) end
    if not done then return false, nil end
    return ok, res
end

local lastStoreFail = {} -- item name -> time until we stop retrying it

function storeOnce()
    local remote = getInvRemote()
    local bp = getBackpack()
    local items = ReplicatedStorage:FindFirstChild("Items")
    if not remote or not bp or not items then return 0 end
    local skills = ReplicatedStorage:FindFirstChild("Skill")
    local keep = selectedSet() -- never store the weapons you selected

    -- storable item = Tool in Backpack that exists in ReplicatedStorage.Items
    -- and is not a weapon (weapons live in ReplicatedStorage.Skill)
    local counts = {}
    for _, t in ipairs(bp:GetChildren()) do
        local nm = t.Name
        if t:IsA("Tool")
            and not STORE.skip[nm] and not keep[nm]
            and items:FindFirstChild(nm)
            and not (skills and skills:FindFirstChild(nm))
            and (not lastStoreFail[nm] or tick() > lastStoreFail[nm]) then
            counts[nm] = (counts[nm] or 0) + (tonumber(t:GetAttribute("Amount")) or 1)
        end
    end

    local n = 0
    for nm, amount in pairs(counts) do
        if not STORE.enabled then break end
        -- same call the game's own Store button makes
        local ok, res = invokeTimeout(remote, 3, "Add", nm, amount)
        if ok and res ~= false then
            n += 1
        else
            lastStoreFail[nm] = tick() + 30 -- back off if the server refuses
        end
        task.wait(STORE.delay)
    end
    return n
end

alive = true -- must be declared BEFORE the loops below (otherwise they see a nil global and never run)

end
do
-- ================= AUTO RANDOM STATS =================
STATS = {
    Melee   = { label = "Melee",   statsNode = "StatsMelee",   rerollNode = "RerollMelee",   frame = "MELEEFRAME" },
    Health  = { label = "Health",  statsNode = "StatsHP",      rerollNode = "RerollHP",      frame = "HPFRAME" },
    Weapon  = { label = "Weapon",  statsNode = "StatsWeapon",  rerollNode = "RerollSword",   frame = "SWFRAME" },
    Special = { label = "Special", statsNode = "StatsSpecial", rerollNode = "RerollSpecial", frame = "DFFRAME" },
    Luck    = { label = "Luck",    statsNode = "StatsLucky",   rerollNode = "RerollLucky",   frame = "LKFRAME" },
}
RANK_ORDER = { F = 1, E = 2, D = 3, C = 4, B = 5, A = 6, S = 7, SS = 8, SSS = 9 }
ARS = { enabled = false, lastMsg = nil, statusCb = nil }
local ARS_INTERVAL = 0.8 -- seconds between rerolls

function arsStatus(m)
    if m == ARS.lastMsg then return end
    ARS.lastMsg = m
    if ARS.statusCb then pcall(ARS.statusCb, m) end
end

local function arsGui()
    local pg = LP:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("MainGui")
    return main and main:FindFirstChild("STATSREROLL")
end

local function arsNpc()
    local npcs = Workspace:FindFirstChild("NPC")
    local npc = npcs and npcs:FindFirstChild("StatsNPC")
    local cd = npc and npc:FindFirstChildWhichIsA("ClickDetector", true)
    return npc, cd
end

local function arsFireButton(btn)
    if not btn then return false end
    local ok = pcall(function()
        local cs = getconnections(btn.MouseButton1Click)
        for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
    end)
    return ok
end

local function arsReadRank(statKey)
    local gui = arsGui()
    local node = gui and gui:FindFirstChild(STATS[statKey].statsNode)
    if not node then return nil end
    local tl = node:FindFirstChildOfClass("TextLabel")
    local raw = (tl and tl.Text) or (node:IsA("TextButton") and node.Text) or ""
    return (tostring(raw):upper():gsub("%s+", ""))
end

local function arsClick(btn)
    local fired = false
    local ok, cs = pcall(getconnections, btn.MouseButton1Click)
    if ok and cs then
        for _, c in ipairs(cs) do pcall(function() c:Fire() end); fired = true end
    end
    if not fired then pcall(function() btn:Activate() end) end
end

local arsOpenedOnce = false
local arsNoRankSince = nil

function arsKeyCount()
    local total = 0
    local inv = LP:FindFirstChild("InvData")
    local v = inv and inv:FindFirstChild("Stats Key")
    if v and v:IsA("ValueBase") then total += tonumber(v.Value) or 0 end
    for _, c in ipairs({getBackpack(), LP.Character}) do
        if c then
            for _, t in ipairs(c:GetChildren()) do
                if t:IsA("Tool") and t.Name == "Stats Key" then
                    total += tonumber(t:GetAttribute("Amount")) or 1
                end
            end
        end
    end
    return total
end

local function arsStep()
    if not ARS.enabled then return end
    local goal = (CONFIG.StatsGoalRank or ""):upper()
    local list = CONFIG.StatsTargets
    if not RANK_ORDER[goal] then
        arsStatus("Invalid config (goal)"); ARS.enabled = false; return
    end
    if type(list) ~= "table" or #list == 0 then
        arsStatus("No stat selected"); return
    end

    local gui = arsGui()
    if not gui then arsStatus("PlayerGui.MainGui.STATSREROLL not found"); return end

    -- read the rank of all selected stats
    local pending, unread, parts = {}, false, {}
    local goalN = RANK_ORDER[goal]
    for _, key in ipairs(list) do
        local cur = arsReadRank(key)
        if not cur or cur == "" then
            unread = true
        else
            local n = RANK_ORDER[cur]
            if not n then arsStatus("Unknown rank: '" .. cur .. "' (" .. key .. ")"); return end
            table.insert(parts, STATS[key].label .. "=" .. cur)
            if n < goalN then table.insert(pending, key) end
        end
    end

    if unread then
        arsNoRankSince = arsNoRankSince or tick()
        if not arsOpenedOnce and tick() - arsNoRankSince > 2 then
            local npc, cd = arsNpc()
            local root = getMyRoot()
            if npc and cd and root then
                arsOpenedOnce = true
                local back = root.CFrame
                root.CFrame = CFrame.new(npcPosition(npc) + Vector3.new(0, 3, 6))
                task.wait(0.4)
                pcall(fireclickdetector, cd)
                task.wait(0.6)
                root.CFrame = back
                arsStatus("Stats panel opened once")
                return
            end
        end
        arsStatus("Reading ranks...")
        return
    end
    arsNoRankSince = nil

    if #pending == 0 then
        arsStatus("All reached (>= " .. goal .. "): " .. table.concat(parts, ", ") .. " - STOPPED")
        ARS.enabled = false
        if ARS.tog and ARS.tog.Set then pcall(ARS.tog.Set, false) end
        return
    end

    local conf = gui:FindFirstChild("Confirmation")
    if conf and conf.Visible then
        local yes = conf:FindFirstChild("Yes")
        if yes then arsClick(yes) end
        arsStatus("Confirming reroll")
        task.wait(ARS_INTERVAL)
        return
    end

    local btn = gui:FindFirstChild(STATS[pending[1]].rerollNode)
    if not btn then arsStatus("Button not found: " .. STATS[pending[1]].rerollNode); return end

    local keys = arsKeyCount()
    if keys < 2 then
        if not CONFIG.StatsUseGems then
            arsStatus("Out of Stats Keys (" .. keys .. ") - STOPPED | " .. table.concat(parts, ", "))
            ARS.enabled = false
            if ARS.tog and ARS.tog.Set then pcall(ARS.tog.Set, false) end
            return
        end
        local gems = dataValue("Gems")
        if gems < 1000 then
            arsStatus("Out of Keys and not enough Gems (" .. fmtNum(gems) .. ") - STOPPED")
            ARS.enabled = false
            if ARS.tog and ARS.tog.Set then pcall(ARS.tog.Set, false) end
            return
        end
    end

    arsClick(btn)
    arsStatus(string.format("Reroll %s -> goal %s | Key: %s | %s",
        STATS[pending[1]].label, goal, keys and tostring(keys) or "?", table.concat(parts, ", ")))
    task.wait(ARS_INTERVAL)
end

task.spawn(function()
    while alive do
        task.wait(0.1)
        if ARS.enabled then pcall(arsStep) end
    end
end)

end
do
-- ================= AUTO ALL RAID =================
CASTLE = {
    enabled = false,
    autoReplay = true, -- press Replay on the result board while Castle Tickets remain
    lastReplay = 0,
    replayCount = 0,
    summoned = false, -- a gate was already opened this session: never spend a second ticket automatically
    MAIN_PLACE = 117676969731858,
    RAID_PLACE = 135193584835072,
}

local lastCastleOpen = 0
local lastStartTry, startAttempt = 0, 0

function castleStatus(msg)
    if castlePara then pcall(function() castlePara:SetContent(msg) end) end
end

local function castleInvRemote()
    local sys = ReplicatedStorage:FindFirstChild("System")
    local inv = sys and sys:FindFirstChild("Inv")
    return inv and inv:FindFirstChild("Inventory")
end

local function castleTicketTool()
    local bp, ch = getBackpack(), LP.Character
    return (bp and bp:FindFirstChild("Castle Ticket")) or (ch and ch:FindFirstChild("Castle Ticket"))
end

-- the NPC consumes the ticket Tool from the Backpack; take one out of storage if needed
local function ensureCastleTicket()
    if castleTicketTool() then return true end
    local data = LP:FindFirstChild("InvData")
    local stored = data and data:FindFirstChild("Castle Ticket")
    if not stored or (tonumber(stored.Value) or 0) < 1 then return false end
    local remote = castleInvRemote()
    if not remote then return false end
    pcall(function() remote:InvokeServer("Remove", "Castle Ticket", 1) end)
    local t = tick()
    repeat task.wait(0.2) until castleTicketTool() or tick() - t > 3
    return castleTicketTool() ~= nil
end

-- ---------- main map: click the NPC, stand in the gate ----------
local function castleStep()
    local root, char = getMyRoot(), LP.Character
    if not root or not char then return end

    local portal = Workspace:FindFirstChild("TowerRaidPart")
    if portal then
        -- the game flags InRaid when we are above the part's Y and within max(size)/2 horizontally
        local px, pz = portal.Position.X, portal.Position.Z
        local flat = Vector3.new(root.Position.X - px, 0, root.Position.Z - pz).Magnitude
        if flat > 20 then
            root.CFrame = CFrame.new(px - 8, math.max(portal.Position.Y + 4, root.Position.Y), pz)
        end
        root.AssemblyLinearVelocity = Vector3.zero
        castleStatus("In the gate - waiting for the ~20s teleport (InRaid=" .. tostring(char:GetAttribute("InRaid")) .. ")")
        return
    end

    -- no gate: summon at most ONE per session (an expired gate must not burn another ticket)
    if CASTLE.summoned then
        castleStatus("Gate expired / closed - no new ticket used. Toggle Auto Castle Raid OFF then ON to summon again.")
        return
    end
    if tick() - lastCastleOpen < 15 then return end
    local npcs = Workspace:FindFirstChild("NPC")
    local npc = npcs and npcs:FindFirstChild("TowerRaidSummon") -- overhead text "INF Castle" (NOT CastleShop)
    local cd = npc and npc:FindFirstChildWhichIsA("ClickDetector", true)
    if not cd then castleStatus("INF Castle NPC not found"); return end
    if not ensureCastleTicket() then castleStatus("No Castle Ticket (Backpack or storage)"); return end
    lastCastleOpen = tick()
    CASTLE.summoned = true
    root.CFrame = CFrame.new(npcPosition(npc) + Vector3.new(0, 3, 6))
    task.wait(0.6)
    pcall(fireclickdetector, cd)
    castleStatus("Clicked INF Castle - waiting for the gate...")
    local t = tick()
    repeat task.wait(0.25) until Workspace:FindFirstChild("TowerRaidPart") or tick() - t > 6
end

-- ---------- raid map: press Start, then farm every mob ----------
local RaidBridge
pcall(function()
    local mod = ReplicatedStorage:FindFirstChild("Modules")
    mod = mod and mod:FindFirstChild("BridgeNet2")
    if mod then RaidBridge = require(mod).ReferenceBridge("Raid") end
end)

function setRaidFarm(on)
    if raidFarmActive == on then return end
    raidFarmActive = on
    currentTarget = nil
end

local function pressRaidStart()
    if tick() - lastStartTry < 2 then return end
    lastStartTry = tick()
    startAttempt = startAttempt + 1
    if startAttempt % 2 == 1 and RaidBridge then
        -- same packet the game sends when you click "Click To Start": {1}
        pcall(function() RaidBridge:Fire({1}) end)
    else
        -- fallback: click the GUI button itself
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        local gui = pg and pg:FindFirstChild("Raid")
        local btn = gui and gui:FindFirstChild("Start")
        if btn and btn:IsA("GuiButton") and getconnections then
            for _, sig in ipairs({"MouseButton1Click", "Activated"}) do
                local ok, cs = pcall(getconnections, btn[sig])
                if ok and cs then
                    for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
                end
            end
        end
    end
end

-- game's "Auto Skip" button: ON state = AutoSkip.ON UIGradient.Enabled; click only while it is OFF
local skipTries, lastSkipClick = 0, 0
local function ensureAutoSkip()
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    local gui = pg and pg:FindFirstChild("Raid")
    local btn = gui and gui:FindFirstChild("AutoSkip")
    if not (btn and btn.Visible) then return end
    local on
    for _, c in ipairs(btn:GetChildren()) do
        if c.Name == "ON" and c:IsA("UIGradient") then on = c.Enabled end
    end
    if on ~= false then skipTries = 0; return end
    if skipTries >= 3 or tick() - lastSkipClick < 2 then return end
    skipTries, lastSkipClick = skipTries + 1, tick()
    if firesignal then
        pcall(firesignal, btn.MouseButton1Click)
    elseif getconnections then
        for _, c in ipairs(getconnections(btn.MouseButton1Click)) do pcall(function() c:Fire() end) end
    end
end

local function raidStep()
    local raid = Workspace:FindFirstChild("Raid")
    local started = raid and raid:GetAttribute("Started") == true
    local ended = raid and raid:GetAttribute("End") == true
    if ended then
        setRaidFarm(false)
        if not CASTLE.autoReplay then
            castleStatus("Raid ended (Auto Replay is OFF)")
            return
        end
        -- result board: PlayerGui.Raid.Replay, label "Requset" reads "Request : Castle Ticket (have/need)"
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        local gui = pg and pg:FindFirstChild("Raid")
        local replay = gui and gui:FindFirstChild("Replay")
        if not (replay and replay:IsA("GuiButton") and replay.Visible) then
            castleStatus("Raid ended - waiting for the Replay button...")
            return
        end
        local req = replay:FindFirstChild("Requset")
        local have, need = tostring(req and req.Text or ""):match("%((%d+)/(%d+)%)")
        if have and need and tonumber(have) < tonumber(need) then
            castleStatus("Out of tickets (" .. have .. "/" .. need .. ") - Auto Replay stopped")
            return
        end
        if tick() - CASTLE.lastReplay < 12 then
            castleStatus("Replay sent - waiting for the new raid... (tickets " .. tostring(have) .. "/" .. tostring(need) .. ")")
            return
        end
        CASTLE.lastReplay = tick()
        CASTLE.replayCount = CASTLE.replayCount + 1
        local sent = false
        if RaidBridge then
            -- same packet the Replay button sends: content {4}
            sent = pcall(function() RaidBridge:Fire({4}) end)
        end
        if not sent and getconnections then
            local ok, cs = pcall(getconnections, replay.MouseButton1Click)
            if ok and cs then
                for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
            end
        end
        castleStatus("Replay #" .. CASTLE.replayCount .. " sent (tickets " .. tostring(have) .. "/" .. tostring(need) .. ")")
        return
    end
    if not started then
        setRaidFarm(false)
        pressRaidStart()
        castleStatus("In the raid map - pressing Start...")
        return
    end
    setRaidFarm(true)
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    local waveLbl = pg and pg:FindFirstChild("Raid") and pg.Raid:FindFirstChild("Wave")
    castleStatus("Raiding " .. ((waveLbl and waveLbl:IsA("TextLabel")) and waveLbl.Text or ""))
end

task.spawn(function()
    while alive do
        task.wait(0.5)
        if not CASTLE.enabled and raidFarmActive then setRaidFarm(false) end
        if CASTLE.enabled then
            if game.PlaceId == CASTLE.RAID_PLACE then
                if CASTLE.autoSkip ~= false then pcall(ensureAutoSkip) end
                local ok, err = pcall(raidStep)
                if not ok then castleStatus("Raid error: " .. tostring(err)) end
            else
                CASTLE.enabled = false
                setRaidFarm(false)
            end
        end
    end
end)

end
do
-- ================= WEAPON CRAFT =================
-- Weapons are sold by the NPCs inside Workspace.NPC.Seller (one child per weapon). Each one shows
-- three labels: name, recipe ("50KG + 15 Shadow Essence + ...") and type. Clicking the NPC with
-- the items in your inventory/storage crafts it instantly (no GUI), so Craft = go to the NPC and click.
CRAFT = { list = {}, byLabel = {}, selected = nil, lastKey = "" }


local function normName(s)
    return (tostring(s):lower():gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function trimStr(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end

local itemNameMap -- normalized name -> real item name (ReplicatedStorage.Items)
local function getItemName(name)
    if not itemNameMap then
        itemNameMap = {}
        local items = ReplicatedStorage:FindFirstChild("Items")
        if items then
            for _, it in ipairs(items:GetChildren()) do itemNameMap[normName(it.Name)] = it.Name end
        end
    end
    return itemNameMap[normName(name)]
end

local function suffixMult(suf)
    if suf == "k" then return 1e3 elseif suf == "m" then return 1e6 elseif suf == "b" then return 1e9 end
    return 1
end

-- "50KG + 15 Shadow Essence + Kamish Dagger + \"Some\" Title"  ->  list of requirements
local function parseRecipe(recipe)
    local reqs = {}
    for token in (recipe .. "+"):gmatch("(.-)%+") do
        token = trimStr(token)
        if token ~= "" then
            local low = token:lower()
            local n, suf, tail = low:match("^([%d%.,]+)%s*([kmb]?)%s*g(e?m?s?)$")
            local n2, suf2 = low:match("^([%d%.,]+)%s*([kmb]?)%s*%$$")
            if token:find('"') or low:find("title") or low:find("race") then
                table.insert(reqs, { kind = "other", text = token })
            elseif n and (tail == "" or tail == "ems") then
                local amount = (tonumber((n:gsub(",", ""))) or 0) * suffixMult(suf)
                table.insert(reqs, { kind = "gems", need = amount, text = token })
            elseif n2 then
                local amount = (tonumber((n2:gsub(",", ""))) or 0) * suffixMult(suf2)
                table.insert(reqs, { kind = "beli", need = amount, text = token })
            else
                local count, name = token:match("^(%d+)%s*[xX]?%s*(.+)$")
                if not count then
                    local nm, c2 = token:match("^(.-)%s*[xX](%d+)$")
                    if nm and nm ~= "" then name, count = nm, c2 end
                end
                name = trimStr(name or token)
                count = tonumber(count) or 1
                local real = getItemName(name)
                if real then
                    table.insert(reqs, { kind = "item", item = real, need = count, text = token })
                else
                    table.insert(reqs, { kind = "other", text = token })
                end
            end
        end
    end
    return reqs
end

local function ownedCount(itemName)
    local total = 0
    local inv = LP:FindFirstChild("InvData")
    local v = inv and inv:FindFirstChild(itemName)
    if v and v:IsA("ValueBase") then total += tonumber(v.Value) or 0 end
    for _, c in ipairs({ getBackpack(), LP.Character }) do
        if c then
            for _, t in ipairs(c:GetChildren()) do
                if t:IsA("Tool") and t.Name == itemName then
                    total += tonumber(t:GetAttribute("Amount")) or 1
                end
            end
        end
    end
    return total
end

function dataValue(name)
    local d = LP:FindFirstChild("Data")
    local v = d and d:FindFirstChild(name)
    return (v and v:IsA("ValueBase") and tonumber(v.Value)) or 0
end

function fmtNum(n)
    if n >= 1e9 then return string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
    elseif n >= 1e4 then return string.format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end

-- returns lines (text), canCraft
local function evaluateWeapon(w)
    local lines, can = {}, true
    for _, r in ipairs(w.reqs) do
        local have, ok
        if r.kind == "item" then
            have = ownedCount(r.item); ok = have >= r.need
            table.insert(lines, string.format("%s %d x %s  (have %s)", ok and "[OK]" or "[X]", r.need, r.item, fmtNum(have)))
        elseif r.kind == "gems" or r.kind == "beli" then
            have = dataValue(r.kind == "gems" and "Gems" or "Beli"); ok = have >= r.need
            table.insert(lines, string.format("%s %s %s  (have %s)", ok and "[OK]" or "[X]", fmtNum(r.need),
                r.kind == "gems" and "Gems" or "Beli", fmtNum(have)))
        else
            ok = true
            table.insert(lines, "[?] " .. r.text .. "  (not checked)")
        end
        if not ok then can = false end
    end
    if #w.reqs == 0 then table.insert(lines, "(recipe text not found on this NPC)") end
    return lines, can
end

local TYPE_WORDS = { melee = true, sword = true, special = true, accessory = true, ["devil fruit"] = true }

local function scanSellers()
    local npcs = Workspace:FindFirstChild("NPC")
    local root = npcs and npcs:FindFirstChild("Seller")
    local skill = ReplicatedStorage:FindFirstChild("Skill")
    local list = {}
    if not root then return list end
    local children = root:GetChildren()
    if #children == 0 then children = { root } end
    for _, npc in ipairs(children) do
        local cd = npc:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then
            local texts = {}
            for _, d in ipairs(npc:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text ~= "" then table.insert(texts, d.Text) end
            end
            local name, recipe, wtype
            for _, t in ipairs(texts) do
                local low = trimStr(t):lower()
                if not name and ((skill and skill:FindFirstChild(trimStr(t))) or getItemName(t)) then name = trimStr(t) end
                if not recipe and (t:find("+", 1, true) or low:match("^[%d%.,]+%s*[kmb]?%s*[g%$]")) then recipe = t end
                if not wtype and TYPE_WORDS[low] then wtype = trimStr(t) end
            end
            name = name or npc.Name
            table.insert(list, {
                name = name, npc = npc, cd = cd, type = wtype or "?",
                recipeText = recipe or "", reqs = parseRecipe(recipe or ""),
                label = string.format("%s [%s]", name, wtype or "?"),
            })
        end
    end
    table.sort(list, function(a, b) return a.label < b.label end)
    return list
end

function refreshCraftList()
    local list = scanSellers()
    local labels = {}
    CRAFT.byLabel = {}
    for _, w in ipairs(list) do
        table.insert(labels, w.label)
        CRAFT.byLabel[w.label] = w
    end
    CRAFT.list = list
    local k = table.concat(labels, "|")
    if k ~= CRAFT.lastKey then
        CRAFT.lastKey = k
        if craftDropdown then
            pcall(function() craftDropdown:Refresh(#labels > 0 and labels or {"(no sellers loaded)"}) end)
        end
    end
end

function updateCraftPara()
    if not craftPara then return end
    local w = CRAFT.selected and CRAFT.byLabel[CRAFT.selected]
    if not w then
        pcall(function()
            craftPara:SetTitle("Recipe")
            craftPara:SetContent("Pick a weapon on the left.")
        end)
        return
    end
    local lines, can = evaluateWeapon(w)
    pcall(function()
        craftPara:SetTitle(w.name .. (can and "  - ready to craft" or "  - missing items"))
        craftPara:SetContent(table.concat(lines, "\n"))
    end)
end

function craftSelected()
    local w = CRAFT.selected and CRAFT.byLabel[CRAFT.selected]
    if not w then return false, "Pick a weapon first." end
    if not (w.cd and w.cd.Parent) then return false, "That seller NPC is not loaded here." end
    local _, can = evaluateWeapon(w)
    if not can then return false, "Missing required items." end
    local root = getMyRoot()
    if not root then return false, "Character not ready." end
    local part = w.cd.Parent
    local target = part:IsA("BasePart") and part.Position or npcPosition(w.npc)
    local back = root.CFrame
    root.CFrame = CFrame.new(target + Vector3.new(0, 3, 6))
    task.wait(0.6)
    pcall(fireclickdetector, w.cd) -- one click = the seller crafts it from your items
    task.wait(1)
    root.CFrame = back
    return true, "Clicked " .. w.name .. " seller."
end

end
do
-- ================= BUILD UI (MarvenRiz) =================
alive = true
conns = {}
--  Auto Skills status paragraph
--  nearest islands paragraph
MySaveManager = Library.SaveManager

Window = Library:CreateWindow({
    Title = "NeoHub",
	Subtitle = "",
	Map = "Rock Fruit",
	ConfigName = "RockFruit",
	Key = Enum.KeyCode.RightControl, -- default key; changing it in Settings > Other is saved and takes priority
})

local function unload()
    if not alive then return end
    if SB and SB.stopAutoSummon then pcall(SB.stopAutoSummon) end -- don't leave the game's Auto Summon running
    alive = false
    CONFIG.Enabled = false
    CONFIG.AutoFarm = false
    CONFIG.AutoBoss = false
    CONFIG.AutoRoll = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(clearAllESP)
    pcall(clearIslandESP)
    if vfxConn then pcall(function() vfxConn:Disconnect() end); vfxConn = nil end
    pcall(function() bindCamShake(false) end)
    local sg = Window.MainFrame and Window.MainFrame:FindFirstAncestorOfClass("ScreenGui")
    if sg then pcall(function() sg:Destroy() end) end
end
do
    local sg = Window.MainFrame and Window.MainFrame:FindFirstAncestorOfClass("ScreenGui")
    if sg then table.insert(conns, sg.Destroying:Connect(unload)) end
end

IN_RAID_MAP = game.PlaceId == CASTLE.RAID_PLACE -- raid map: only Auto Castle Raid, Setting, Config
tabMain    = Window:CreateTab("Main", true, false)
tabSetting = Window:CreateTab("Setting", false, false)
tabOther   = Window:CreateTab("Other", false, false)
tabCfg     = Window:CreateTab("Config", false, false)

-- ---------- UI helpers: only ONE of the three Auto Boss features may be on ----------
BOSSAUTO = {} -- key -> { title, tog (UI toggle), isOn(), off() }
function setTog(t, v)
    if t == nil then return end
    pcall(function() t.Set(v) end) -- library elements expose Set as a plain function (same as the dropdown)
end
-- fallback adapter: works even if the loaded UI lib does not return the toggle object
function CONFIG.togRef(title, tog)
    if tog then return tog end
    return { Set = function(v) local e = Window.ConfigElements and Window.ConfigElements[title]; if e then e.Set(v) end end }
end
-- guard: while one of the 6 boss toggles is ON, the others can not be switched ON
CONFIG.bossReverting = {}
function CONFIG.bossGuard(key, v)
    if not v and CONFIG.bossReverting[key] then CONFIG.bossReverting[key] = nil; return true end -- revert callback: ignore
    if v then
        for k2, m2 in pairs(BOSSAUTO) do
            if k2 ~= key and m2.isOn() then
                CONFIG.bossReverting[key] = true
                task.defer(function() if BOSSAUTO[key] then setTog(BOSSAUTO[key].tog, false) end end)
                return true
            end
        end
    end
    return false
end
-- while one Auto Boss is ON, the other toggles are locked (can not be switched ON)
function bossRefreshLocks()
    for key, m in pairs(BOSSAUTO) do
        local lock = false
        for k2, m2 in pairs(BOSSAUTO) do
            if k2 ~= key and m2.isOn() then lock = true end
        end
        if m.tog and m.tog.SetDisabled then pcall(m.tog.SetDisabled, lock) end
    end
end

end
do
-- ===================== MAIN =====================
-- Page: Farm (Auto Farm + mob selection)

labelToMob = {}
refreshingDropdown = false

local function updateTargetLabel()
    targetPara:SetTitle("Target: " .. (CONFIG.TargetMobName or "(none)"))
    targetPara:SetContent(CONFIG.TargetMobName
        and "Auto Farm teleports to the nearest mob with this name."
        or "Pick a mob from the list on the right.")
end

if not IN_RAID_MAP then
    local page = tabMain:CreatePage("Farm")
    ITEM.page = page
    local s1 = page:CreateSection("🌾 Auto Farm", "Left")
    local s2 = page:CreateSection("🎯 Select Mob", "Right")

    s1:Toggle({Title = "Auto Farm", Id = "FARM_ENABLED", Value = false, Callback = function(v)
        CONFIG.AutoFarm = v
        if not v then currentTarget = nil; bossLocked = false; farmEngaged = false end
    end})
    targetPara = s1:Paragraph({Title = "Target: (none)", Content = "Pick a mob from the list on the right."})
    farmStatusCallback = function(m) targetPara:SetContent(m) end

    mobPara = s2:Paragraph({Title = "Scanning...", Content = "Wait 1-2 seconds."})
    mobDropdown = s2:Dropdown({Title = "Target Mob", Options = {}, Multi = false, Callback = function(selected)
        if refreshingDropdown then return end -- ignore callbacks caused by list refresh
        local realName = selected and labelToMob[selected]
        if not realName then return end
        setTargetMobName(realName)
        updateTargetLabel()
        Library:Notify({
            Title = "Target selected",
            Description = "Auto Farm will attack: " .. tostring(realName),
            Duration = 3,
        })
    end})
end

-- Page: Boss (ordered multi-selection + Auto Boss)
if not IN_RAID_MAP then
    local page = tabMain:CreatePage("Boss")
    local s1 = page:CreateSection("👑 Boss Selection", "Left")
    local s2 = page:CreateSection("📊 Status", "Right")

    s1:Dropdown({Title = "Select bosses", Options = {"Speed", "Doraemon", "Rune User1", "Rune User2", "Rune User3", "Key Man", "Beast Warriors", "Cloud Pirate", "Akaza", "Itachi", "Clover Man", "Vergil", "Spaceship"}, Multi = true, Value = {}, Callback = function(selected)
        if type(selected) ~= "table" then return end
        local copy = {}
        for _, name in ipairs(selected) do
            if name == "Speed" or name == "Doraemon" or name == "Rune User1" or name == "Rune User2" or name == "Rune User3" or name == "Key Man" or name == "Beast Warriors" or name == "Cloud Pirate" or name == "Akaza" or name == "Itachi" or name == "Clover Man" or name == "Vergil" or name == "Spaceship" then table.insert(copy, name) end
        end
        CONFIG.BossNames = copy
        currentTarget = nil
        lastBossSelection = ""
        lastBossName = nil
    end})

    s1:Toggle({Title = "Auto Boss", Id = "BOSS_ENABLED", Value = false, Callback = function(v)
        CONFIG.AutoBoss = v
        currentTarget = nil
        if v then
            lastBossSelection = ""
            lastBossName = nil
        else
            bossLocked = false
            farmEngaged = false
        end
    end})
    -- ===== ONE merged section: pick the boss to auto-summon, ONE toggle, ONE status =====
    -- The six separate features (VON / SB list / Giorno / WoU / Homelander / Gyutaro) keep their own loops;
    -- this UI only decides which ONE of them is running.
    local sM = page:CreateSection("👹 Auto Boss Summon", "Left")
    local BOSS_CHOICES = {
        { label = "Von Joestar",  key = "VON" },
        { label = "Giorno",       key = "GI" },
        { label = "WoU",          key = "WOU" },
        { label = "Homelander",   key = "HL" },
        { label = "Gyutaro",      key = "GYU" },
        { label = "Luffy (Gear5)", key = "LU" },
        { label = "Crimson + Ragna", key = "DUO" },
        { label = "Godzilla",     key = "GZ" },
        { label = "Flashy Flash", key = "SB", sb = "Flashy Flash" },
        { label = "Sukuna",       key = "SB", sb = "Sukuna" },
        { label = "Aizen",        key = "SB", sb = "Aizen" },
        { label = "Kokushibo",    key = "SB", sb = "Kokushibo" },
        { label = "Sung Jinwoo",  key = "SB", sb = "Sung Jinwoo" },
        { label = "Okarun",       key = "SB", sb = "Okarun" },
        { label = "Modulo Yuji",  key = "SB", sb = "Modulo Yuji" },
        { label = "Jotaro",       key = "SB", sb = "Jotaro" },
    }
    local BOSS_BY_LABEL, BOSS_LABELS = {}, {}
    for _, c in ipairs(BOSS_CHOICES) do BOSS_BY_LABEL[c.label] = c; table.insert(BOSS_LABELS, c.label) end

    -- start / stop of each feature (same state resets the six old toggles did)
    local function genericImpl(M, extra)
        local function reset()
            M.gen = M.gen + 1 -- invalidate any sequence already in progress
            M.busy = false; M.state = "idle"; M.tries = 0; M.cooldownUntil = 0; M.farmMob = nil; M.lastMsg = nil
            if extra then extra() end
            bossLocked = false; currentTarget = nil; farmEngaged = false
        end
        return {
            on = function() M.enabled = true; reset() end,
            off = function() M.enabled = false; reset() end,
        }
    end
    local BOSS_IMPL = {
        VON = {
            on = function()
                VON.enabled = true; STORE.skip["Von Soul"] = true -- Auto Store must never put the Von Soul back
                VON.gen = VON.gen + 1
                VON.busy = false; VON.state = "idle"; VON.tries = 0; VON.cooldownUntil = 0; VON.farmJester = false; VON.lastIslandTp = 0; VON.lastMsg = nil
                bossLocked = false; currentTarget = nil; farmEngaged = false
            end,
            off = function()
                VON.enabled = false; STORE.skip["Von Soul"] = nil
                VON.gen = VON.gen + 1
                VON.busy = false; VON.state = "idle"; VON.tries = 0; VON.cooldownUntil = 0; VON.farmJester = false; VON.lastMsg = nil
                bossLocked = false; currentTarget = nil; farmEngaged = false
            end,
        },
        SB = (function()
            local g = genericImpl(SB)
            local off = g.off
            g.off = function()
                off()
                if SB.stopAutoSummon then SB.stopAutoSummon() end -- also stop the game's own Auto Summon
            end
            return g
        end)(),
        GI = genericImpl(GI),
        WOU = genericImpl(WOU, function() WOU.lastFire = 0 end),
        HL = genericImpl(HL),
        GYU = genericImpl(GYU, function() GYU.lastFire = 0 end),
        DUO = genericImpl(DUO, function() DUO.reset() end),
        GZ = genericImpl(GZ, function() GZ.reset() end),
        LU = {
            on = function()
                LU.enabled = true; STORE.skip["Sun"] = true; STORE.skip["Cloud"] = true -- Auto Store must not put them back
                LU.gen += 1; LU.busy = false; LU.state = "idle"; LU.tries = 0; LU.cooldownUntil = 0; LU.lastMsg = nil
                bossLocked = false; currentTarget = nil; farmEngaged = false
            end,
            off = function()
                LU.enabled = false; STORE.skip["Sun"] = nil; STORE.skip["Cloud"] = nil
                LU.gen += 1; LU.busy = false; LU.state = "idle"; LU.tries = 0; LU.cooldownUntil = 0; LU.lastMsg = nil
                if LU.cpOff then LU.cpOff() end
                bossLocked = false; currentTarget = nil; farmEngaged = false
            end,
        },
    }

    local bossSumPara
    local bossSumOn = false
    local bossChoice = BOSS_BY_LABEL["Jotaro"]
    local activeKey = nil
    local function stopActive()
        if not activeKey then return false end
        local k = activeKey
        activeKey = nil
        BOSS_IMPL[k].off()
        return true
    end
    local function startChoice()
        stopActive() -- only ONE feature may run at a time
        if bossChoice.sb then SB.selected = bossChoice.sb end
        activeKey = bossChoice.key
        BOSS_IMPL[bossChoice.key].on()
    end

    sM:Dropdown({Title = "Select boss", Options = BOSS_LABELS, Multi = false, Value = "Jotaro", Callback = function(v)
        local name = type(v) == "table" and v[1] or v
        local c = type(name) == "string" and BOSS_BY_LABEL[name] or nil
        if not c then return end
        local changed = c ~= bossChoice
        bossChoice = c
        if c.sb then SB.selected = c.sb end
        if changed and bossSumOn then
            startChoice() -- switched while running: stop the old boss feature, start the new one
        end
    end})
    local bossTog = sM:Toggle({Title = "Auto Boss Summon", Id = "BOSSSUM_ENABLED", Value = false, Callback = function(v)
        bossSumOn = v and true or false
        if v then
            startChoice()
        else
            if stopActive() and bossSumPara then pcall(function() bossSumPara:SetContent("OFF") end) end
            bossLocked = false; currentTarget = nil; farmEngaged = false
        end
    end})
    bossTog = CONFIG.togRef("Auto Boss Summon", bossTog)
    bossSumPara = sM:Paragraph({Title = "Status", Content = "OFF"})
    local function bossSetStatus(m) pcall(function() bossSumPara:SetContent(m) end) end
    VON.setStatus = function(m) VON.status = m; bossSetStatus(m) end
    SB.setStatus, GI.setStatus, WOU.setStatus, HL.setStatus, GYU.setStatus = bossSetStatus, bossSetStatus, bossSetStatus, bossSetStatus, bossSetStatus

    DUO.setStatus, GZ.setStatus, LU.setStatus = bossSetStatus, bossSetStatus, bossSetStatus
    -- used by the safety stops inside the features (BOSSAUTO.X.off(); setTog(BOSSAUTO.X.tog, false))
    local function bossAutoEntry(key, title, M)
        BOSSAUTO[key] = { title = title, tog = bossTog, isOn = function() return M.enabled end, off = function()
            if activeKey == key then activeKey = nil end
            BOSS_IMPL[key].off()
            bossSumOn = false
        end }
    end
    bossAutoEntry("VON", "Auto VON JOESTAR", VON)
    bossAutoEntry("SB", "Auto Boss Summon", SB)
    bossAutoEntry("GI", "Auto Boss Giorno", GI)
    bossAutoEntry("WOU", "Auto Boss WoU", WOU)
    bossAutoEntry("HL", "Auto Boss Homelander", HL)
    bossAutoEntry("GYU", "Auto Boss Gyutaro", GYU)
    bossAutoEntry("DUO", "Auto Crimson + Ragna", DUO)
    bossAutoEntry("GZ", "Auto Godzilla", GZ)
    bossAutoEntry("LU", "Auto Boss Luffy (Gear5)", LU)
    BOSSAUTO.LU.on = function() BOSS_IMPL.LU.on() end -- used by Auto Rank
    BOSSAUTO.SB.on = function(boss) SB.selected = boss; BOSS_IMPL.SB.on() end -- used by Auto Rank
    local BOSS_LIST = {"Speed", "Doraemon", "Rune User1", "Rune User2", "Rune User3", "Key Man", "Beast Warriors", "Cloud Pirate", "Akaza", "Itachi", "Clover Man", "Vergil", "Spaceship"}
    local bossStatusPara = s2:Paragraph({Title = "Boss spawn", Content = "Scanning..."})
    local BOSS_PREVIEW = 5 -- number of bosses shown while collapsed
    local bossLines, showAllBoss = {}, false
    local function renderBossLines()
        if #bossLines == 0 then return end
        local last = showAllBoss and #bossLines or math.min(BOSS_PREVIEW, #bossLines)
        local text = table.concat(bossLines, "\n", 1, last)
        if last < #bossLines then text = text .. "\n... +" .. (#bossLines - last) .. " more" end
        bossStatusPara:SetContent(text)
    end
    local bossBtn = Instance.new("ImageButton")
    bossBtn.AnchorPoint, bossBtn.Position = Vector2.new(1, 0), UDim2.new(1, -8, 0, 4)
    bossBtn.Size, bossBtn.BackgroundTransparency = UDim2.fromOffset(18, 18), 1
    bossBtn.Image, bossBtn.Rotation = "rbxassetid://10709791523", 180 -- chevron, points down while collapsed
    bossBtn.Parent = bossStatusPara.Frame
    bossBtn.Activated:Connect(function()
        showAllBoss = not showAllBoss
        bossBtn.Rotation = showAllBoss and 0 or 180
        renderBossLines()
    end)
    local BOSS_SET, lastSeen = {}, {}
    for _, name in ipairs(BOSS_LIST) do BOSS_SET[name] = true end
    task.spawn(function()
        while alive do
            task.wait(1)
            local now = tick()
            local aliveNow, deadNow = {}, {}
            local root = getMobsRoot()
            if root then
                for _, m in ipairs(root:GetDescendants()) do
                    if m:IsA("Model") and BOSS_SET[m.Name] and not Players:GetPlayerFromCharacter(m) then
                        local hum = m:FindFirstChildOfClass("Humanoid")
                        if hum then
                            if hum.Health > 0 then aliveNow[m.Name] = true else deadNow[m.Name] = true end
                        elseif m:FindFirstChildWhichIsA("BasePart", true) then
                            aliveNow[m.Name] = true -- boss without Humanoid (e.g. Spaceship)
                        end
                    end
                end
            end
            for name in pairs(aliveNow) do lastSeen[name] = now end
            for name in pairs(deadNow) do if not aliveNow[name] then lastSeen[name] = nil end end
            local lines, n = {}, 0
            for _, name in ipairs(BOSS_LIST) do
                -- 4s grace: model streaming in/out must not make a boss blink on/off
                local on = lastSeen[name] ~= nil and (now - lastSeen[name]) < 4
                if on then n += 1 end
                table.insert(lines, name .. ": " .. (on and "✅" or "❌"))
            end
            pcall(function()
                bossStatusPara:SetTitle(string.format("Boss spawn: %d/%d", n, #BOSS_LIST))
                bossLines = lines
                renderBossLines()
            end)
        end
    end)
end

-- Page: Auto ALL Raid (only in the raid map)
-- ---------- Raid mob control: gather + corpse cleanup ----------
do
    local mobs, parts = {}, setmetatable({}, { __mode = "k" })
    local lastScan = 0

    -- remove corpses (client side) so they do not pile up and lag the game
    local dying = setmetatable({}, { __mode = "k" })
    local function removeCorpse(m)
        if dying[m] then return end
        dying[m] = true
        task.delay(1, function() -- give the death time to reach the server first
            local hum = m.Parent and m:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then
                pcall(m.Destroy, m)
            else
                dying[m] = nil
            end
        end)
    end

    local function scan()
        lastScan, mobs = tick(), {}
        local npc = Workspace:FindFirstChild("NPC")
        local roots = { getMobsRoot(), Workspace:FindFirstChild("Raid") }
        if not roots[1] and not roots[2] then roots[1] = Workspace end
        for _, root in pairs(roots) do
            for _, m in ipairs(root:GetDescendants()) do
                if m:IsA("Model") and m.Name ~= "Base" and isMobModel(m)
                    and not Players:GetPlayerFromCharacter(m) and not (npc and m:IsDescendantOf(npc)) then
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health <= 0 then
                        removeCorpse(m)
                    elseif isAliveModel(m) and getMobPart(m) then
                        mobs[#mobs + 1] = m
                    end
                end
            end
        end
    end

    local function step()
        if not raidFarmActive then
            return
        end
        if tick() - lastScan > 0.2 then scan() end
        if sethiddenproperty then pcall(sethiddenproperty, LP, "SimulationRadius", 1e9) end

        -- gather every mob on the current target
        local target = currentTarget and isAliveModel(currentTarget) and getMobPart(currentTarget)
        if not target then return end
        local spot = target.Position
        for _, m in ipairs(mobs) do
            local part = m ~= currentTarget and m.Parent and getMobPart(m)
            local owned = true
            if part and isnetworkowner then
                local ok, res = pcall(isnetworkowner, part)
                if ok then owned = res end
            end
            if part and owned and isAliveModel(m) then
                local list = parts[m]
                if not list then
                    list = {}
                    for _, d in ipairs(m:GetDescendants()) do
                        if d:IsA("BasePart") then list[#list + 1] = d end
                    end
                    parts[m] = list
                end
                for _, d in ipairs(list) do d.CanCollide = false end
                part.CFrame = CFrame.new(spot)
                part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
            end
        end
    end
    table.insert(conns, RunService.Heartbeat:Connect(function() pcall(step) end))
end

-- ---------- Auto Open Raid Gate (normal map) ----------
if not IN_RAID_MAP then
    local GATES = { -- from the recorded log
        ["Raid"] = { item = "Raid Ticket", part = "RaidPath", spot = Vector3.new(208.5, 18.6, 495.9), prompt = true },
        ["Halloween"] = { item = "Halloween Ticket", part = "HalloweenRaidPart", spot = Vector3.new(176.5, 14.2, -1117.4), npc = "HalloweenRaidSummon" },
        ["Castle"] = { item = "Castle Ticket", part = "TowerRaidPart", spot = Vector3.new(-3608, 13.9, 1201.4), npc = "TowerRaidSummon" },
        ["Rush"] = { item = "Rush Ticket", part = "BossRushPart", npc = "BossRushNPC" },
    }
    local GATE = { enabled = false, selected = "Raid", fails = 0, gen = 0, lockUntil = 0 }
    local LOCK_SEC = 90 -- after the gate opened / ticket used: wait for the game to teleport us, never open a second one
    pcall(function() LP.OnTeleport:Connect(function() GATE.lockUntil = math.huge end) end)
    local para
    local function status(m) if para and m ~= GATE.msg then GATE.msg = m; para:SetContent(m) end end

    local function findTool(name)
        local char, bp = LP.Character, getBackpack()
        return (char and char:FindFirstChild(name)) or (bp and bp:FindFirstChild(name))
    end

    local function busy()
        return CONFIG.AutoFarm or CONFIG.AutoBoss or VON.enabled or SB.enabled or GI.enabled or LU.enabled or WOU.enabled
            or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled or GR.enabled
    end

    local function step()
        local g, gen = GATES[GATE.selected], GATE.gen
        local root, char = getMyRoot(), LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (g and root and hum and hum.Health > 0) then return end
        if busy() then status("Turn off Auto Farm / Auto Boss first"); return end

        -- gate already open: stand in it until the game teleports us
        local gate = Workspace:FindFirstChild(g.part)
        if gate then
            GATE.lockUntil = os.clock() + LOCK_SEC
            GATE.fails = 0
            holdCFrame = nil
            if (root.Position - gate.Position).Magnitude > 5 then root.CFrame = CFrame.new(gate.Position + Vector3.new(0, 3, 0)) end
            if firetouchinterest then pcall(firetouchinterest, root, gate, 0) end
            status("Gate open - waiting to enter the raid")
            return
        end

        if os.clock() < GATE.lockUntil then status("Gate used - waiting for the teleport (no new ticket)"); return end

        local tool = findTool(g.item)
        if not tool then
            if itemCount(g.item) < 1 then status("Out of " .. g.item); return end
            local remote = getInvRemote()
            if not remote then status("Inventory remote not found"); return end
            invokeTimeout(remote, 5, "Remove", g.item, 1)
            task.wait(1)
            tool = findTool(g.item)
            if not tool then GATE.fails += 1; status("Could not take out " .. g.item); return end
        end
        if not GATE.enabled or gen ~= GATE.gen then return end

        holdCFrame = nil
        if g.spot then root.CFrame = CFrame.new(g.spot) end
        task.wait(1)
        if not GATE.enabled or gen ~= GATE.gen or Workspace:FindFirstChild(g.part) then return end
        hum:EquipTool(tool)
        task.wait(0.5)
        if g.npc then -- Castle/Halloween/Rush: opened by clicking the summon NPC
            local folder = Workspace:FindFirstChild("NPC")
            local npc = folder and folder:FindFirstChild(g.npc)
            local cd = npc and npc:FindFirstChildWhichIsA("ClickDetector", true)
            if not (cd and fireclickdetector) then GATE.fails += 1; status("Summon NPC not available"); return end
            root.CFrame = CFrame.new(npcPosition(npc) + Vector3.new(0, 3, 6))
            task.wait(0.6)
            if not GATE.enabled or gen ~= GATE.gen then return end
            fireclickdetector(cd)
        elseif g.prompt then
            local npc = Workspace:FindFirstChild("NPC")
            local summon = npc and npc:FindFirstChild("RaidSummon")
            local prompt = summon and summon:FindFirstChildWhichIsA("ProximityPrompt", true)
            if not (prompt and fireproximityprompt) then status("Summon Raid prompt not available"); return end
            fireproximityprompt(prompt)
        else
            tool:Activate()
        end
        status("Opening " .. GATE.selected .. " gate...")
        local t = os.clock()
        while GATE.enabled and gen == GATE.gen and os.clock() - t < 8 do
            if Workspace:FindFirstChild(g.part) then return end
            if not findTool(g.item) then -- ticket consumed: the game is sending us in
                GATE.lockUntil = os.clock() + LOCK_SEC
                status("Ticket used - waiting for the teleport")
                return
            end
            task.wait(0.2)
        end
        GATE.fails += 1
        status("Gate did not appear (" .. GATE.fails .. "/3)")
    end

    task.spawn(function()
        while alive do
            task.wait(0.5)
            if GATE.enabled then
                if GATE.fails >= 3 then
                    status("Stopped after 3 failures - toggle off/on to retry")
                else
                    local ok, err = pcall(step)
                    if not ok then GATE.fails += 1; status("Error: " .. tostring(err)) end
                end
            end
        end
    end)

    local page = tabMain:CreatePage("Raid Gate")
    local s1 = page:CreateSection("⚔️ Auto Open Raid Gate", "Left")
    local s2 = page:CreateSection("📊 Status", "Right")
    s1:Dropdown({Title = "Gate", Options = {"Raid", "Halloween", "Castle", "Rush"}, Value = "Raid", Callback = function(v)
        if type(v) == "table" then v = v[1] end
        if GATES[v] then GATE.selected, GATE.fails, GATE.gen = v, 0, GATE.gen + 1 end
    end})
    s1:Toggle({Title = "Auto Open Gate", Id = "GATE_ENABLED", Value = false, Callback = function(v)
        GATE.enabled, GATE.fails, GATE.gen, GATE.lockUntil = v, 0, GATE.gen + 1, 0
        if v then -- keep Auto Store from putting the tickets back
            for _, g in pairs(GATES) do STORE.skip[g.item] = true end
        end
        status(v and "ON" or "OFF")
    end})
    para = s2:Paragraph({Title = "Raid Gate", Content = "OFF"})
    CONFIG.openRaid = function(on, kind) -- used by Auto Rank
        kind = (kind and GATES[kind]) and kind or "Raid"
        GATE.selected, GATE.enabled, GATE.fails, GATE.gen, GATE.lockUntil = kind, on, 0, GATE.gen + 1, 0
        if on then STORE.skip[GATES[kind].item] = true end
    end
end

if IN_RAID_MAP then
    local page = tabMain:CreatePage("Auto ALL Raid")
    local s1 = page:CreateSection("⚔️ Auto ALL Raid", "Left")
    local s2 = page:CreateSection("📊 Status", "Right")
    local raidTog = s1:Toggle({Title = "Auto ALL Raid", Id = "CASTLE_ENABLED", Value = false, Callback = function(v)
        CASTLE.enabled = v
        if not v then setRaidFarm(false) end
        if v then STORE.skip["Castle Ticket"] = true end -- preserve tickets for Auto Replay
        castleStatus(v and "ON - Auto Start / Farm / Replay" or "OFF")
    end})
    s1:Toggle({Title = "Auto Replay (until out of tickets)", Id = "CASTLE_REPLAY", Value = true, Callback = function(v)
        CASTLE.autoReplay = v
    end})
    s1:Toggle({Title = "Auto Skip Wave", Id = "CASTLE_AUTOSKIP", Value = true, Callback = function(v)
        CASTLE.autoSkip = v
    end})
    castlePara = s2:Paragraph({Title = "Auto ALL Raid", Content = "OFF"})
    CONFIG.raidOn = function(on) -- used by Auto Rank
        CASTLE.enabled = on
        if not on then setRaidFarm(false) end
        setTog(CONFIG.togRef("Auto ALL Raid", raidTog), on)
    end
end

end
do
-- ===================== SETTING =====================
-- Single page with every setting: ESP, Skills, Farm
do
    local pCombat = tabSetting:CreatePage("Combat")
    local pEsp    = tabSetting:CreatePage("ESP")
    local pMenu   = tabSetting:CreatePage("Interface")
    local page = pCombat
    -- creation order = display order
    local sWeapon = page:CreateSection("🗡️ Weapons (max " .. MAX_WEAPONS .. ")", "Left")
    local sSkill = page:CreateSection("⚔️ Auto Skills (every selected weapon)", "Left")
    local sFarm  = pCombat:CreateSection("📍 Farm Position", "Left")
    local sESP   = pEsp:CreateSection("👁️ ESP", "Left")
    local sIslandESP = pEsp:CreateSection("🏝️ Island ESP", "Left")
    local sMenu  = pMenu:CreateSection("🖥️ Menu & Graphics", "Left")
    sMenu:Dropdown({Title = "Language", Desc = "EN / VI / TH", NoConfig = true, Options = Library.I18N.langs, Value = Library.I18N.name(), Callback = function(v)
        Library.I18N.set(v)
    end})
    sMenu:Dropdown({Title = "Layout", Desc = "Farm, Boss and Raid Gate pages", NoConfig = true, Options = Window.Layouts, Value = Window.GetLayout(), Callback = function(v)
        Window.SetLayout(v)
    end})
    if Window.SetMenuSize then
        sMenu:Dropdown({Title = "Menu Size", Desc = "Small / Medium / Large", NoConfig = true, Options = Window.MenuSizes, Value = Window.GetMenuSize(), Callback = function(v)
            Window.SetMenuSize(v)
        end})
    end

    -- ESP
    sESP:Toggle({Title = "Enable ESP", Id = "ESP_ENABLED", Value = CONFIG.Enabled, Callback = function(v)
        CONFIG.Enabled = v
        if not v then clearAllESP() end
    end})
    sESP:Toggle({Title = "Highlight (outline)", Id = "ESP_HIGHLIGHT", Value = CONFIG.ShowHighlight, Callback = function(v)
        CONFIG.ShowHighlight = v
        clearAllESP(); scanAndApply()
    end})
    sESP:Toggle({Title = "Billboard (HP + name)", Id = "ESP_BILLBOARD", Value = CONFIG.ShowBillboard, Callback = function(v)
        CONFIG.ShowBillboard = v
        clearAllESP(); scanAndApply()
    end})
    sESP:Slider({Title = "Scan Range", Min = 50, Max = 10000, Value = 2000, Callback = function(v)
        CONFIG.MaxDistance = v
    end})
    sESP:ColorPicker({Title = "Highlight Color", Value = CONFIG.HighlightColor, Callback = function(c)
        CONFIG.HighlightColor = c
        clearAllESP(); scanAndApply()
    end})
	sMenu:Toggle({Title = "Disable VFX", Desc = "Disable VFX, Disable Screen Shake", Id = "DISABLE_VFX", Value = false, Callback = function(v)
        CONFIG.DisableVFX = v
        applyVFXFilter()
    end})
    sMenu:Toggle({Title = "Ultra Low VFX (max FPS)", Desc = "Strongest: shadows, bloom/blur, materials, textures, water, fog. For weak devices", Id = "ULTRA_VFX", Value = false, Callback = function(v)
        CONFIG.UltraVFX = v
        applyVFXFilter()
    end})
    sMenu:Toggle({Title = "Map Culling (keep current area only)", Desc = "Hides far map pieces, restores them automatically when an Auto feature teleports you. Terrain is not affected", Id = "MAP_CULL", Value = false, Callback = function(v)
        if MAPCULL and MAPCULL.set then MAPCULL.set(v) end
    end})
    sMenu:Slider({Title = "Map Keep Radius (studs)", Desc = "Smaller = more FPS, larger = safer", Min = 300, Max = 3000, Value = 900, Callback = function(v)
        if MAPCULL then MAPCULL.radius = v end
    end})
    sIslandESP:Toggle({Title = "Island ESP", Id = "ISLAND_ESP", Value = false, Callback = function(v)
        CONFIG.IslandESP = v
        if v then buildIslandESP() else clearIslandESP() end
    end})
    sIslandESP:ColorPicker({Title = "Island Color", Value = CONFIG.IslandColor, Callback = function(c)
        CONFIG.IslandColor = c
    end})

    -- Weapons (weapon lock: only MAX_WEAPONS can be selected)
    -- Dropdown entries are "Name [Type]" labels; CONFIG.WeaponNames always keeps the plain Tool names.
    local initLabels, labelMap = CONFIG.WT.labels()
    CONFIG.WT.map = labelMap
    weaponDropdown = sWeapon:Dropdown({Title = "Weapons (select up to " .. MAX_WEAPONS .. ")", Options = initLabels, Multi = true, Value = {}, Max = MAX_WEAPONS, OnMax = function()
        Library:Notify({Title = "Weapon lock", Description = "Only " .. MAX_WEAPONS .. " weapons allowed. Deselect one to pick another.", Duration = 3})
    end, Callback = function(sel)
        if refreshingWeapons then return end
        -- the library passes the same table every time, so edit it in place
        if type(sel) ~= "table" then return end
        local map = CONFIG.WT.map or {}
        local known = {}
        for _, n in ipairs(listWeaponNames()) do known[n] = true end
        local dropped = false
        for i = #sel, 1, -1 do
            local nm = map[sel[i]]
            if not (nm and known[nm]) then table.remove(sel, i); dropped = true end
        end
        if dropped then
            Library:Notify({Title = "Weapons", Description = "Removed weapons you no longer have.", Duration = 3})
            task.defer(function()
                if weaponDropdown then pcall(weaponDropdown.Set, sel) end
            end)
        end
        if #sel > MAX_WEAPONS then
            -- Weapon lock: reject the newest pick, then re-sync the dropdown UI.
            while #sel > MAX_WEAPONS do table.remove(sel) end
            Library:Notify({
                Title = "Weapon lock",
                Description = "Only " .. MAX_WEAPONS .. " weapons allowed. Deselect one to pick another.",
                Duration = 3,
            })
            task.defer(function()
                -- NOTE: call with a dot, Set takes the selection directly (no self argument)
                if weaponDropdown then pcall(weaponDropdown.Set, sel) end
            end)
            return
        end
        local copy = {}
        for _, l in ipairs(sel) do table.insert(copy, map[l]) end
        CONFIG.WeaponNames = copy
    end})

    -- Scan tool: resolves the type of every weapon from all sources and prints/copies a report
    local scanPara = sWeapon:Paragraph({Title = "Weapon type scan", Content = "Press Scan to detect weapon types."})
    sWeapon:Button({Title = "Scan weapon types", Desc = "Detect every weapon's type (Skill folder, seller NPCs, Tools). Report is printed + copied.", Callback = function()
        local ok, report, total, unk = pcall(CONFIG.WT.scan)
        if not ok then
            pcall(function() scanPara:SetContent("Scan error: " .. tostring(report)) end)
            return
        end
        local shown = report
        if #shown > 1500 then shown = shown:sub(1, 1500) .. "\n... (full report in console / clipboard)" end
        pcall(function() scanPara:SetContent(shown) end)
        Library:Notify({Title = "Weapon scan", Description = total .. " weapons, " .. unk .. " unknown type.", Duration = 4})
        CONFIG.WT.dirty = true -- refresh dropdown labels on the next tick
    end})

    -- Skills (cast while Auto Farm or Auto Boss has a live target)
    for _, name in ipairs({"Z", "X", "C", "V"}) do
        local sk = CONFIG.Skills[name]
        sSkill:Toggle({Title = "Auto Skills " .. name, Id = "SKILL" .. name, Value = false, Callback = function(v)
            sk.enabled = v
        end})
    end

    sSkill:Toggle({Title = "Auto Transform", Desc = "Autu Transform: Von Joestar(F), Alucard(F), Gohan Beast(V), Gear5(Z), Gyutaro(F), Boros(Z).", Id = "AUTO_TRANSFORM", Value = false, Callback = function(v)
        CONFIG.AutoTransform = v
    end})

    skillDbg = sSkill:Paragraph({Title = "Skill status", Content = "Waiting: Auto Farm / Auto Boss is OFF"})

    -- Farm (attack position, applied to Auto Farm)
    sFarm:Dropdown({Title = "Attack Position", Options = {"Above", "Below", "Behind", "Front"}, Multi = false, Value = "Above", Callback = function(v)
        CONFIG.FarmPosition = v
    end})
    sFarm:Slider({Title = "Follow Distance (studs)", Min = 0, Max = 30, Value = 6, Callback = function(v)
        CONFIG.FarmDistance = v
    end})
end

end
do
-- ===================== OTHER =====================
do
    local page = tabOther:CreatePage("Island & Store")
    local sStore = page:CreateSection("📦 Auto Store", "Right")

    if not IN_RAID_MAP then
        local sIsland = page:CreateSection("🏝️ Island", "Left")
        islandPara = sIsland:Paragraph({Title = "Nearest islands", Content = "Turn on Island ESP to see them."})
        tpDropdown = sIsland:Dropdown({Title = "Teleport to Island", Options = getIslandNames(), Multi = false, Callback = function(v)
            if type(v) == "table" then v = v[1] end
            selectedIsland = v
        end})
        sIsland:Button({Title = "Teleport", Callback = function()
            local ok = teleportToIsland(selectedIsland)
            Library:Notify({
                Title = ok and "Teleported" or "Teleport failed",
                Description = ok and tostring(selectedIsland) or "Select an island first.",
                Duration = 3,
            })
        end})
    end

    sStore:Toggle({Title = "Auto Store Items", Id = "AUTO_STORE", Value = false, Callback = function(v)
        STORE.enabled = v
    end})
end

if not IN_RAID_MAP then
    local page = tabOther:CreatePage("Random")

    local s1 = page:CreateSection("🎰 Auto Random Chance", "Left")
    local s2 = page:CreateSection("📊 Status", "Right")
    s1:Toggle({Title = "Auto Random Chance", Id = "ROLL_ENABLED", Value = false, Callback = function(v)
        CONFIG.AutoRoll = v
    end})
    s1:Dropdown({Title = "Amount per roll", Options = {"x5", "x1"}, Multi = false, Value = "x5", Callback = function(v)
        CONFIG.RollAmount = (v == "x1") and 1 or 5
    end})
    rollPara = s2:Paragraph({Title = "Auto Random Chance", Content = "No rolls yet."})

    local s3 = page:CreateSection("🎲 Auto Random Stats", "Left")
    local s4 = page:CreateSection("📊 Stats Status", "Right")
    local arsPara
    local arsTog
    arsTog = s3:Toggle({Title = "Auto Random Stats", Id = "ARS_ENABLED", Value = false, Callback = function(v)
        ARS.enabled = v
        if v then
            ARS.lastMsg = nil
            arsStatus("ON")
        else
            arsStatus("OFF")
        end
    end})
    ARS.tog = arsTog
    s3:Dropdown({Title = "Stats (multi-select)", Options = {"Luck", "Melee", "Health", "Weapon", "Special"}, Multi = true, Value = {"Luck"}, Callback = function(sel)
        if type(sel) ~= "table" then return end
        local copy = {}
        for _, n in ipairs(sel) do
            if STATS[n] then table.insert(copy, n) end
        end
        CONFIG.StatsTargets = copy
    end})
    s3:Dropdown({Title = "Target rank", Options = {"F", "E", "D", "C", "B", "A", "S", "SS", "SSS"}, Multi = false, Value = "S", Callback = function(v)
        local n = type(v) == "table" and v[1] or v
        if type(n) == "string" and RANK_ORDER[n] then CONFIG.StatsGoalRank = n end
    end})
	s3:Toggle({Title = "Use Gems when out of Stats Keys", Id = "ARS_USE_GEMS", Value = false, Callback = function(v)
        CONFIG.StatsUseGems = v
    end})
    arsPara = s4:Paragraph({Title = "Auto Random Stats", Content = "OFF"})
    local keyPara = s4:Paragraph({Title = "Stats Key: ...", Content = "Reading..."})
    task.spawn(function()
        while alive do
            task.wait(1)
            local n = arsKeyCount()
            pcall(function()
                keyPara:SetTitle("Stats Key")
                keyPara:SetContent("Remaining: " .. tostring(n) .. " | Gems: " .. fmtNum(dataValue("Gems")))
            end)
        end
    end)
    ARS.statusCb = function(m) pcall(function() arsPara:SetContent(m) end) end
end

-- Page: Auto Fishing (walk to the "Fishing" ProximityPrompt and hold it)
if not IN_RAID_MAP then
    local FISH = { enabled = false, teleport = true, shaking = false, active = false, lastCancel = 0, cast = 3, cache = nil, cacheAt = 0 }
    local fishPara
    local function fishStatus(m) if fishPara then pcall(function() fishPara:SetContent(m) end) end end

    local function isFishPrompt(p)
        if not p:IsA("ProximityPrompt") then return false end
        return (p.ActionText:lower():find("fish", 1, true) or p.ObjectText:lower():find("fish", 1, true)) ~= nil
    end
    local function promptPart(p)
        local a = p.Parent
        if a and a:IsA("Attachment") then return a.WorldPosition end
        if a and a:IsA("BasePart") then return a.Position end
        local bp = a and a:FindFirstChildWhichIsA("BasePart", true)
        return bp and bp.Position
    end
    local function findFishPrompt(root)
        if not FISH.cache or tick() - FISH.cacheAt > 3 or not FISH.cache.Parent then
            FISH.cache = nil; FISH.cacheAt = tick()
            local best, bd = nil, math.huge
            for _, d in ipairs(Workspace:GetDescendants()) do
                if isFishPrompt(d) and d.Enabled then
                    local pos = promptPart(d)
                    local dist = pos and (pos - root.Position).Magnitude
                    if dist and dist < bd then best, bd = d, dist end
                end
            end
            FISH.cache = best
        end
        return FISH.cache
    end
    -- leave the fishing state: the game keeps the character in it until "Cancel" (same as pressing jump)
    local function cancelFishing()
        local ev = ReplicatedStorage:FindFirstChild("FishingEvent")
        if ev then pcall(function() ev:FireServer("Cancel") end) end
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function() hum.Jump = true; hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
        FISH.active = false
        FISH.lastCancel = tick()
    end
    local function holdPrompt(p)
        FISH.active = true
        local t = (p.HoldDuration or 0) + 0.25
        if not pcall(function() p:InputHoldBegin() end) and fireproximityprompt then
            pcall(fireproximityprompt, p)
        end
        task.wait(t)
        pcall(function() p:InputHoldEnd() end)
    end

    task.spawn(function()
        while alive do
            task.wait(0.3)
            -- boss / mob farm has priority: fishing only runs while no target is engaged
            local busy = farmEngaged or bossLocked or VON.busy or SB.busy or GI.busy or LU.busy or WOU.busy or HL.busy or GYU.busy
            CONFIG.FishCtl = FISH.enabled and not busy
            -- a boss / farm target is engaged (or Auto Fishing was switched off) while still fishing: cancel so skills work
            if (busy or not FISH.enabled) and tick() - FISH.lastCancel > 1
                and (FISH.active or (FISH.gui and FISH.gui())) then
                cancelFishing()
            end
            if not FISH.enabled or FISH.shaking then continue end
            if busy then fishStatus("Paused: boss / farm target active."); continue end
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = getMyRoot()
            if not (hum and hrp) or hum.Health <= 0 then continue end
            local p = findFishPrompt(hrp)
            if not p then fishStatus("No 'Fishing' prompt found."); continue end
            local pos = promptPart(p)
            if not pos then continue end
            local range = math.max((p.MaxActivationDistance or 10) - 3, 3)
            if (hrp.Position - pos).Magnitude > range then
                if not FISH.teleport then fishStatus("Too far - walk closer."); continue end
                hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
                fishStatus("Moved to the fishing spot.")
                task.wait(0.4)
            end
            if p.Enabled and p.Parent then
                fishStatus("Fishing...")
                holdPrompt(p)
                task.wait(FISH.cast)
            end
        end
    end)

    -- Auto click: whenever "Click Anywhere to shake your rod" or "Click Anywhere!" is visible, click; wait while neither is shown
    local GuiService = game:GetService("GuiService")
    local function findClickGui()
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not pg then return nil end
        for _, d in ipairs(pg:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text:lower():find("click anywhere", 1, true) then
                local o, vis = d, true
                while o and o ~= pg do
                    if (o:IsA("GuiObject") and not o.Visible) or (o:IsA("ScreenGui") and not o.Enabled) then vis = false; break end
                    o = o.Parent
                end
                if vis then return d end
            end
        end
    end
    local function safeClickPoint()
        local vp = Workspace.CurrentCamera.ViewportSize
        local hub = Window.MainFrame
        local hp, hs
        if hub and hub.Visible then hp, hs = hub.AbsolutePosition, hub.AbsoluteSize end
        for _, f in ipairs({{0.5, 0.5}, {0.85, 0.5}, {0.15, 0.5}, {0.5, 0.25}, {0.5, 0.8}}) do
            local x, y = vp.X * f[1], vp.Y * f[2]
            if not hp or x < hp.X - 20 or x > hp.X + hs.X + 20 or y < hp.Y - 20 or y > hp.Y + hs.Y + 20 then
                return x, y
            end
        end
        return vp.X * 0.9, vp.Y * 0.9
    end
    FISH.gui = findClickGui
    local lastSeen = 0
    task.spawn(function()
        while alive do
            task.wait(0.15)
            if not (FISH.enabled and CONFIG.FishCtl) then FISH.shaking = false; continue end
            local g = findClickGui()
            if not g then
                FISH.shaking = tick() - lastSeen < 5 -- short grace so the cast prompt is not re-held mid-transition
                continue
            end
            lastSeen = tick()
            FISH.active = true
            FISH.shaking = true
            fishStatus("Clicking: " .. g.Text)
            local ev = ReplicatedStorage:FindFirstChild("FishingEvent")
            if ev then
                pcall(function() ev:FireServer("Click") end)
            else
                fishStatus("FishingEvent remote not found.")
            end
        end
    end)

    local page = tabOther:CreatePage("Fishing")
    local fl = page:CreateSection("🎣 Auto Fishing", "Left")
    local fr = page:CreateSection("📊 Status", "Right")
    fl:Toggle({Title = "Auto Fishing", Id = "FISH_ENABLED", Value = false, Callback = function(v)
        FISH.enabled = v
        if not v then CONFIG.FishCtl = false; fishStatus("OFF") end
    end})
    fl:Toggle({Title = "Auto walk to fishing spot", Id = "FISH_TP", Value = true, Callback = function(v)
        FISH.teleport = v
    end})
    fishPara = fr:Paragraph({Title = "Auto Fishing", Content = "OFF"})
end

-- Page: Weapon Craft (main map only: the seller NPCs are not in the raid map)
if not IN_RAID_MAP then
    local page = tabOther:CreatePage("Weapon Craft")
    local sLeft  = page:CreateSection("🗡️ Weapons", "Left")
    local sRight = page:CreateSection("📜 Recipe", "Right")

    refreshCraftList()
    local firstOptions = {}
    for _, w in ipairs(CRAFT.list) do table.insert(firstOptions, w.label) end
    if #firstOptions == 0 then firstOptions = {"(no sellers loaded)"} end

    craftDropdown = sLeft:Dropdown({Title = "Weapon", Options = firstOptions, Multi = false, Callback = function(v)
        if type(v) == "table" then v = v[1] end
        CRAFT.selected = v
        updateCraftPara()
    end})
    sLeft:Button({Title = "Craft x1", Callback = function()
        local ok, msg = craftSelected()
        Library:Notify({Title = ok and "Craft" or "Cannot craft", Description = msg, Duration = 3})
        updateCraftPara()
    end})
    craftPara = sRight:Paragraph({Title = "Recipe", Content = "Pick a weapon on the left."})

    -- Auto Grimoires (lives in this page: Other -> Weapon Craft)
    local sGR = page:CreateSection("📖 Grimoires", "Left")
    local GR_NAMES = {"Water Grimoire", "Wind Grimoire", "Fire Grimoire", "Diamond Grimoire", "Dark Grimoire", "Lightning Grimoire", "Yuno Grimoire", "Asta Grimoire"}
    local grPara, grToggle
    GR.setStatus = function(m) pcall(function() grPara:SetContent(m) end) end
    GR.describe = function()
        local r = GR.recipes and GR.recipes[GR.selected]
        if not r then return "" end
        local t = {}
        for _, m in ipairs(r) do table.insert(t, "x" .. m[2] .. " " .. m[1]) end
        return table.concat(t, ", ")
    end
    -- the toggle can not be greyed out by the UI library, so it is switched straight back off
    GR.turnOff = function() setTog(grToggle, false) end
    sGR:Dropdown({Title = "Grimoire", Options = GR_NAMES, Multi = false, Value = "Wind Grimoire", Callback = function(v)
        local name = type(v) == "table" and v[1] or v
        if type(name) == "string" and name ~= "" then
            GR.selected = name; GR.farmMob = nil
            if GR.owned and GR.owned(name) == true then
                GR.setStatus("You already have " .. name .. " - Auto is blocked")
            else
                GR.setStatus((GR.describe() ~= "" and ("Needs: " .. GR.describe()) or name))
            end
        end
    end})
    grToggle = sGR:Toggle({Title = "Auto Grimoire (craft, farm missing orbs)", Id = "GRIMOIRE_AUTO", Value = false, Callback = function(v)
        if v then
            local own = GR.owned and GR.owned(GR.selected)
            if own ~= false then -- crafted already (true) or cannot be read (nil): never allow it
                GR.enabled = false; GR.farmMob = nil
                local msg = own == true and ("You already own " .. GR.selected)
                    or ("Cannot check whether " .. GR.selected .. " is crafted")
                GR.setStatus(msg)
                Library:Notify({Title = "Auto Grimoire", Description = msg, Duration = 4})
                task.defer(GR.turnOff)
                return
            end
        end
        GR.enabled = v; GR.farmMob = nil
        if not v then currentTarget = nil; farmEngaged = false end
    end})
    grPara = sGR:Paragraph({Title = "Grimoire status", Content = "OFF"})
    pcall(function() -- one-time diagnostic: which functions does this UI library give a toggle?
        if type(grToggle) == "table" then
            local k = {}
            for key in pairs(grToggle) do table.insert(k, tostring(key)) end
            table.sort(k)
            print("[Toggle API] " .. table.concat(k, ", "))
        else
            print("[Toggle API] toggle object type: " .. typeof(grToggle))
        end
    end)
end

end
do
-- ===================== CONFIG =====================
if MySaveManager then
    pcall(function()
        MySaveManager:SetFolder("MarvenRiz_JoodPiece")
        MySaveManager:BuildConfigTab(tabCfg)
    end)
    task.spawn(function()
        task.wait(1)
        pcall(function() MySaveManager:LoadAutoloadConfig() end)
    end)
end

end
do
-- ================= MOB LIST SCANNER =================
local lastDropdownList = {}
task.spawn(function()
    while alive and task.wait(1) do
        if not CONFIG.Enabled or not mobPara then continue end
        local root = getMobsRoot()
        if not root then continue end
        local myRoot = getMyRoot()
        local myPos = myRoot and myRoot.Position or Vector3.zero
        local groups = {}
        for _, island in ipairs(root:GetChildren()) do
            if island:IsA("Folder") then
                for _, mob in ipairs(island:GetChildren()) do
                    if isMobModel(mob) then
                        local mp = getMobPart(mob)
                        if mp then
                            local d = (mp.Position - myPos).Magnitude
                            if d <= CONFIG.MaxDistance then
                                local hum = mob:FindFirstChildOfClass("Humanoid")
                                if hum and hum.Health > 0 then
                                    local key = island.Name .. "|" .. mob.Name
                                    local g = groups[key]
                                    if not g then
                                        g = { name = mob.Name, island = island.Name, count = 0 }
                                        groups[key] = g
                                    end
                                    g.count = g.count + 1
                                end
                            end
                        end
                    end
                end
            end
        end

        local items = {}
        for _, g in pairs(groups) do table.insert(items, g) end
        table.sort(items, function(a, b)
            if a.island ~= b.island then return a.island < b.island end
            return a.name < b.name
        end)

        -- Stable labels (no distance/count) so the selection is not reset on refresh
        local values, total = {}, 0
        local newMap = {}
        for _, it in ipairs(items) do
            local label = string.format("%s [%s]", it.name, it.island)
            table.insert(values, label)
            newMap[label] = it.name
            total = total + it.count
        end
        labelToMob = newMap

        local listChanged = (#values ~= #lastDropdownList)
        if not listChanged then
            for i = 1, #values do
                if values[i] ~= lastDropdownList[i] then listChanged = true; break end
            end
        end
        if listChanged then
            lastDropdownList = values
            refreshingDropdown = true
            pcall(function() mobDropdown:Refresh(#values > 0 and values or {"(no mobs)"}) end)
            refreshingDropdown = false
        end

        mobPara:SetTitle(string.format("Showing: %d groups / %d mobs", #items, total))
    end
end)

end
do
-- ================= ISLAND ESP UPDATE =================
task.spawn(function()
    while alive and task.wait(0.25) do
        if not CONFIG.IslandESP then continue end
        if next(islandESP) == nil or not islandFolder or not islandFolder.Parent then
            pcall(buildIslandESP) -- retry until island data is available
        end
        local root = getMyRoot()
        if not root then continue end
        local here = LP.Character and LP.Character:GetAttribute("Island")
        local arr = {}
        for name, d in pairs(islandESP) do
            local dist = math.floor((d.pos - root.Position).Magnitude)
            local isHere = (name == here)
            d.label.Text = string.format("%s%s\n%dm", name, isHere and " (you are here)" or "", dist)
            d.label.TextColor3 = isHere and Color3.fromRGB(90, 255, 120) or CONFIG.IslandColor
            table.insert(arr, { name = name, dist = dist })
        end
        table.sort(arr, function(a, b) return a.dist < b.dist end)
        local lines = {}
        for i = 1, math.min(6, #arr) do
            lines[i] = string.format("%d. %s - %dm", i, arr[i].name, arr[i].dist)
        end
        if islandPara then
            pcall(function()
                islandPara:SetTitle("Current: " .. tostring(here or "?"))
                islandPara:SetContent(#lines > 0 and table.concat(lines, "\n") or "No islands found.")
            end)
        end
    end
end)

end
do
-- ================= WEAPON CRAFT REFRESH =================
task.spawn(function()
    while alive and task.wait(2) do
        if craftDropdown then
            pcall(refreshCraftList)
            pcall(updateCraftPara)
        end
    end
end)

end
do
-- ================= AUTO VON JOESTAR =================
-- State machine: idle -> (take 1 Von Soul, stand at NPC, click ONCE) -> pending -> fighting -> idle
-- Never re-summons while the boss is alive or a summon is pending; failed summons retry max 3 times.
local function vonStatus(m) if VON.setStatus and m ~= VON.lastMsg then VON.lastMsg = m; VON.setStatus(m) end end

local function vonSoulTool()
    local bp, ch = getBackpack(), LP.Character
    return (bp and bp:FindFirstChild("Von Soul")) or (ch and ch:FindFirstChild("Von Soul"))
end
function soulAmount(t) return t and (tonumber(t:GetAttribute("Amount")) or 1) or 0 end

local function ensureVonSoul()
    if vonSoulTool() then return true end
    local data = LP:FindFirstChild("InvData")
    local stored = data and data:FindFirstChild("Von Soul")
    if not stored or (tonumber(stored.Value) or 0) < 1 then return false end
    local remote = getInvRemote()
    if not remote then return false end
    invokeTimeout(remote, 2, "Remove", "Von Soul", 1) -- exactly 1
    local t = tick()
    repeat task.wait(0.1) until vonSoulTool() or tick() - t > 2
    return vonSoulTool() ~= nil
end

local function findSummonNpc()
    local npcs = Workspace:FindFirstChild("NPC")
    if not npcs then return nil end
    local function clickable(o) return o:FindFirstChildWhichIsA("ClickDetector", true) or o:FindFirstChildWhichIsA("ProximityPrompt", true) end
    local exact = npcs:FindFirstChild("SUMMON VON JOESTAR")
    if exact and clickable(exact) then return exact end
    for _, npc in ipairs(npcs:GetChildren()) do
        if npc.Name:upper():find("VON", 1, true) and clickable(npc) then return npc end
        for _, d in ipairs(npc:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextBox")) and d.Text:upper():find("SUMMON VON JOESTAR", 1, true) and clickable(npc) then
                return npc
            end
        end
    end
end

-- Event-based detection: a boss that spawns and dies in under a second can never be missed by polling,
-- so every spawn / death is counted the moment Roblox reports it.
local function vonWatch(model)
    if VON.watched[model] then return end
    VON.watched[model] = true
    VON.spawnSeq = VON.spawnSeq + 1
    local h = model:FindFirstChildOfClass("Humanoid")
    if h then h.Died:Connect(function() VON.deathSeq = VON.deathSeq + 1 end) end
    model.AncestryChanged:Connect(function(_, parent)
        if not parent then VON.deathSeq = VON.deathSeq + 1 end
    end)
end
local function vonConsider(o)
    local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
    if not (m and m:IsA("Model")) then return end
    local n = m.Name:lower()
    if n:find("joestar", 1, true) and not n:find("summon", 1, true) then vonWatch(m) end
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if VON.enabled then pcall(vonConsider, o) end
end))

local function vonHasSoul()
    if vonSoulTool() then return true end
    local data = LP:FindFirstChild("InvData")
    local stored = data and data:FindFirstChild("Von Soul")
    return stored ~= nil and (tonumber(stored.Value) or 0) >= 1
end

local function vonStep(gen)
    local function cur() return VON.enabled and VON.gen == gen end
    local boss = VON.find()
    if boss then
        VON.farmJester = false
        VON.state = "fighting"; VON.tries = 0
        vonStatus("Fighting " .. boss.Name)
        return
    end
    if VON.state == "fighting" then -- boss is gone (killed)
        VON.state = "idle"; VON.cooldownUntil = tick() + 0.3
        vonStatus("Boss defeated - next round")
        return
    end
    if VON.state == "pending" then
        if VON.spawnSeq > VON.spawnAtClick then -- it spawned and is already dead (killed in <1s): go on at once
            VON.state = "idle"; VON.cooldownUntil = tick() + 0.2
            vonStatus("Boss killed instantly - next round")
            return
        end
        local left = 15 - (tick() - VON.pendingAt) -- the boss spawns right after the click: do not wait long
        if left > 0 then vonStatus(string.format("Summoned - waiting for the boss (%ds)", left)); return end
        VON.state = "idle"; VON.cooldownUntil = tick() + 0.5
        vonStatus("Boss did not appear - retrying")
        return
    end
    -- the whole feature (summon NPC, Jester) works on April Island: go there first (also right after switching ON)
    local isl = LP.Character and LP.Character:GetAttribute("Island")
    if type(isl) == "string" and isl ~= "April Island" and tick() - VON.lastIslandTp > 5 then
        VON.lastIslandTp = tick()
        vonStatus("Going to April Island...")
        goToIsland("April Island")
        return
    end

    -- no Von Soul left: farm Jester until one drops (then stop at once and summon)
    if not vonHasSoul() then
        VON.farmJester = true
        vonStatus("No Von Soul - farming Jester")
        return
    end
    VON.farmJester = false
    if tick() < (VON.cooldownUntil or 0) then return end
    if VON.tries >= 3 then
        vonStatus("Summon failed 3 times - pausing 10s")
        VON.tries = 0; VON.cooldownUntil = tick() + 10
        return
    end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not getMyRoot() or not hum or hum.Health <= 0 then return end

    VON.busy = true -- pauses Auto Farm / Auto Boss so nothing pulls the character away from the NPC
    local ok, err = pcall(function()
        if not vonSoulTool() then
            vonStatus("Taking 1 Von Soul...")
            if not ensureVonSoul() then
                vonStatus("No Von Soul (Backpack or storage)"); VON.cooldownUntil = tick() + 3; return
            end
        end
        local npc = findSummonNpc()
        if not npc then vonStatus('NPC "SUMMON VON JOESTAR" not found'); VON.cooldownUntil = tick() + 3; return end
        local npcPos = npcPosition(npc)
        local spot = CFrame.new(npcPos + Vector3.new(0, 3, 6))
        local function hold()
            local r = getMyRoot()
            if not r then return false end
            if (r.Position - npcPos).Magnitude > 12 then
                r.CFrame = spot -- snapped back by the server/another script: put it back
            end
            r.AssemblyLinearVelocity = Vector3.zero
            return (r.Position - npcPos).Magnitude <= 12
        end

        -- 1) get to the NPC and stay there stably (0.5s in range) BEFORE clicking
        vonStatus("Going to the summon NPC...")
        local stable, t0 = 0, tick()
        while cur() and tick() - t0 < 4 and stable < 3 do
            if hold() then stable += 1 else stable = 0 end
            task.wait(0.1)
        end
        if not cur() then return end
        if stable < 3 then
            VON.tries += 1; VON.cooldownUntil = tick() + 1
            vonStatus("Could not stay at the NPC - retry " .. VON.tries .. "/3")
            return
        end

        -- 2) ONE click, then keep the position while checking that the Von Soul was consumed
        local before = soulAmount(vonSoulTool())
        VON.spawnAtClick = VON.spawnSeq
        local cd = npc:FindFirstChildWhichIsA("ClickDetector", true)
        local pp = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
        if cd then pcall(fireclickdetector, cd) elseif pp then pcall(fireproximityprompt, pp) end
        vonStatus("Clicked the NPC - checking...")
        local consumed, t1 = false, tick()
        while cur() and tick() - t1 < 3 do
            hold()
            if soulAmount(vonSoulTool()) < before or VON.spawnSeq > VON.spawnAtClick or VON.find() then consumed = true; break end
            task.wait(0.1)
        end
        if not cur() then return end
        if consumed then
            VON.state = "pending"; VON.pendingAt = tick(); VON.tries = 0
        else
            VON.tries += 1; VON.cooldownUntil = tick() + 1.5
            vonStatus("Summon not registered - retry " .. VON.tries .. "/3")
        end
    end)
    if VON.gen == gen then VON.busy = false end
    if not ok then vonStatus("Error: " .. tostring(err)); VON.cooldownUntil = tick() + 2 end
end

function VON.run(gen)
    VON.beat = tick()
    while alive and VON.enabled and VON.gen == gen do
        task.wait(0.15)
        VON.beat = tick()
        local ok, err = pcall(vonStep, gen)
        if not ok then
            if VON.gen == gen then VON.busy = false end
            vonStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

-- supervisor: starts one run per toggle (also when a saved config switches it on at load) and restarts a
-- run that stopped responding for 15s (e.g. an abandoned yield), so it can never stay frozen.
task.spawn(function()
    while alive do
        task.wait(0.3)
        if VON.enabled then
            if VON.runGen ~= VON.gen then
                VON.runGen = VON.gen
                task.spawn(VON.run, VON.gen)
            elseif tick() - VON.beat > 15 then
                VON.gen = VON.gen + 1; VON.busy = false; VON.state = "idle"; VON.tries = 0
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)

end
do
-- ================= AUTO BOSS SUMMON (NPC "SummonBoss") =================
-- idle -> System.Summon:FireServer(boss, SB_SUMMON_FLAG) (one packet, no GUI, no TP, no click)
--      -> pending -> fighting -> idle. Nothing is taken out of storage.
local SB_SUMMON_FLAG = true -- 2nd argument of the packet, exactly as the game sends it (change to false if it never summons)
local SB_STOP_FLAG = false -- 2nd argument that switches the game's own "Auto Summon" OFF again (same remote, flag = false)

-- The packet Summon:FireServer(boss, true) also switches ON the game's server-side Auto Summon for that boss, so just
-- stopping this script's loop is not enough: the game keeps summoning. Whenever the toggle goes OFF (or the boss
-- changes / another Auto Boss takes over / the hub unloads) we send the matching "off" packet once.
function SB.stopAutoSummon()
    local boss = SB.sentBoss
    if not boss then return end -- we never sent a summon packet, so there is no game-side Auto Summon to turn off
    SB.sentBoss = nil
    pcall(function()
        local sys = ReplicatedStorage:FindFirstChild("System")
        local remote = sys and sys:FindFirstChild("Summon")
        if remote then remote:FireServer(boss, SB_STOP_FLAG) end
    end)
end

local function sbStatus(m) if SB.setStatus and m ~= SB.lastMsg then SB.lastMsg = m; SB.setStatus(m) end end

local function sbWatch(model)
    if SB.watched == nil then SB.watched = setmetatable({}, { __mode = "k" }) end
    if SB.watched[model] then return end
    SB.watched[model] = true
    SB.spawnSeq = SB.spawnSeq + 1 -- counted the moment it appears, even if it dies in <1s
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if not SB.enabled then return end
    pcall(function()
        local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
        if not (m and m:IsA("Model")) then return end
        local n, want = m.Name:lower(), tostring(SB.selected or ""):lower()
        if want ~= "" and n:find(want, 1, true) and not n:find("summon", 1, true) then sbWatch(m) end
    end)
end))

-- Items a boss needs. Missing items -> go to the island and farm the mob that drops them.
local SB_REQ = {
    ["Jotaro"] = { item = "Time Orb", amount = 3, island = "Event Island", mob = "DIO Guard" },
}

function itemCount(name)
    local n = 0
    local holders = { getBackpack(), LP.Character }
    for _, h in ipairs(holders) do
        for _, t in ipairs(h and h:GetChildren() or {}) do
            if t:IsA("Tool") and t.Name == name then n += soulAmount(t) end
        end
    end
    local data = LP:FindFirstChild("InvData") -- storage (nothing needs to be taken out)
    local st = data and data:FindFirstChild(name)
    if st then n += tonumber(st.Value) or 0 end
    return n
end

-- NPC lookup by keywords (name OR any text shown on the NPC), never by one fixed name, because the game renames
-- NPCs. In the NPC scan log the Giorno / Gold Experience Requiem NPC is "GERSummon" (the player has a "GER" script).
local SB_NPC_KEYS = {}
local sbNpcCache = {}
local function sbFindNpc(boss)
    local npcs = Workspace:FindFirstChild("NPC")
    if not npcs then return nil end
    local cached = sbNpcCache[boss]
    if cached and cached.Parent then return cached end
    local keys = SB_NPC_KEYS[boss] or { "summonboss" }
    local function clickable(o) return o:FindFirstChildWhichIsA("ClickDetector", true) or o:FindFirstChildWhichIsA("ProximityPrompt", true) end
    for _, key in ipairs(keys) do -- earlier keys are the more specific ones
        for _, npc in ipairs(npcs:GetChildren()) do
            local hit = npc.Name:lower():find(key, 1, true) ~= nil
            if not hit then
                for _, d in ipairs(npc:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text:lower():find(key, 1, true) then hit = true; break end
                end
            end
            if hit and clickable(npc) then sbNpcCache[boss] = npc; return npc end
        end
    end
    return nil
end

-- ---------- Jotaro: drag him onto the DIO Guard farm spot ----------
local function sbPin()
    if not SB.enabled or SB.selected ~= "Jotaro" or raidFarmActive or SB.busy then return end
    if sethiddenproperty then pcall(sethiddenproperty, LP, "SimulationRadius", 1e9) end
    local farm = currentTarget and currentTarget.Name == SB.farmMob and getMobPart(currentTarget)
    if farm then SB.spot = farm.Position end
    local m = SB.dragged
    local part = m and isAliveModel(m) and getMobPart(m)
    if not part or SB.direct or SB.fight then return end
    local me = getMyRoot()
    if not me then return end
    if isnetworkowner then
        local ok, own = pcall(isnetworkowner, part)
        if ok and own == false then return end
    end
    local hum = m:FindFirstChildOfClass("Humanoid")
    hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
    part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    -- on the farm spot while we stand near it, otherwise carried next to us (keeps ownership)
    local goal = me.Position + me.CFrame.LookVector * 6
    if SB.spot and (SB.spot - me.Position).Magnitude < 25 then goal = SB.spot end
    part.CFrame = CFrame.new(goal)
    for _, d in ipairs(m:GetDescendants()) do
        if d:IsA("BasePart") then d.CanCollide = false end
    end
end
table.insert(conns, RunService.Heartbeat:Connect(function() pcall(sbPin) end))
table.insert(conns, RunService.Stepped:Connect(function() pcall(sbPin) end))

-- farm Time Orb and damage Jotaro at the same time
local function sbDuo(boss, req)
    if SB.dragged ~= boss then
        SB.dragged, SB.direct, SB.hp, SB.hpAt, SB.since = boss, false, nil, tick(), tick()
    end
    SB.farmMob = req.mob
    local part, hum = getMobPart(boss), boss:FindFirstChildOfClass("Humanoid")
    local mobAlive, root = false, getMobsRoot()
    for _, o in ipairs(root and root:GetDescendants() or {}) do
        if o.Name == req.mob and o:IsA("Model") and isAliveModel(o) then mobAlive = true; break end
    end
    local farming = currentTarget and currentTarget.Name == req.mob
    local own
    if isnetworkowner and part then
        local ok, res = pcall(isnetworkowner, part)
        if ok then own = res end
    end
    if hum then
        if not SB.hp or hum.Health < SB.hp or not (farming or SB.direct) then SB.hpAt = tick() end
        SB.hp = hum.Health
    end
    -- cannot drag (not ours) or no damage for 6s: go to him, then try dragging again
    if not SB.direct then
        if (farming and own == false and tick() - SB.since > 2) or tick() - SB.hpAt > 6 then
            SB.direct, SB.since = true, tick()
        end
    else
        -- stand on him until the client owns him for 0.7s, then carry him away
        if own ~= true then SB.ownedAt = nil else SB.ownedAt = SB.ownedAt or tick() end
        if (SB.ownedAt and tick() - SB.ownedAt > 0.7) or (own == nil and tick() - SB.since > 4) then
            SB.direct, SB.since, SB.hpAt, SB.ownedAt = false, tick(), tick(), nil
        end
    end
    SB.fight = (SB.direct or not mobAlive) and boss or nil
    local isl = LP.Character and LP.Character:GetAttribute("Island")
    if not SB.fight and type(isl) == "string" and isl ~= req.island and tick() - SB.lastIslandTp > 8 then
        SB.lastIslandTp = tick()
        goToIsland(req.island)
    end
    sbStatus(("%s Jotaro | farming %s (Time Orb %d) | owner: %s%s"):format(SB.fight and "Fighting" or "Dragging", req.mob,
        itemCount(req.item), own == nil and "unknown" or tostring(own), part and part.Anchored and " | anchored" or ""))
end

local SB_TIMEOUT = 30 -- seconds without a boss before pausing

-- Flow: TP to the summon NPC -> switch the game's Auto Summon ON (once) -> wait for the boss.
-- The game respawns the boss by itself; switching the toggle OFF sends Auto OFF (SB.stopAutoSummon).
local function sbStep(gen)
    local function cur() return SB.enabled and SB.gen == gen end
    if not cur() then return end
    if VON.enabled or GI.enabled or LU.enabled or WOU.enabled or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled then sbStatus("Turn off the other Auto Boss toggles first"); return end
    local boss = SB.find()
    if boss and SB.selected == "Jotaro" then
        SB.state, SB.waitSince = "fighting", nil
        sbDuo(boss, SB_REQ.Jotaro)
        return
    end
    SB.fight, SB.dragged = nil, nil
    if boss then
        SB.state, SB.waitSince, SB.farmMob, SB.tries, SB.cooldownUntil = "fighting", nil, nil, 0, 0
        sbStatus("Fighting " .. boss.Name)
        return
    end
    SB.state = "idle"

    -- missing items: farm them first, then arm Auto again
    local req = SB_REQ[SB.selected]
    if req then
        local have = itemCount(req.item)
        if have < req.amount then
            SB.farmMob, SB.waitSince = req.mob, nil
            sbStatus(("Need %d %s (have %d) - farming %s"):format(req.amount, req.item, have, req.mob))
            local isl = LP.Character and LP.Character:GetAttribute("Island")
            if type(isl) == "string" and isl ~= req.island and tick() - SB.lastIslandTp > 5 then
                SB.lastIslandTp = tick()
                goToIsland(req.island)
            end
            return
        end
    end
    SB.farmMob = SB.selected == "Jotaro" and req and req.mob or nil

    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    local root = getMyRoot()
    if not root or not hum or hum.Health <= 0 then return end
    if SB.waitGen ~= gen then SB.waitGen, SB.waitSince, SB.tries, SB.cooldownUntil = gen, nil, 0, 0 end
    SB.waitSince = SB.waitSince or tick()

    if tick() - SB.waitSince > SB_TIMEOUT then
        BOSSAUTO.SB.off() -- also sends Auto OFF
        setTog(BOSSAUTO.SB.tog, false)
        if SB.setStatus then SB.setStatus("Paused: boss did not spawn in " .. SB_TIMEOUT .. "s (check materials)") end
        return
    end
    if tick() < (SB.cooldownUntil or 0) then
        sbStatus(("Waiting for %s (%ds)"):format(tostring(SB.selected), math.floor(tick() - SB.waitSince)))
        return
    end

    local sys = ReplicatedStorage:FindFirstChild("System")
    local remote = sys and sys:FindFirstChild("Summon")
    if not remote then sbStatus("Summon remote not found"); return end

    -- FAST path (same idea as Auto Boss Giorno): ONE packet per round, sent the moment there is no boss, straight from
    -- where we stand (no TP, no 0.6s wait, no waiting for the game's own auto-respawn delay). Only when the server
    -- ignored the packet twice do we go next to the NPC (and then keep doing that for this boss).
    local function fire()
        SB.sentBoss = SB.selected -- Auto OFF packet is sent when the toggle goes OFF
        SB.spawnAtFire = SB.spawnSeq
        pcall(function() remote:FireServer(SB.selected, SB_SUMMON_FLAG) end)
        local t = tick()
        while cur() and tick() - t < 2.5 do
            if SB.spawnSeq > SB.spawnAtFire or SB.find() then return true end
            task.wait(0.05)
        end
        return false
    end

    SB.near = SB.near or {}
    local spawned
    local npc = (SB.near[SB.selected] or SB.tries >= 2) and sbFindNpc(SB.selected) or nil
    if npc then
        sbStatus("Summoning " .. tostring(SB.selected) .. " (next to the NPC)...")
        SB.busy = true
        SB.farmMob = nil
        currentTarget, bossLocked = nil, false
        root.CFrame = CFrame.new(npcPosition(npc) + Vector3.new(0, 3, 6))
        task.wait(0.35)
        spawned = cur() and fire()
        SB.busy = false
        if spawned and SB.tries >= 2 then SB.near[SB.selected] = true end -- far packets were ignored, near ones work
    else
        sbStatus("Summoning " .. tostring(SB.selected) .. "...")
        spawned = fire()
    end
    if not cur() then return end
    if spawned then
        SB.tries, SB.waitSince = 0, tick() -- the 30s no-boss timeout restarts from a good summon
    else
        SB.tries = math.min(SB.tries + 1, 3)
        SB.cooldownUntil = tick() + 1
    end
end

function SB.run(gen)
    SB.beat = tick()
    while alive and SB.enabled and SB.gen == gen do
        task.wait(0.15)
        SB.beat = tick()
        local ok, err = pcall(sbStep, gen)
        if not ok then
            if SB.gen == gen then SB.busy = false end
            sbStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

task.spawn(function()
    while alive do
        task.wait(0.3)
        if SB.enabled then
            if SB.runGen ~= SB.gen then
                SB.runGen = SB.gen
                task.spawn(SB.run, SB.gen)
            elseif tick() - SB.beat > 15 then
                SB.gen = SB.gen + 1; SB.busy = false; SB.state = "idle"; SB.tries = 0; SB.farmMob = nil
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)

do
end
do
-- ================= AUTO BOSS GIORNO (own toggle; NPC "GERSummon"/Polnareff; remote System.Summon1) =================
-- idle -> System.Summon:FireServer(boss, GI_SUMMON_FLAG) (one packet, no GUI, no TP, no click)
--      -> pending -> fighting -> idle. Nothing is taken out of storage.
local GI_SUMMON_FLAG = true -- 2nd argument of the packet, exactly as the game sends it (change to false if it never summons)
local function giStatus(m) if GI.setStatus and m ~= GI.lastMsg then GI.lastMsg = m; GI.setStatus(m) end end

local function giWatch(model)
    if GI.watched == nil then GI.watched = setmetatable({}, { __mode = "k" }) end
    if GI.watched[model] then return end
    GI.watched[model] = true
    GI.spawnSeq = GI.spawnSeq + 1 -- counted the moment it appears, even if it dies in <1s
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if not GI.enabled then return end
    pcall(function()
        local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
        if not (m and m:IsA("Model")) then return end
        local n, want = m.Name:lower(), tostring(GI.selected or ""):lower()
        if want ~= "" and n:find(want, 1, true) and not n:find("summon", 1, true) then giWatch(m) end
    end)
end))

-- Items a boss needs. Missing items -> go to the island and farm the mob that drops them.
local GI_REQ = {
    ["Giorno"] = { item = "Golden Orb", amount = 1, island = "Colosseum Island", mob = "Passione Member" },
}

function itemCount(name)
    local n = 0
    local holders = { getBackpack(), LP.Character }
    for _, h in ipairs(holders) do
        for _, t in ipairs(h and h:GetChildren() or {}) do
            if t:IsA("Tool") and t.Name == name then n += soulAmount(t) end
        end
    end
    local data = LP:FindFirstChild("InvData") -- storage (nothing needs to be taken out)
    local st = data and data:FindFirstChild(name)
    if st then n += tonumber(st.Value) or 0 end
    return n
end

-- NPC lookup by keywords (name OR any text shown on the NPC), never by one fixed name, because the game renames
-- NPCs. In the NPC scan log the Giorno / Gold Experience Requiem NPC is "GERSummon" (the player has a "GER" script).
local GI_NPC_KEYS = {
    ["Giorno"] = { "polnareff", "giorno", "gersummon", "ger summon", "gold experience" },
}
local giNpcCache = {}
local function giFindNpc(boss)
    local npcs = Workspace:FindFirstChild("NPC")
    if not npcs then return nil end
    local cached = giNpcCache[boss]
    if cached and cached.Parent then return cached end
    local keys = GI_NPC_KEYS[boss] or { "summonboss" }
    local function clickable(o) return o:FindFirstChildWhichIsA("ClickDetector", true) or o:FindFirstChildWhichIsA("ProximityPrompt", true) end
    for _, key in ipairs(keys) do -- earlier keys are the more specific ones
        for _, npc in ipairs(npcs:GetChildren()) do
            local hit = npc.Name:lower():find(key, 1, true) ~= nil
            if not hit then
                for _, d in ipairs(npc:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text:lower():find(key, 1, true) then hit = true; break end
                end
            end
            if hit and clickable(npc) then giNpcCache[boss] = npc; return npc end
        end
    end
    return nil
end

local function giStep(gen)
    local function cur() return GI.enabled and GI.gen == gen end
    if VON.enabled or SB.enabled or LU.enabled or WOU.enabled or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled then giStatus("Turn off the other Auto Boss toggles first"); return end
    local boss = GI.find()
    if boss then
        GI.state = "fighting"; GI.tries = 0
        giStatus("Fighting " .. boss.Name)
        return
    end
    if GI.state == "fighting" then
        GI.state = "idle"; GI.cooldownUntil = tick() + 0.3
        giStatus("Boss defeated - next round")
        return
    end
    if GI.state == "pending" then
        if GI.spawnSeq > GI.spawnAtFire then -- spawned and already dead
            GI.state = "idle"; GI.cooldownUntil = tick() + 0.2
            giStatus("Boss killed instantly - next round")
            return
        end
        if tick() - GI.pendingAt < 12 then giStatus("Summoned - waiting for the boss..."); return end
        GI.state = "idle"; GI.cooldownUntil = tick() + 0.5
        giStatus("Boss did not appear - retrying")
        return
    end
    -- missing items: TP to the island and farm the mob until enough have dropped, then summon
    local req = GI_REQ[GI.selected]
    if req then
        local have = itemCount(req.item)
        if have < req.amount then
            GI.farmMob = req.mob
            giStatus(("Need %d %s (have %d) - farming %s"):format(req.amount, req.item, have, req.mob))
            local char = LP.Character
            local isl = char and char:GetAttribute("Island")
            if type(isl) == "string" and isl ~= req.island and tick() - GI.lastIslandTp > 5 then
                GI.lastIslandTp = tick()
                giStatus("Going to " .. req.island .. "...")
                goToIsland(req.island)
            end
            return
        end
        GI.farmMob = nil
    else
        GI.farmMob = nil
    end
    if tick() < GI.cooldownUntil then return end
    if GI.tries >= 3 then
        giStatus("Summon failed 3 times - pausing 10s")
        GI.tries = 0; GI.cooldownUntil = tick() + 10
        return
    end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not getMyRoot() or not hum or hum.Health <= 0 then return end

    local ok, err = pcall(function()
        local sys = ReplicatedStorage:FindFirstChild("System")
        local remote = sys and sys:FindFirstChild("Summon1")
        if not remote then giStatus("Summon remote not found"); GI.cooldownUntil = tick() + 3; return end

        local function fireAndCheck()
            GI.spawnAtFire = GI.spawnSeq
            pcall(function() remote:FireServer(GI.selected) end) -- ONE packet, exactly what the GUI sends: Summon1:FireServer("Giorno")
            local t = tick()
            while cur() and tick() - t < 3 do
                if GI.spawnSeq > GI.spawnAtFire or GI.find() then return true end
                task.wait(0.1)
            end
            return false
        end

        -- Normal path: just send the packet from wherever we are (no TP, no click, no GUI).
        local spawned
        if GI.tries < 2 then
            giStatus("Summoning " .. tostring(GI.selected) .. "...")
            spawned = fireAndCheck()
        else
            -- the server ignored the packet twice (maybe it needs us near the NPC): ONE attempt next to it, still no GUI
            local npc = giFindNpc(GI.selected)
            local root = getMyRoot()
            if npc and root then
                giStatus("Server ignored the packet - trying next to the NPC...")
                GI.busy = true
                local npcPos = npcPosition(npc)
                root.CFrame = CFrame.new(npcPos + Vector3.new(0, 3, 6))
                task.wait(0.4)
                spawned = fireAndCheck()
                GI.busy = false
            else
                spawned = fireAndCheck()
            end
        end
        if not cur() then return end
        if spawned then
            GI.state = "pending"; GI.pendingAt = tick(); GI.tries = 0
        else
            GI.tries += 1; GI.cooldownUntil = tick() + 1.5
            giStatus("Boss did not spawn (missing items?) - retry " .. GI.tries .. "/3")
        end
    end)
    if GI.gen == gen then GI.busy = false end
    if not ok then giStatus("Error: " .. tostring(err)); GI.cooldownUntil = tick() + 2 end
end

function GI.run(gen)
    GI.beat = tick()
    while alive and GI.enabled and GI.gen == gen do
        task.wait(0.15)
        GI.beat = tick()
        local ok, err = pcall(giStep, gen)
        if not ok then
            if GI.gen == gen then GI.busy = false end
            giStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

task.spawn(function()
    while alive do
        task.wait(0.3)
        if GI.enabled then
            if GI.runGen ~= GI.gen then
                GI.runGen = GI.gen
                task.spawn(GI.run, GI.gen)
            elseif tick() - GI.beat > 15 then
                GI.gen = GI.gen + 1; GI.busy = false; GI.state = "idle"; GI.tries = 0; GI.farmMob = nil
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)

end

end
do
-- ================= AUTO BOSS LUFFY (GEAR5) =================
-- Summon (from the scan/recorder log): take 1 Sun + 1 Cloud out of the inventory (Inventory:InvokeServer("Remove", item, 1)
-- puts them in the Backpack), then click the ClickDetector of Workspace.NPC.LuffyNPC: the server consumes both tools.
-- No Sun / Cloud -> Auto Boss "Cloud Pirate" until both are owned. No exchange step here (Auto Rank does the buying).
local function luStatus(m) if LU.setStatus and m ~= LU.lastMsg then LU.lastMsg = m; LU.setStatus(m) end end

local function luIsBoss(o)
    if not o:IsA("Model") or o:FindFirstChildOfClass("Humanoid") == nil then return false end
    if Players:GetPlayerFromCharacter(o) then return false end
    local npcs = Workspace:FindFirstChild("NPC")
    if npcs and o:IsDescendantOf(npcs) then return false end
    local n = o.Name:lower()
    if n:find("npc", 1, true) or n:find("summon", 1, true) then return false end
    return (n:find("luffy", 1, true) or n:find("gear5", 1, true) or n:find("gear 5", 1, true) or n:find("nika", 1, true)) ~= nil
end

local luCache, luScanAt = nil, 0
function LU.find()
    if luCache and isAliveModel(luCache) then return luCache end
    luCache = nil
    if tick() - luScanAt < 0.3 then return nil end
    luScanAt = tick()
    local function ok(o) return luIsBoss(o) and isAliveModel(o) and getMobPart(o) ~= nil end
    local mr = getMobsRoot()
    if mr then for _, o in ipairs(mr:GetDescendants()) do if ok(o) then luCache = o; return o end end end
    for _, o in ipairs(Workspace:GetChildren()) do if ok(o) then luCache = o; return o end end
    return nil
end

local luWatched = setmetatable({}, { __mode = "k" })
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if not LU.enabled then return end
    pcall(function()
        local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
        if m and m:IsA("Model") and not luWatched[m] and luIsBoss(m) then
            luWatched[m] = true
            LU.spawnSeq = LU.spawnSeq + 1 -- counted even if it dies in <1s
        end
    end)
end))

-- Cloud Pirate route: the normal Auto Boss with only "Cloud Pirate" selected (the user's own choice is restored afterwards)
function LU.cpOn()
    if LU.cp then return end
    LU.cp = true
    LU.prevBoss, LU.prevAuto = CONFIG.BossNames, CONFIG.AutoBoss
    CONFIG.BossNames = { "Cloud Pirate" }
    CONFIG.AutoBoss = true
    lastBossSelection, lastBossName = "", nil
end
function LU.cpOff()
    if not LU.cp then return end
    LU.cp = false
    CONFIG.AutoBoss, CONFIG.BossNames = LU.prevAuto == true, LU.prevBoss or {}
    currentTarget, bossLocked, farmEngaged = nil, false, false
end

local function luTool(name)
    for _, h in ipairs({ getBackpack(), LP.Character }) do
        local t = h and h:FindFirstChild(name)
        if t and t:IsA("Tool") then return t end
    end
end
local function luTakeOut(name)
    if luTool(name) then return true end
    if itemCount(name) < 1 then return false end
    local remote = getInvRemote()
    if not remote then return false end
    invokeTimeout(remote, 5, "Remove", name, 1)
    local t = tick()
    while tick() - t < 3 do
        if luTool(name) then return true end
        task.wait(0.1)
    end
    return luTool(name) ~= nil
end
local function luNpc()
    local f = Workspace:FindFirstChild("NPC")
    if not f then return nil end
    local n = f:FindFirstChild("LuffyNPC")
    if n then return n end
    for _, c in ipairs(f:GetChildren()) do -- renamed NPC: find it by its sign text
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text:lower():find("summon luffy", 1, true) then return c end
        end
    end
end

local function luStep(gen)
    local function cur() return LU.enabled and LU.gen == gen end
    if VON.enabled or SB.enabled or GI.enabled or WOU.enabled or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled then
        luStatus("Turn off the other Auto Boss toggles first"); return
    end
    local sun, cloud = itemCount("Sun"), itemCount("Cloud")
    local info = (" | Sun %d | Cloud %d | Sun Tokens %d"):format(sun, cloud, dataValue("SunTokens"))
    local boss = LU.find()
    if boss then
        LU.cpOff()
        LU.state = "fighting"; LU.tries = 0
        luStatus("Fighting " .. boss.Name .. info)
        return
    end
    if LU.state == "fighting" then
        LU.state = "idle"; LU.cooldownUntil = tick() + 1.5 -- let the item counts refresh
        luStatus("Boss defeated - next round" .. info)
        return
    end
    if LU.state == "pending" then
        if LU.spawnSeq > LU.spawnAtFire then
            LU.state = "idle"; LU.cooldownUntil = tick() + 1
            luStatus("Boss killed instantly - next round")
            return
        end
        if tick() - LU.pendingAt < 15 then luStatus("Summoned - waiting for the boss..." .. info); return end
        LU.state = "idle"; LU.cooldownUntil = tick() + 2
        luStatus("Boss did not appear - rechecking")
        return
    end
    -- no Sun / Cloud: fight Cloud Pirate until both are owned
    if sun < 1 or cloud < 1 then
        LU.cpOn()
        luStatus("Missing Sun/Cloud - fighting Cloud Pirate" .. info)
        return
    end
    LU.cpOff()
    if tick() < LU.cooldownUntil then return end
    if LU.tries >= 3 then
        luStatus("Summon failed 3 times - pausing 10s")
        LU.tries = 0; LU.cooldownUntil = tick() + 10
        return
    end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not getMyRoot() or not hum or hum.Health <= 0 then return end
    if not fireclickdetector then luStatus("Executor has no fireclickdetector"); LU.cooldownUntil = tick() + 5; return end

    local ok, err = pcall(function()
        local npc = luNpc()
        local cd = npc and npc:FindFirstChildWhichIsA("ClickDetector", true)
        if not cd then luStatus("Luffy summon NPC not found"); LU.cooldownUntil = tick() + 3; return end
        LU.busy = true
        luStatus("Taking Sun + Cloud out of the inventory..." .. info)
        if not (luTakeOut("Sun") and luTakeOut("Cloud")) then
            LU.tries += 1; LU.cooldownUntil = tick() + 2
            luStatus("Could not take Sun / Cloud out - retry " .. LU.tries .. "/3")
            return
        end
        if not cur() then return end
        local root = getMyRoot()
        if not root then return end
        holdCFrame = nil
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(npcPosition(npc) + Vector3.new(0, 3, 6))
        task.wait(0.6)
        if not cur() then return end
        luStatus("Summoning Luffy (Gear5)..." .. info)
        LU.spawnAtFire = LU.spawnSeq
        fireclickdetector(cd) -- ONE click, exactly what the player does
        local t, spawned = tick(), false
        while cur() and tick() - t < 6 do
            if LU.spawnSeq > LU.spawnAtFire or LU.find() then spawned = true; break end
            task.wait(0.1)
        end
        if not cur() then return end
        local consumed = luTool("Sun") == nil and luTool("Cloud") == nil -- the server took both tools
        if spawned or consumed then
            LU.state = "pending"; LU.pendingAt = tick(); LU.tries = 0
        else
            LU.tries += 1; LU.cooldownUntil = tick() + 2
            luStatus("Summon not accepted (nothing consumed) - retry " .. LU.tries .. "/3")
        end
    end)
    if LU.gen == gen then LU.busy = false end
    if not ok then luStatus("Error: " .. tostring(err)); LU.cooldownUntil = tick() + 2 end
end

function LU.run(gen)
    LU.beat = tick()
    while alive and LU.enabled and LU.gen == gen do
        task.wait(0.15)
        LU.beat = tick()
        local ok, err = pcall(luStep, gen)
        if not ok then
            if LU.gen == gen then LU.busy = false end
            luStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

task.spawn(function()
    while alive do
        task.wait(0.3)
        if LU.enabled then
            if LU.runGen ~= LU.gen then
                LU.runGen = LU.gen
                task.spawn(LU.run, LU.gen)
            elseif tick() - LU.beat > 15 then
                LU.gen = LU.gen + 1; LU.busy = false; LU.state = "idle"; LU.tries = 0
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)

end
do
-- ================= AUTO BOSS WoU (own toggle; direct summon packet, no NPC/GUI) =================
-- idle -> materials missing? farm them on their island -> ONE summon packet -> verify what the server consumed
--      -> pending -> fighting -> idle. Never fires while a boss is alive or pending, never re-fires once the
--      server consumed materials, and switches itself OFF if one summon consumes more than the requirement.
do
local WOU_REQS = {
    { item = "Stand Arrow", amount = 50, island = "Morioh Island", mob = "Morioh Student" },
}
local function wouStatus(m) if WOU.setStatus and m ~= WOU.lastMsg then WOU.lastMsg = m; WOU.setStatus(m) end end

local function wouIsBoss(n)
    local want = tostring(WOU.selected or ""):lower()
    n = n:lower()
    return want ~= "" and (n == want or n:find("^" .. want .. "[%s_%-%d]") ~= nil) and not n:find("summon", 1, true)
end

local function wouWatch(model)
    if WOU.watched == nil then WOU.watched = setmetatable({}, { __mode = "k" }) end
    if WOU.watched[model] then return end
    WOU.watched[model] = true
    WOU.spawnSeq = WOU.spawnSeq + 1 -- counted the moment it appears, even if it dies in <1s
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if not WOU.enabled then return end
    pcall(function()
        local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
        if m and m:IsA("Model") and wouIsBoss(m.Name) then wouWatch(m) end
    end)
end))

local function wouCounts()
    local c = {}
    for _, r in ipairs(WOU_REQS) do c[r.item] = itemCount(r.item) end
    return c
end
local function wouMissing() -- first missing requirement (nil = everything is there)
    for _, r in ipairs(WOU_REQS) do
        local have = itemCount(r.item)
        if have < r.amount then return r, have end
    end
end
local function wouSummary()
    local parts = {}
    for _, r in ipairs(WOU_REQS) do
        local have = itemCount(r.item)
        parts[#parts + 1] = ("%s: %d (~%d summons)"):format(r.item, have, math.floor(have / r.amount))
    end
    return ("Summons: %d | %s"):format(WOU.summons or 0, table.concat(parts, " | "))
end

local function wouStep(gen)
    local function cur() return WOU.enabled and WOU.gen == gen end
    if VON.enabled or SB.enabled or GI.enabled or LU.enabled or HL.enabled or GYU.enabled or DUO.enabled or GZ.enabled then wouStatus("Turn off the other Auto Boss toggles first"); return end
    local boss = WOU.find()
    if boss then
        WOU.state = "fighting"; WOU.tries = 0
        wouStatus("Fighting " .. boss.Name .. " | " .. wouSummary())
        return
    end
    if WOU.state == "fighting" then
        WOU.state = "idle"; WOU.cooldownUntil = tick() + 1.5 -- let the item counts refresh before checking again
        wouStatus("Boss defeated - checking materials")
        return
    end
    if WOU.state == "pending" then
        if WOU.spawnSeq > WOU.spawnAtFire then -- spawned and already dead
            WOU.state = "idle"; WOU.cooldownUntil = tick() + 1.5
            wouStatus("Boss killed instantly - next round")
            return
        end
        if tick() - WOU.pendingAt < 20 then wouStatus("Summoned - waiting for the boss..."); return end
        WOU.state = "idle"; WOU.cooldownUntil = tick() + 2
        wouStatus("Boss did not appear - rechecking materials (no blind re-summon)")
        return
    end
    -- missing materials: TP to the island and farm the mob that drops them, then summon
    local req, have = wouMissing()
    if req then
        WOU.farmMob = req.mob
        wouStatus(("Need %d %s (have %d) - farming %s"):format(req.amount, req.item, have, req.mob))
        local char = LP.Character
        local isl = char and char:GetAttribute("Island")
        if type(isl) == "string" and isl ~= req.island and tick() - WOU.lastIslandTp > 5 then
            WOU.lastIslandTp = tick()
            wouStatus("Going to " .. req.island .. "...")
            goToIsland(req.island)
        end
        return
    end
    WOU.farmMob = nil
    if tick() < WOU.cooldownUntil then return end
    if tick() - (WOU.lastFire or 0) < 5 then return end -- hard anti-spam between two packets
    if WOU.tries >= 3 then
        wouStatus("Summon failed 3 times - pausing 10s")
        WOU.tries = 0; WOU.cooldownUntil = tick() + 10
        return
    end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not getMyRoot() or not hum or hum.Health <= 0 then return end

    local ok, err = pcall(function()
        local sys = ReplicatedStorage:FindFirstChild("System")
        local r1, r2 = sys and sys:FindFirstChild("Summon1"), sys and sys:FindFirstChild("Summon")
        if not r1 and not r2 then wouStatus("Summon remote not found"); WOU.cooldownUntil = tick() + 3; return end

        -- packet format: the one that already worked, otherwise alternate between the two known formats
        local fmt = WOU.fmt or ((WOU.tries % 2 == 0) and 1 or 2)
        local before = wouCounts()
        WOU.spawnAtFire = WOU.spawnSeq
        WOU.lastFire = tick()
        wouStatus("Summoning " .. tostring(WOU.selected) .. "... | " .. wouSummary())
        if (fmt == 2 and r2) or not r1 then
            pcall(function() r2:FireServer(WOU.selected, true) end) -- System.Summon(boss, true)
            fmt = 2
        else
            pcall(function() r1:FireServer(WOU.selected) end) -- System.Summon1(boss)
            fmt = 1
        end

        -- wait for the boss OR for the server to take the materials. NEVER fire a second time in here.
        local spawned, used = false, false
        local t = tick()
        while cur() and tick() - t < 6 do
            if WOU.spawnSeq > WOU.spawnAtFire or WOU.find() then spawned = true; break end
            for _, r in ipairs(WOU_REQS) do
                if itemCount(r.item) < before[r.item] then used = true end
            end
            task.wait(0.1)
        end
        if not cur() then return end
        if spawned or used then task.wait(1.2) end -- let the item counts settle, then audit the consumption
        local after = wouCounts()
        for _, r in ipairs(WOU_REQS) do
            local consumed = before[r.item] - after[r.item]
            if consumed > r.amount then
                BOSSAUTO.WOU.off(); setTog(BOSSAUTO.WOU.tog, false)
                wouStatus(("STOPPED: one summon consumed %d %s (expected %d). Materials protected."):format(consumed, r.item, r.amount))
                return
            end
            if consumed > 0 then used = true end
        end
        if spawned then
            WOU.fmt = fmt; WOU.summons = (WOU.summons or 0) + 1
            WOU.state = "pending"; WOU.pendingAt = tick(); WOU.tries = 0
        elseif used then
            -- the server took the materials but the boss is not visible yet: wait for it, do NOT fire again
            WOU.state = "pending"; WOU.pendingAt = tick(); WOU.tries = 0
        else
            WOU.tries += 1; WOU.cooldownUntil = tick() + 2
            wouStatus("Summon not accepted (no boss, nothing consumed) - retry " .. WOU.tries .. "/3")
        end
    end)
    if WOU.gen == gen then WOU.busy = false end
    if not ok then wouStatus("Error: " .. tostring(err)); WOU.cooldownUntil = tick() + 2 end
end

function WOU.run(gen)
    WOU.beat = tick()
    while alive and WOU.enabled and WOU.gen == gen do
        task.wait(0.15)
        WOU.beat = tick()
        local ok, err = pcall(wouStep, gen)
        if not ok then
            if WOU.gen == gen then WOU.busy = false end
            wouStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

task.spawn(function()
    while alive do
        task.wait(0.3)
        if WOU.enabled then
            if WOU.runGen ~= WOU.gen then
                WOU.runGen = WOU.gen
                task.spawn(WOU.run, WOU.gen)
            elseif tick() - WOU.beat > 15 then
                WOU.gen = WOU.gen + 1; WOU.busy = false; WOU.state = "idle"; WOU.tries = 0; WOU.farmMob = nil
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)
end

end
do
-- ================= AUTO BOSS HOMELANDER (own toggle; direct summon packet, no NPC/GUI) =================
-- idle -> materials missing? farm them on their island -> ONE summon packet -> verify what the server consumed
--      -> pending -> fighting -> idle. Never fires while a boss is alive or pending, never re-fires once the
--      server consumed materials, and switches itself OFF if one summon consumes more than the requirement.
do
local HL_REQS = {
    { item = "Summon Orb", amount = 1, island = "City Island", mob = "Summoner" },
    { item = "Temp V", amount = 1, island = "USA Island", mob = "Supes" },
}
local function hlStatus(m) if HL.setStatus and m ~= HL.lastMsg then HL.lastMsg = m; HL.setStatus(m) end end

local function hlIsBoss(n)
    local want = tostring(HL.selected or ""):lower()
    n = n:lower()
    return want ~= "" and (n == want or n:find("^" .. want .. "[%s_%-%d]") ~= nil) and not n:find("summon", 1, true)
end

local function hlWatch(model)
    if HL.watched == nil then HL.watched = setmetatable({}, { __mode = "k" }) end
    if HL.watched[model] then return end
    HL.watched[model] = true
    HL.spawnSeq = HL.spawnSeq + 1 -- counted the moment it appears, even if it dies in <1s
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if not HL.enabled then return end
    pcall(function()
        local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
        if m and m:IsA("Model") and hlIsBoss(m.Name) then hlWatch(m) end
    end)
end))

local function hlCounts()
    local c = {}
    for _, r in ipairs(HL_REQS) do c[r.item] = itemCount(r.item) end
    return c
end
local function hlMissing() -- first missing requirement (nil = everything is there)
    for _, r in ipairs(HL_REQS) do
        local have = itemCount(r.item)
        if have < r.amount then return r, have end
    end
end
local function hlSummary()
    local parts = {}
    for _, r in ipairs(HL_REQS) do
        local have = itemCount(r.item)
        parts[#parts + 1] = ("%s: %d (~%d summons)"):format(r.item, have, math.floor(have / r.amount))
    end
    return ("Summons: %d | %s"):format(HL.summons or 0, table.concat(parts, " | "))
end

local function hlStep(gen)
    local function cur() return HL.enabled and HL.gen == gen end
    if VON.enabled or SB.enabled or GI.enabled or LU.enabled or WOU.enabled or GYU.enabled or DUO.enabled or GZ.enabled then hlStatus("Turn off the other Auto Boss toggles first"); return end
    local boss = HL.find()
    if boss then
        HL.state = "fighting"; HL.tries = 0
        hlStatus("Fighting " .. boss.Name .. " | " .. hlSummary())
        return
    end
    if HL.state == "fighting" then
        HL.state = "idle"; HL.cooldownUntil = tick() + 1.5 -- let the item counts refresh before checking again
        hlStatus("Boss defeated - checking materials")
        return
    end
    if HL.state == "pending" then
        if HL.spawnSeq > HL.spawnAtFire then -- spawned and already dead
            HL.state = "idle"; HL.cooldownUntil = tick() + 1.5
            hlStatus("Boss killed instantly - next round")
            return
        end
        if tick() - HL.pendingAt < 20 then hlStatus("Summoned - waiting for the boss..."); return end
        HL.state = "idle"; HL.cooldownUntil = tick() + 2
        hlStatus("Boss did not appear - rechecking materials (no blind re-summon)")
        return
    end
    -- missing materials: TP to the island and farm the mob that drops them, then summon
    local req, have = hlMissing()
    if req then
        HL.farmMob = req.mob
        hlStatus(("Need %d %s (have %d) - farming %s"):format(req.amount, req.item, have, req.mob))
        local char = LP.Character
        local isl = char and char:GetAttribute("Island")
        if type(isl) == "string" and isl ~= req.island and tick() - HL.lastIslandTp > 5 then
            HL.lastIslandTp = tick()
            hlStatus("Going to " .. req.island .. "...")
            goToIsland(req.island)
        end
        return
    end
    HL.farmMob = nil
    if tick() < HL.cooldownUntil then return end
    if tick() - (HL.lastFire or 0) < 5 then return end -- hard anti-spam between two packets
    if HL.tries >= 3 then
        hlStatus("Summon failed 3 times - pausing 10s")
        HL.tries = 0; HL.cooldownUntil = tick() + 10
        return
    end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not getMyRoot() or not hum or hum.Health <= 0 then return end

    local ok, err = pcall(function()
        local sys = ReplicatedStorage:FindFirstChild("System")
        local r1, r2 = sys and sys:FindFirstChild("Summon1"), sys and sys:FindFirstChild("Summon")
        if not r1 and not r2 then hlStatus("Summon remote not found"); HL.cooldownUntil = tick() + 3; return end

        -- packet format: the one that already worked, otherwise alternate between the two known formats
        local fmt = HL.fmt or ((HL.tries % 2 == 0) and 1 or 2)
        local before = hlCounts()
        HL.spawnAtFire = HL.spawnSeq
        HL.lastFire = tick()
        hlStatus("Summoning " .. tostring(HL.selected) .. "... | " .. hlSummary())
        if (fmt == 2 and r2) or not r1 then
            pcall(function() r2:FireServer(HL.selected, true) end) -- System.Summon(boss, true)
            fmt = 2
        else
            pcall(function() r1:FireServer(HL.selected) end) -- System.Summon1(boss)
            fmt = 1
        end

        -- wait for the boss OR for the server to take the materials. NEVER fire a second time in here.
        local spawned, used = false, false
        local t = tick()
        while cur() and tick() - t < 6 do
            if HL.spawnSeq > HL.spawnAtFire or HL.find() then spawned = true; break end
            for _, r in ipairs(HL_REQS) do
                if itemCount(r.item) < before[r.item] then used = true end
            end
            task.wait(0.1)
        end
        if not cur() then return end
        if spawned or used then task.wait(1.2) end -- let the item counts settle, then audit the consumption
        local after = hlCounts()
        for _, r in ipairs(HL_REQS) do
            local consumed = before[r.item] - after[r.item]
            if consumed > r.amount then
                BOSSAUTO.HL.off(); setTog(BOSSAUTO.HL.tog, false)
                hlStatus(("STOPPED: one summon consumed %d %s (expected %d). Materials protected."):format(consumed, r.item, r.amount))
                return
            end
            if consumed > 0 then used = true end
        end
        if spawned then
            HL.fmt = fmt; HL.summons = (HL.summons or 0) + 1
            HL.state = "pending"; HL.pendingAt = tick(); HL.tries = 0
        elseif used then
            -- the server took the materials but the boss is not visible yet: wait for it, do NOT fire again
            HL.state = "pending"; HL.pendingAt = tick(); HL.tries = 0
        else
            HL.tries += 1; HL.cooldownUntil = tick() + 2
            hlStatus("Summon not accepted (no boss, nothing consumed) - retry " .. HL.tries .. "/3")
        end
    end)
    if HL.gen == gen then HL.busy = false end
    if not ok then hlStatus("Error: " .. tostring(err)); HL.cooldownUntil = tick() + 2 end
end

function HL.run(gen)
    HL.beat = tick()
    while alive and HL.enabled and HL.gen == gen do
        task.wait(0.15)
        HL.beat = tick()
        local ok, err = pcall(hlStep, gen)
        if not ok then
            if HL.gen == gen then HL.busy = false end
            hlStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

task.spawn(function()
    while alive do
        task.wait(0.3)
        if HL.enabled then
            if HL.runGen ~= HL.gen then
                HL.runGen = HL.gen
                task.spawn(HL.run, HL.gen)
            elseif tick() - HL.beat > 15 then
                HL.gen = HL.gen + 1; HL.busy = false; HL.state = "idle"; HL.tries = 0; HL.farmMob = nil
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)
end

end
do
-- ================= AUTO BOSS GYUTARO (own toggle; direct summon packet, no NPC/GUI) =================
-- idle -> materials missing? farm them on their island -> ONE summon packet -> verify what the server consumed
--      -> pending -> fighting -> idle. Never fires while a boss is alive or pending, never re-fires once the
--      server consumed materials, and switches itself OFF if one summon consumes more than the requirement.
do
local GYU_REQS = {
    { item = "Brother Head", amount = 1, island = "Halloween Island", mob = "Daki" },
}
local function gyuStatus(m) if GYU.setStatus and m ~= GYU.lastMsg then GYU.lastMsg = m; GYU.setStatus(m) end end

local function gyuIsBoss(n)
    local want = tostring(GYU.selected or ""):lower()
    n = n:lower()
    return want ~= "" and (n == want or n:find("^" .. want .. "[%s_%-%d]") ~= nil) and not n:find("summon", 1, true)
end

local function gyuWatch(model)
    if GYU.watched == nil then GYU.watched = setmetatable({}, { __mode = "k" }) end
    if GYU.watched[model] then return end
    GYU.watched[model] = true
    GYU.spawnSeq = GYU.spawnSeq + 1 -- counted the moment it appears, even if it dies in <1s
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(o)
    if not GYU.enabled then return end
    pcall(function()
        local m = o:IsA("Humanoid") and o.Parent or (o:IsA("Model") and o) or nil
        if m and m:IsA("Model") and gyuIsBoss(m.Name) then gyuWatch(m) end
    end)
end))

local function gyuCounts()
    local c = {}
    for _, r in ipairs(GYU_REQS) do c[r.item] = itemCount(r.item) end
    return c
end
local function gyuMissing() -- first missing requirement (nil = everything is there)
    for _, r in ipairs(GYU_REQS) do
        local have = itemCount(r.item)
        if have < r.amount then return r, have end
    end
end
local function gyuSummary()
    local parts = {}
    for _, r in ipairs(GYU_REQS) do
        local have = itemCount(r.item)
        parts[#parts + 1] = ("%s: %d (~%d summons)"):format(r.item, have, math.floor(have / r.amount))
    end
    return ("Summons: %d | %s"):format(GYU.summons or 0, table.concat(parts, " | "))
end

local function gyuStep(gen)
    local function cur() return GYU.enabled and GYU.gen == gen end
    if VON.enabled or SB.enabled or GI.enabled or LU.enabled or WOU.enabled or HL.enabled or DUO.enabled or GZ.enabled then gyuStatus("Turn off the other Auto Boss toggles first"); return end
    local boss = GYU.find()
    if boss then
        GYU.state = "fighting"; GYU.tries = 0
        gyuStatus("Fighting " .. boss.Name .. " | " .. gyuSummary())
        return
    end
    if GYU.state == "fighting" then
        GYU.state = "idle"; GYU.cooldownUntil = tick() + 1.5 -- let the item counts refresh before checking again
        gyuStatus("Boss defeated - checking materials")
        return
    end
    if GYU.state == "pending" then
        if GYU.spawnSeq > GYU.spawnAtFire then -- spawned and already dead
            GYU.state = "idle"; GYU.cooldownUntil = tick() + 1.5
            gyuStatus("Boss killed instantly - next round")
            return
        end
        if tick() - GYU.pendingAt < 20 then gyuStatus("Summoned - waiting for the boss..."); return end
        GYU.state = "idle"; GYU.cooldownUntil = tick() + 2
        gyuStatus("Boss did not appear - rechecking materials (no blind re-summon)")
        return
    end
    -- missing materials: TP to the island and farm the mob that drops them, then summon
    local req, have = gyuMissing()
    if req then
        GYU.farmMob = req.mob
        gyuStatus(("Need %d %s (have %d) - farming %s"):format(req.amount, req.item, have, req.mob))
        local char = LP.Character
        local isl = char and char:GetAttribute("Island")
        if type(isl) == "string" and isl ~= req.island and tick() - GYU.lastIslandTp > 5 then
            GYU.lastIslandTp = tick()
            gyuStatus("Going to " .. req.island .. "...")
            goToIsland(req.island)
        end
        return
    end
    GYU.farmMob = nil
    if tick() < GYU.cooldownUntil then return end
    if tick() - (GYU.lastFire or 0) < 5 then return end -- hard anti-spam between two packets
    if GYU.tries >= 3 then
        gyuStatus("Summon failed 3 times - pausing 10s")
        GYU.tries = 0; GYU.cooldownUntil = tick() + 10
        return
    end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not getMyRoot() or not hum or hum.Health <= 0 then return end

    local ok, err = pcall(function()
        local sys = ReplicatedStorage:FindFirstChild("System")
        local r1, r2 = sys and sys:FindFirstChild("Summon1"), sys and sys:FindFirstChild("Summon")
        if not r1 and not r2 then gyuStatus("Summon remote not found"); GYU.cooldownUntil = tick() + 3; return end

        -- packet format: the one that already worked, otherwise alternate between the two known formats
        local fmt = GYU.fmt or ((GYU.tries % 2 == 0) and 1 or 2)
        local before = gyuCounts()
        GYU.spawnAtFire = GYU.spawnSeq
        GYU.lastFire = tick()
        gyuStatus("Summoning " .. tostring(GYU.selected) .. "... | " .. gyuSummary())
        if (fmt == 2 and r2) or not r1 then
            pcall(function() r2:FireServer(GYU.selected, true) end) -- System.Summon(boss, true)
            fmt = 2
        else
            pcall(function() r1:FireServer(GYU.selected) end) -- System.Summon1(boss)
            fmt = 1
        end

        -- wait for the boss OR for the server to take the materials. NEVER fire a second time in here.
        local spawned, used = false, false
        local t = tick()
        while cur() and tick() - t < 6 do
            if GYU.spawnSeq > GYU.spawnAtFire or GYU.find() then spawned = true; break end
            for _, r in ipairs(GYU_REQS) do
                if itemCount(r.item) < before[r.item] then used = true end
            end
            task.wait(0.1)
        end
        if not cur() then return end
        if spawned or used then task.wait(1.2) end -- let the item counts settle, then audit the consumption
        local after = gyuCounts()
        for _, r in ipairs(GYU_REQS) do
            local consumed = before[r.item] - after[r.item]
            if consumed > r.amount then
                BOSSAUTO.GYU.off(); setTog(BOSSAUTO.GYU.tog, false)
                gyuStatus(("STOPPED: one summon consumed %d %s (expected %d). Materials protected."):format(consumed, r.item, r.amount))
                return
            end
            if consumed > 0 then used = true end
        end
        if spawned then
            GYU.fmt = fmt; GYU.summons = (GYU.summons or 0) + 1
            GYU.state = "pending"; GYU.pendingAt = tick(); GYU.tries = 0
        elseif used then
            -- the server took the materials but the boss is not visible yet: wait for it, do NOT fire again
            GYU.state = "pending"; GYU.pendingAt = tick(); GYU.tries = 0
        else
            GYU.tries += 1; GYU.cooldownUntil = tick() + 2
            gyuStatus("Summon not accepted (no boss, nothing consumed) - retry " .. GYU.tries .. "/3")
        end
    end)
    if GYU.gen == gen then GYU.busy = false end
    if not ok then gyuStatus("Error: " .. tostring(err)); GYU.cooldownUntil = tick() + 2 end
end

function GYU.run(gen)
    GYU.beat = tick()
    while alive and GYU.enabled and GYU.gen == gen do
        task.wait(0.15)
        GYU.beat = tick()
        local ok, err = pcall(gyuStep, gen)
        if not ok then
            if GYU.gen == gen then GYU.busy = false end
            gyuStatus("Error: " .. tostring(err)); task.wait(1)
        end
    end
end

task.spawn(function()
    while alive do
        task.wait(0.3)
        if GYU.enabled then
            if GYU.runGen ~= GYU.gen then
                GYU.runGen = GYU.gen
                task.spawn(GYU.run, GYU.gen)
            elseif tick() - GYU.beat > 15 then
                GYU.gen = GYU.gen + 1; GYU.busy = false; GYU.state = "idle"; GYU.tries = 0; GYU.farmMob = nil
                bossLocked = false; currentTarget = nil
            end
        end
    end
end)
end

end
do
-- ================= AUTO CRIMSON + RAGNA =================
-- Summons whichever boss is missing, keeps farming both materials and pins the bosses on the farm spot.
-- A boss the client cannot move (no network ownership / no damage) is attacked where it really is.
local ISLAND = "Silver Island"
local LIST = {
    { name = "Crimson", item = "Gun Bullet", mob = "Armed Man" },
    { name = "Ragna", item = "Silver Ingot", mob = "Dragon" },
}
local function status(m) if DUO.setStatus and m ~= DUO.lastMsg then DUO.lastMsg = m; DUO.setStatus(m) end end

function DUO.reset()
    for _, b in ipairs(LIST) do
        b.model, b.pendingUntil, b.nextFire, b.tries, b.direct, b.home = nil, 0, 0, 0, false, nil
    end
    DUO.farmMob, DUO.fight, DUO.lastMsg, DUO.stopped = nil, nil, nil, false
    DUO.spot, DUO.turn, DUO.turnCount = nil, 1, nil
end
DUO.reset()

local function findBoss(b)
    if b.model and isAliveModel(b.model) then return b.model end
    b.model = nil
    local root = getMobsRoot()
    for _, o in ipairs(root and root:GetDescendants() or {}) do
        if o.Name == b.name and o:IsA("Model") and isAliveModel(o) and getMobPart(o) then
            b.model, b.home = o, getMobPart(o).CFrame
            b.direct, b.hp, b.hpAt, b.since, b.grabs = false, nil, tick(), tick(), 0
            return o
        end
    end
end

local function owns(part)
    if not isnetworkowner then return nil end -- unknown on this executor
    local ok, res = pcall(isnetworkowner, part)
    if ok then return res end
end

-- pin the bosses every physics frame
local function pin()
    if not DUO.enabled or raidFarmActive then return end
    if sethiddenproperty then pcall(sethiddenproperty, LP, "SimulationRadius", 1e9) end
    -- one anchor only: the farmed mob; between two mobs keep the last spot (never jump back in front of the player)
    local farmPart = currentTarget and currentTarget.Name == DUO.farmMob and getMobPart(currentTarget)
    if farmPart then DUO.spot = farmPart.Position end
    for _, b in ipairs(LIST) do
        local m = b.model
        local part = m and m.Parent and getMobPart(m)
        local hum = part and m:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
            part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
            if not b.direct and DUO.spot and owns(part) ~= false then
                part.CFrame = CFrame.new(DUO.spot)
                if b.ghost ~= m then
                    b.ghost = m
                    b.parts = {}
                    for _, p in ipairs(m:GetDescendants()) do
                        if p:IsA("BasePart") then table.insert(b.parts, p) end
                    end
                end
                for _, p in ipairs(b.parts) do p.CanCollide = false end
            end
        end
    end
end
table.insert(conns, RunService.Heartbeat:Connect(function() pcall(pin) end))
table.insert(conns, RunService.Stepped:Connect(function() pcall(pin) end))

local function summon(b)
    local sys = ReplicatedStorage:FindFirstChild("System")
    local remote = sys and sys:FindFirstChild("Summon1")
    if not remote then status("Summon remote not found"); return end
    local before = itemCount(b.item)
    b.nextFire = tick() + 5 -- anti-spam
    remote:FireServer(b.name)
    local t = tick()
    while DUO.enabled and tick() - t < 6 and not findBoss(b) and itemCount(b.item) >= before do task.wait(0.1) end
    task.wait(1)
    local used = before - itemCount(b.item)
    if used > 1 then
        DUO.stopped = true
        status(("STOPPED summoning: %s consumed %d %s (expected 1)"):format(b.name, used, b.item))
    elseif findBoss(b) or used == 1 then
        b.tries, b.pendingUntil = 0, tick() + 20
    else
        b.tries += 1
        if b.tries >= 3 then b.tries, b.nextFire = 0, tick() + 15 end
    end
end

local function step()
    -- 1) summon every boss that is missing and affordable
    for _, b in ipairs(LIST) do
        if findBoss(b) then
            b.pendingUntil = 0
        elseif not DUO.stopped and tick() >= b.pendingUntil and tick() >= b.nextFire and itemCount(b.item) >= 1 then
            summon(b)
        end
    end
    if not DUO.enabled then return end

    -- 2) always farm, taking turns: switch after each drop; a missing boss's material comes first
    local count = itemCount(LIST[DUO.turn].item)
    if DUO.turnCount and count > DUO.turnCount then
        DUO.turn = 3 - DUO.turn
        count = itemCount(LIST[DUO.turn].item)
    end
    local pick = LIST[DUO.turn]
    local other = LIST[3 - DUO.turn]
    local function missing(b) return not b.model and itemCount(b.item) < 1 end
    if missing(other) and not missing(pick) then
        DUO.turn, pick, count = 3 - DUO.turn, other, itemCount(other.item)
    end
    -- no mob of this type alive (respawning): take the other type right away
    local function hasMob(name)
        local root = getMobsRoot()
        local folder = root and root:FindFirstChild(ISLAND)
        for _, m in ipairs(folder and folder:GetChildren() or {}) do
            if m.Name == name and isAliveModel(m) then return true end
        end
        return false
    end
    local alt = LIST[3 - DUO.turn]
    if not hasMob(pick.mob) and hasMob(alt.mob) then
        DUO.turn, pick, count = 3 - DUO.turn, alt, itemCount(alt.item)
    end
    DUO.turnCount = count
    DUO.farmMob = pick.mob

    -- 3) fall back to a direct fight when dragging does not work
    local fight
    local farming = currentTarget and currentTarget.Name == DUO.farmMob
    for _, b in ipairs(LIST) do
        local m = b.model
        local part = m and getMobPart(m)
        local hum = part and m:FindFirstChildOfClass("Humanoid")
        if hum then
            if not b.hp or hum.Health < b.hp or not (farming or b.direct) then b.hpAt = tick() end
            b.hp = hum.Health
            local o = owns(part)
            if not b.direct then
                -- not ours (or no damage for 6s): go to the boss to grab it
                if (farming and o == false and tick() - (b.since or 0) > 2) or tick() - b.hpAt > 6 then
                    if o == nil and b.home then part.CFrame = b.home end -- undo a client-only move
                    b.direct, b.since = true, tick()
                    b.grabs = (b.grabs or 0) + 1
                end
            else
                -- grabbed: drag it again. After 3 failed grabs keep fighting it for 20s before retrying
                local wait = (b.grabs or 0) > 3 and 20 or (o == true and 1 or 5)
                if o ~= false and tick() - b.since > wait then
                    if wait == 20 then b.grabs = 0 end
                    b.direct, b.since, b.hpAt = false, tick(), tick()
                end
            end
            if b.direct and not fight then fight = m end
        end
    end
    DUO.fight = fight

    local char = LP.Character
    local isl = char and char:GetAttribute("Island")
    if not fight and type(isl) == "string" and isl ~= ISLAND and tick() - DUO.lastIslandTp > 5 then
        DUO.lastIslandTp = tick()
        goToIsland(ISLAND)
    end

    local parts = {}
    for _, b in ipairs(LIST) do
        parts[#parts + 1] = ("%s: %s (%s %d)"):format(b.name,
            not b.model and "waiting" or b.direct and "direct fight" or "dragging", b.item, itemCount(b.item))
    end
    if not DUO.stopped then status(table.concat(parts, " | ") .. " | farming " .. DUO.farmMob) end
end

task.spawn(function()
    while alive do
        task.wait(0.05)
        if DUO.enabled then
            local ok, err = pcall(step)
            if not ok then status("Error: " .. tostring(err)); task.wait(1) end
        end
    end
end)
end
do
-- ================= AUTO GODZILLA + KAIJU HATCHLING =================
-- Farms Kaiju Hatchling and pulls all of them to one spot; sticks to Godzilla while it is alive.
local MOB, ISLAND = "Kaiju Hatchling", "Kaiju Island"
local boss, anchor, grab, grabUntil, lastScan, lastTp = nil, nil, nil, 0, 0, 0
local mobs, visited, partsOf = {}, setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

function GZ.reset()
    boss, anchor, grab, mobs, lastScan = nil, nil, nil, {}, 0
    GZ.fight, GZ.lastMsg = nil, nil
end

local function owns(part)
    if not isnetworkowner then return nil end
    local ok, res = pcall(isnetworkowner, part)
    if ok then return res end
end

local function noCollide(model)
    local list = partsOf[model]
    if not list then
        list = {}
        for _, p in ipairs(model:GetDescendants()) do
            if p:IsA("BasePart") then list[#list + 1] = p end
        end
        partsOf[model] = list
    end
    for _, p in ipairs(list) do p.CanCollide = false end
end

local function scan()
    lastScan, mobs, boss = tick(), {}, nil
    local root = getMobsRoot()
    for _, m in ipairs(root and root:GetDescendants() or {}) do
        if (m.Name == MOB or m.Name == "Godzilla") and m:IsA("Model") and isAliveModel(m) and getMobPart(m) then
            if m.Name == MOB then mobs[#mobs + 1] = m else boss = m end
        end
    end
end

local function physics()
    if not GZ.enabled or raidFarmActive then return end
    if sethiddenproperty then pcall(sethiddenproperty, LP, "SimulationRadius", 1e9) end
    -- the giant body pushed the character away from the target, so skills never fired: no collisions
    if LP.Character then noCollide(LP.Character) end
    local bossPart = boss and boss.Parent and getMobPart(boss)
    if bossPart then noCollide(boss) end
    local spot = bossPart and bossPart.Position or anchor
    if not spot then return end
    for _, m in ipairs(mobs) do
        local part = m.Parent and m ~= grab and getMobPart(m)
        if part and isAliveModel(m) and (part.Position - spot).Magnitude < 500 and owns(part) ~= false then
            noCollide(m)
            part.CFrame = CFrame.new(spot)
            part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
            m:FindFirstChildOfClass("Humanoid").WalkSpeed = 0
        end
    end
end
table.insert(conns, RunService.Stepped:Connect(function() pcall(physics) end))
table.insert(conns, RunService.Heartbeat:Connect(function() pcall(physics) end))

local function step()
    if tick() - lastScan > 0.2 or (boss and not isAliveModel(boss)) then scan() end

    -- gather spot (no boss): kept fixed until the group there is dead
    if anchor then
        local near = false
        for _, m in ipairs(mobs) do
            local part = m.Parent and getMobPart(m)
            if part and (part.Position - anchor).Magnitude < 25 then near = true; break end
        end
        if not near then anchor = nil end
    end
    if not anchor and currentTarget and currentTarget.Name == MOB and isAliveModel(currentTarget) then
        local part = getMobPart(currentTarget)
        anchor = part and part.Position
    end

    -- a hatchling we do not own cannot be pulled: visit it for a moment, then pull it in
    if boss then
        grab = nil
    else
        if grab and (tick() > grabUntil or not isAliveModel(grab)) then grab = nil end
        if not grab and isnetworkowner and anchor then
            for _, m in ipairs(mobs) do
                local part = m.Parent and getMobPart(m)
                if part and owns(part) == false and tick() - (visited[m] or 0) > 8 then
                    grab, grabUntil, visited[m] = m, tick() + 0.7, tick()
                    break
                end
            end
        end
    end
    GZ.fight = boss or grab

    local char = LP.Character
    local isl = char and char:GetAttribute("Island")
    if not boss and #mobs == 0 and type(isl) == "string" and isl ~= ISLAND and tick() - lastTp > 5 then
        lastTp = tick()
        goToIsland(ISLAND)
    end

    local msg = (boss and "Godzilla + " or "Farming ") .. #mobs .. " " .. MOB
    if GZ.setStatus and msg ~= GZ.lastMsg then GZ.lastMsg = msg; GZ.setStatus(msg) end
end

task.spawn(function()
    while alive do
        task.wait(0.05)
        if GZ.enabled then pcall(step) end
    end
end)
end
do
-- ================= AUTO GRIMOIRES =================
-- Crafting = System.Grimoire:FireServer("<Name> Grimoire"). Missing materials are farmed on their island
-- (Black Orb / Holy Fragment have no auto farm: the loop stops there). A grimoire that is already crafted
-- cannot be enabled: ownership is checked first and the craft itself is verified by the orbs being consumed.
do
    local RECIPES = {
        ["Water Grimoire"]     = { {"Blue Orb", 150}, {"Holy Fragment", 10} },
        ["Wind Grimoire"]      = { {"Green Orb", 150}, {"Holy Fragment", 15} },
        ["Fire Grimoire"]      = { {"Red Orb", 150}, {"Green Orb", 50}, {"Holy Fragment", 20} },
        ["Diamond Grimoire"]   = { {"Blue Orb", 150}, {"Diamond Orb", 150}, {"Holy Fragment", 30} },
        ["Dark Grimoire"]      = { {"Dark Orb", 150}, {"Black Orb", 50}, {"Holy Fragment", 30} },
        ["Lightning Grimoire"] = { {"Blue Orb", 250}, {"Lightning Orb", 150}, {"Holy Fragment", 40} },
        ["Yuno Grimoire"]      = { {"Wind Orb", 250}, {"Green Orb", 500}, {"Holy Fragment", 300} },
        ["Asta Grimoire"]      = { {"Black Orb", 250}, {"Dark Orb", 500}, {"Demon Orb", 150} },
    }
    GR.recipes = RECIPES
    local FARM = { -- material -> island + mob
        ["Blue Orb"]      = { island = "Rock Island",   mob = "Sonic" },
        ["Green Orb"]     = { island = "Rock Island",   mob = "Green Lantern" },
        ["Red Orb"]       = { island = "Rock Island",   mob = "Spiderman" },
        ["Diamond Orb"]   = { island = "Clover Island", mob = "Diamond Knight" },
        ["Dark Orb"]      = { island = "Dark Island",   mob = "Darkness man" },
        ["Lightning Orb"] = { island = "Clover Island", mob = "Lightning Knight" },
        ["Wind Orb"]      = { island = "Clover Island", mob = "Wind Knight" },
        ["Demon Orb"]     = { island = "Clover Island", mob = "Dark Knight" },
    }
    local NO_AUTO = { ["Black Orb"] = true, ["Holy Fragment"] = true }

    local function grStatus(m) if m ~= GR.lastMsg then GR.lastMsg = m; if GR.setStatus then GR.setStatus(m) end end end

    local function resolveMobName(name) -- the game's capitalisation may differ ("Darkness man" / "Darkness Man")
        local mr = getMobsRoot()
        if mr then
            local low = name:lower()
            for _, m in ipairs(mr:GetDescendants()) do
                if m:IsA("Model") and m.Name:lower() == low then return m.Name end
            end
        end
        return name
    end

    -- Ownership (verified in the scan): Player.AlreadyBuy.Grimoire["<Name> Grimoire"] is a BoolValue, true once
    -- crafted. A press on an OWNED grimoire equips/unequips it, so we must never fire the remote for one.
    -- Returns true / false, or nil when the flag cannot be read (then nothing is fired).
    local function owned(name)
        local ab = LP:FindFirstChild("AlreadyBuy")
        local folder = ab and ab:FindFirstChild("Grimoire")
        local v = folder and folder:FindFirstChild(name)
        if v and v:IsA("BoolValue") then return v.Value == true end
        return nil
    end
    GR.owned = owned

    local function total(recipe)
        local n = 0
        for _, m in ipairs(recipe) do n += itemCount(m[1]) end
        return n
    end

    local function stop(msg)
        grStatus(msg)
        GR.enabled = false; GR.farmMob = nil; currentTarget = nil
        if GR.turnOff then GR.turnOff() end
    end

    local function grStep()
        local recipe = RECIPES[GR.selected]
        if not recipe then return end
        local own = owned(GR.selected)
        if own == nil then stop("Cannot read whether " .. GR.selected .. " is crafted - Auto blocked for safety"); return end
        if own then stop("You already own " .. GR.selected .. " - Auto blocked"); return end

        -- missing materials: farm the first one that has an auto farm; Black Orb / Holy Fragment are skipped
        -- (you get those yourself) and never block the rest.
        local farmable, farmHave, unsupported = nil, 0, nil
        for _, m in ipairs(recipe) do
            local h = itemCount(m[1])
            if h < m[2] then
                if NO_AUTO[m[1]] then
                    unsupported = unsupported or ("%s %d/%d"):format(m[1], h, m[2])
                elseif not farmable then
                    farmable, farmHave = m, h
                end
            end
        end
        if farmable then
            local f = FARM[farmable[1]]
            if not f then GR.farmMob = nil; grStatus("No farm source for " .. farmable[1]); return end
            GR.farmMob = resolveMobName(f.mob)
            grStatus(("Farming %s for %s (%d/%d)%s"):format(f.mob, farmable[1], farmHave, farmable[2],
                unsupported and (" | you still need: " .. unsupported) or ""))
            local isl = LP.Character and LP.Character:GetAttribute("Island")
            if type(isl) == "string" and isl ~= f.island and tick() - GR.lastIslandTp > 5 then
                GR.lastIslandTp = tick()
                goToIsland(f.island) -- also moves the hold point, so nothing pulls us back
            end
            return
        end
        if unsupported then
            -- only materials without auto farm are missing: wait here (not stopping) until you have them
            GR.farmMob = nil
            grStatus("Waiting for you to get: " .. unsupported .. " (no auto farm for it)")
            return
        end

        -- everything is there: craft once and check that the materials were really consumed
        GR.farmMob = nil
        local sys = ReplicatedStorage:FindFirstChild("System")
        local remote = sys and sys:FindFirstChild("Grimoire")
        if not remote then stop("Grimoire remote not found"); return end
        local before = total(recipe)
        grStatus("Crafting " .. GR.selected .. "...")
        pcall(function() remote:FireServer(GR.selected) end) -- one packet, exactly what the GUI sends
        local t = tick()
        repeat task.wait(0.2) until total(recipe) < before or tick() - t > 4
        if total(recipe) < before then
            stop(GR.selected .. " crafted!")
        else
            stop(GR.selected .. ": server did not craft it (already crafted?) - stopped")
        end
    end

    task.spawn(function()
        while alive do
            task.wait(0.5)
            if GR.enabled then
                local ok, err = pcall(grStep)
                if not ok then grStatus("Error: " .. tostring(err)) end
            end
        end
    end)
end

end
do
-- ================= AUTO STORE LOOP =================
task.spawn(function()
    while alive do
        task.wait(STORE.interval)
        if STORE.enabled then pcall(storeOnce) end
    end
end)

end
do
-- ================= ISLAND TELEPORT LIST REFRESH =================
task.spawn(function()
    while alive and task.wait(3) do
        if not tpDropdown then continue end
        local names = getIslandNames()
        local changed = #names ~= #lastIslandNames
        if not changed then
            for i = 1, #names do
                if names[i] ~= lastIslandNames[i] then changed = true; break end
            end
        end
        if changed then
            lastIslandNames = names
            pcall(function() tpDropdown:Refresh(names) end)
        end
    end
end)

end
do
-- ================= WEAPON LIST REFRESH =================
local lastWeaponList = {}
task.spawn(function()
    while alive and task.wait(2) do
        local labels, map = CONFIG.WT.labels()
        local changed = (#labels ~= #lastWeaponList) or CONFIG.WT.dirty
        if not changed then
            for i = 1, #labels do
                if labels[i] ~= lastWeaponList[i] then changed = true; break end
            end
        end
        if changed and weaponDropdown then
            CONFIG.WT.dirty = false
            lastWeaponList = labels
            CONFIG.WT.map = map
            -- keep only selected weapons that still exist; map their names to the new labels
            local nameToLabel = {}
            for l, n in pairs(map) do nameToLabel[n] = l end
            local saved, savedLabels = {}, {}
            for _, n in ipairs(CONFIG.WeaponNames) do
                if nameToLabel[n] then table.insert(saved, n); table.insert(savedLabels, nameToLabel[n]) end
            end
            CONFIG.WeaponNames = saved
            refreshingWeapons = true
            pcall(function() weaponDropdown:Refresh(labels) end)
            pcall(weaponDropdown.Set, savedLabels) -- re-apply the selection (UI only)
            refreshingWeapons = false
        end
    end
end)

end
do
-- ================= AUTO SKILLS (all selected weapons) =================
-- What the scan logs + decompiled client code showed:
--  * The game's own key handler (GUIHandle) only works for the LAST tool added to the
--    character and is reset whenever any Tool leaves the character, so pressing keys
--    after swapping weapons does nothing. => we do NOT press keys; we send the skill
--    packet ourselves through the game's SkillBridge: {"Skill", key, CFrame}.
--  * The packet has no weapon name. The SERVER casts the skill of the first Tool it
--    sees in the character (re-ordering Tools only on the client changes nothing).
--  * Tool attribute Z/X/C/V == true means that skill is on cooldown.
--    Character attribute Skilling == true while a skill animation is playing.
-- So: cast every ready skill of the weapon that is currently first; when it has nothing
-- ready, move ONLY that first weapon out and back in (it goes to the back of the line)
-- until the next weapon is first. No weapon is ever swapped for a single cast.
local SKILL_ORDER = { "Z", "X", "C", "V" }
local lastTry = {}
local lastDbg, lastCast = "", "-"

local SkillBridge
pcall(function()
    local mod = ReplicatedStorage:FindFirstChild("Modules")
    mod = mod and mod:FindFirstChild("BridgeNet2")
    if mod then SkillBridge = require(mod).ReferenceBridge("SkillBridge") end
end)
local SkillFolder = ReplicatedStorage:FindFirstChild("Skill")

local function dbg(msg)
    msg = msg .. "\nLast cast: " .. lastCast
    if msg == lastDbg then return end
    lastDbg = msg
    if skillDbg then pcall(function() skillDbg:SetContent(msg) end) end
end

local function sendSkill(key)
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    -- aim the skill at the current farm target (the packet's CFrame is the cast origin/direction)
    local aim = hrp.CFrame
    local tp = currentTarget and currentTarget.Parent and getMobPart(currentTarget)
    if tp then
        local v = tp.Position - hrp.Position
        if v.Magnitude > 0.5 then
            local up = (math.abs(v.Unit.Y) > 0.99) and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
            aim = CFrame.lookAt(hrp.Position, tp.Position, up)
        end
    end
    local packet = { "Skill", key, aim }
    if SkillBridge then
        if pcall(function() SkillBridge:Fire(packet) end) then return true end
    end
    -- fallback: raw BridgeNet2 packet (identifier "\2" was seen in the log)
    local bn = ReplicatedStorage:FindFirstChild("BridgeNet2")
    local remote = bn and bn:FindFirstChild("dataRemoteEvent")
    if remote then
        return pcall(function() remote:FireServer({ packet, "\2" }) end)
    end
    return false
end

local function toolHasKey(tool, key)
    if not SkillFolder then return true end
    local f = SkillFolder:FindFirstChild(tool.Name)
    return f ~= nil and f:FindFirstChild(key) ~= nil
end

local function firstHeldTool()
    local char = LP.Character
    if not char then return nil end
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") then return c end
    end
    return nil
end

local function heldSkillTools()
    local char = LP.Character
    local list = {}
    if not char then return list end
    local want = (#CONFIG.WeaponNames > 0) and selectedSet() or nil
    local first = firstHeldTool()
    if first and (not want or want[first.Name]) then table.insert(list, first) end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t ~= first and (not want or want[t.Name]) then
            table.insert(list, t)
        end
    end
    return list
end

-- The server uses the FIRST Tool in the Character for skills. To make `target` first, move
-- every tool that sits before it out to the Backpack and back in ONE batch (they end up after
-- the others). The old one-tool-at-a-time rotation cycled through every other weapon when 3-4
-- were held, which made weapons swap back and forth.
local function rotateTo(target, char, bp)
    for _ = 1, 3 do
        local order = {}
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("Tool") then table.insert(order, c) end
        end
        local idx = table.find(order, target)
        if not idx then return false end
        if idx == 1 then return true end
        local before = {}
        for i = 1, idx - 1 do table.insert(before, order[i]) end
        for _, t in ipairs(before) do t.Parent = bp end
        task.wait(0.15)
        for _, t in ipairs(before) do t.Parent = char end
        task.wait(0.1)
        if firstHeldTool() == target then return true end
    end
    return firstHeldTool() == target
end

local function castSkill(tool, key, char, bp)
    if firstHeldTool() ~= tool then
        skillLock = true
        pcall(rotateTo, tool, char, bp)
        skillLock = false
        if firstHeldTool() ~= tool then return "could not reorder" end
    end
    sendSkill(key)
    local t0 = tick()
    repeat
        task.wait()
        if tool:GetAttribute(key) == true then return "OK" end
    until tick() - t0 > 0.12
    return "sent"
end

local function castAlone(tool, key, char, bp, doneFn)
    skillLock = true
    local others, result = {}, "no response"
    pcall(function()
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("Tool") and c ~= tool then table.insert(others, c); c.Parent = bp end
        end
        if tool.Parent ~= char then tool.Parent = char end
        task.wait(0.25)
        sendSkill(key)
        local t0 = tick()
        local limit = doneFn and 1.5 or 0.6
        repeat
            task.wait()
            if doneFn then
                if doneFn() then result = "OK"; break end
            elseif tool:GetAttribute(key) == true or char:GetAttribute("Skilling") == true then
                result = "OK"; break
            end
        until tick() - t0 > limit
    end)
    for _, o in ipairs(others) do
        if o.Parent == bp then o.Parent = char end
    end
    skillLock = false
    return result
end

-- ---------- Auto Transform (one cast per weapon, never spammed) ----------
-- match = lowercase substring of the Tool name. stateAttrs = optional Character/Tool attribute names
-- that are true while transformed (fill in after running the transform scanner).
local TRANSFORMS = {
    { match = "spoh",    key = "F", stateAttrs = { "SPOH" } }, -- SPOH transform on F
    { match = "alucard", key = "F", stateAttrs = { "Alucard" } },
    { match = "gohan",   key = "V", stateAttrs = {} },
    { match = "von joestar", key = "F", stateAttrs = { "TUSK" } }, -- verified: Character attr TUSK false -> true
	{ match = "gear5",   key = "Z", stateAttrs = { "Gear5" },   absentOff = true },
    { match = "gyutaro", key = "F", stateAttrs = { "Gyutaro" }, absentOff = true },
    { match = "boros",   key = "Z", stateAttrs = { "Boros" },   absentOff = true }, -- transform on Z (state attribute name not verified)
}
local transformDone = setmetatable({}, { __mode = "k" }) -- Tool -> true (cast OK this life)
local transformTries = setmetatable({}, { __mode = "k" }) -- Tool -> failed attempts (max 3)

-- Known weapons first (table above). Unknown weapons are auto-detected with the pattern verified on
-- Alucard: the Character has a boolean attribute named exactly like the Tool (false = not transformed).
-- Its transform key is F when the weapon has an F skill (Skill folder), otherwise it is not guessed.
local autoInfoCache = {}
local function transformInfo(tool, char)
    local n = tool.Name:lower()
    for _, t in ipairs(TRANSFORMS) do
        if n:find(t.match, 1, true) then return t end
    end
    if char and typeof(char:GetAttribute(tool.Name)) == "boolean" then
        local c = autoInfoCache[tool.Name]
        if not c then
            local f = SkillFolder and SkillFolder:FindFirstChild(tool.Name)
            local key = (not f or f:FindFirstChild("F")) and "F" or false
            c = { key = key, stateAttrs = {} }
            autoInfoCache[tool.Name] = c
        end
        if c.key then return c end
    end
end

-- Verified (Alucard scan): Character attribute "<WeaponName>" is false before the transform and
-- true after it. Other weapons are assumed to follow the same pattern (attribute = Tool name).
-- Returns isTransformed, attributeFound
local function transformState(tool, info, char)
    local names = { tool.Name }
    for _, a in ipairs(info.stateAttrs) do table.insert(names, a) end
    local found = false
    for _, a in ipairs(names) do
        local v = char:GetAttribute(a)
        if v == nil then v = tool:GetAttribute(a) end
        if v ~= nil then
            found = true
            if v == true then return true, true end
        end
    end
	if info.absentOff then return false, true end -- attribute missing = not transformed yet
    if found then return false, true end
    return transformDone[tool] == true, false -- no state attribute: fall back to "cast once"
end

local rrName, rrUsed = nil, {} -- round-robin weapon turn state
task.spawn(function()
    while alive do
        task.wait()
        if not isHackRunning() then
            dbg((CONFIG.AutoFarm or CONFIG.AutoBoss) and "Waiting: no target (respawning / not found)" or "Waiting: Auto Farm / Auto Boss is OFF")
            continue
        end

        local anyEnabled = false
        for _, n in ipairs(SKILL_ORDER) do
            if CONFIG.Skills[n].enabled then anyEnabled = true; break end
        end
        if not anyEnabled and not CONFIG.AutoTransform then dbg("Waiting: no Auto Skills toggle is ON"); continue end

        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local bp = getBackpack()
        if not (char and hum and hrp and bp) or hum.Health <= 0 then
            table.clear(transformDone); table.clear(transformTries)
            dbg("Waiting: character not ready"); continue
        end

        -- only cast once we are standing on the target (otherwise the skill whiffs)
        local tp = currentTarget and currentTarget.Parent and getMobPart(currentTarget)
        if not tp or (tp.Position - hrp.Position).Magnitude > (tonumber(CONFIG.FarmDistance) or 6) + (GZ.enabled and 150 or 15) then
            dbg("Waiting: not on the target yet")
            continue
        end

        local tools = heldSkillTools()
        if #tools == 0 then dbg("Waiting: no weapon is held"); continue end

        if CONFIG.AutoTransform then
            local did = false
            for _, t in ipairs(tools) do
                local info = transformInfo(t, char)
                local on, hasAttr = false, false
                if info then on, hasAttr = transformState(t, info, char) end
                if on then transformTries[t] = nil end
                if info and not on
                    and (transformTries[t] or 0) < 3 and t:GetAttribute(info.key) ~= true then
                    skillWindowUntil = tick() + 0.6
                    dbg("Transforming: " .. t.Name .. " [" .. info.key .. "]")
                    local res = castAlone(t, info.key, char, bp, hasAttr and function() return (transformState(t, info, char)) end or nil)
                    lastCast = string.format("%s [%s] -> %s (transform)", t.Name, info.key, res)
                    if hasAttr then
                        -- wait for the game to flip the state attribute (max 1.5s) instead of re-casting
                        local t0 = tick()
                        repeat task.wait(0.1) until transformState(t, info, char) or tick() - t0 > 1.5
                        if not transformState(t, info, char) then transformTries[t] = (transformTries[t] or 0) + 1 end
                    elseif res == "OK" then
                        transformDone[t] = true
                    else
                        transformTries[t] = (transformTries[t] or 0) + 1
                    end
                    did = true
                    break
                end
            end
            if did then task.wait(0.3); continue end
        end
        if not anyEnabled then dbg("Waiting: no Auto Skills toggle is ON"); continue end

        local byName, names = {}, {}
        for _, t in ipairs(tools) do
            if not byName[t.Name] then byName[t.Name] = t; table.insert(names, t.Name) end
        end
        -- fixed turn order = the order the weapons were selected in the dropdown (up to 4)
        local order = {}
        for _, n in ipairs(CONFIG.WeaponNames) do
            if byName[n] then table.insert(order, n) end
        end
        if #order == 0 then order = names end

        local now = tick()
        local function readyKey(tool, usedSet)
            local tinfo = CONFIG.AutoTransform and transformInfo(tool, char)
            for _, k in ipairs(SKILL_ORDER) do
                if CONFIG.Skills[k].enabled and not (tinfo and tinfo.key == k) -- transform key is never spammed
                    and toolHasKey(tool, k) and tool:GetAttribute(k) ~= true
                    and not (usedSet and usedSet[k]) then
                    local id = tool.Name .. "|" .. k
                    if not lastTry[id] or now - lastTry[id] >= 0.1 then return k end
                end
            end
        end

        -- round-robin: a weapon's "turn" casts each ready skill once; then the turn passes to the
        -- next weapon in order, so weapons 3 and 4 always get their turn (no ping-pong between two)
        if not byName[rrName] then rrName, rrUsed = order[1], {} end
        local pickTool = byName[rrName]
        local pickKey = readyKey(pickTool, rrUsed)
        if not pickKey then
            local start = table.find(order, rrName) or 0
            for i = 1, #order do
                local name = order[((start + i - 1) % #order) + 1]
                local t = byName[name]
                local k = t and readyKey(t, nil)
                if k then
                    rrName, rrUsed = name, {}
                    pickTool, pickKey = t, k
                    break
                end
            end
        end
        if not pickKey then dbg("Waiting: all enabled skills are on cooldown (" .. #order .. " weapons held)"); continue end

        -- remove the "Skilling" block: send skills as soon as they are ready, without waiting for boss/animation
        skillWindowUntil = tick() + 0.1
        local casted = 0
        for _ = 1, 4 do -- fire every ready skill of this weapon back-to-back in one turn
            local k = readyKey(pickTool, rrUsed)
            if not k then break end
            lastTry[pickTool.Name .. "|" .. k] = tick()
            rrUsed[k] = true
            local res = castSkill(pickTool, k, char, bp)
            lastCast = string.format("%s [%s] -> %s", pickTool.Name, k, res)
            casted += 1
        end
        dbg(string.format("Casting: %s (%d skills, %d weapons held)", pickTool.Name, casted, #order))
    end
end)

;(function() -- own function scope: the main chunk is out of local registers (limit 200)
-- ================= AUTO GUARANTEE =================
-- NPC "Guarantee" opens PlayerGui.MainGui.GUARANTEE. Every item frame Main.<Item> shows a progress
-- text "cur/max" (e.g. Golden Ball "1/30"); it can be claimed once cur >= max.
-- Claim = ReplicatedStorage.System.Guarantee:FireServer("<Item>") (what the item's Buy button sends).
local GUA = { enabled = false, selected = {}, delay = 1.2, resend = 3, last = {}, dropdown = nil, status = nil, count = 0, sent = "-" }

local function guaStatus(m) if GUA.status then pcall(GUA.status, m) end end

local function guaMain()
    local pg = LP:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("MainGui")
    local g = main and main:FindFirstChild("GUARANTEE")
    return g and g:FindFirstChild("Main")
end

local function guaItems()
    local list = {}
    local m = guaMain()
    if not m then return list end
    for _, f in ipairs(m:GetChildren()) do
        local buy = f:FindFirstChild("Buy", true)
        if buy and buy:IsA("GuiButton") then table.insert(list, f.Name) end
    end
    table.sort(list)
    return list
end

-- verified by scan: Main.<Item>.Frame.TextLabel1 = "<cur>/<max> Boss Kill" (or "Crafted"), kept up to
-- date by the game even while the GUI is closed; claiming resets the value (LP.Guarantee.<Key>) to 0
local function guaProgress(name)
    local m = guaMain()
    local f = m and m:FindFirstChild(name)
    local lbl = f and f:FindFirstChild("TextLabel1", true)
    if not (lbl and lbl:IsA("TextLabel")) then return end
    local a, b = lbl.Text:match("(%d+)%s*/%s*(%d+)")
    if a then return tonumber(a), tonumber(b) end
end

local function guaClaim(name)
    local sys = ReplicatedStorage:FindFirstChild("System")
    local r = sys and sys:FindFirstChild("Guarantee")
    if not r then return false end
    return pcall(function() r:FireServer(name) end)
end

local function guaStep()
    local pool = #GUA.selected > 0 and GUA.selected or guaItems()
    local rows = {}
    for _, n in ipairs(pool) do
        local cur, max = guaProgress(n)
        if cur and max and max > 0 then table.insert(rows, { n = n, cur = cur, max = max }) end
    end
    table.sort(rows, function(x, y) return x.cur / x.max > y.cur / y.max end) -- closest to done first
    for _, r in ipairs(rows) do
        if r.cur >= r.max and tick() - (GUA.last[r.n] or 0) > GUA.resend then
            GUA.last[r.n] = tick()
            if guaClaim(r.n) then
                GUA.count += 1
                GUA.sent = r.n
                task.wait(GUA.delay)
            end
        end
    end
    local lines = {}
    for i, r in ipairs(rows) do
        if i > 8 then table.insert(lines, string.format("... +%d more", #rows - 8)); break end
        table.insert(lines, string.format("%s: %d/%d%s", r.n, r.cur, r.max, r.cur >= r.max and " READY" or ""))
    end
    guaStatus(string.format("Last claimed: %s (total %d)\n%s", GUA.sent, GUA.count, table.concat(lines, "\n")))
end

task.spawn(function()
    while alive do
        task.wait(1)
        if GUA.enabled then pcall(guaStep) end
    end
end)

if not IN_RAID_MAP then
    local page = tabOther:CreatePage("Guarantee")
    local gl = page:CreateSection("🎁 Guarantee", "Left")
    local gr = page:CreateSection("📊 Progress", "Right")
    local gPara = gr:Paragraph({Title = "Guarantee", Content = "OFF"})
    GUA.status = function(m) pcall(function() gPara:SetContent(m) end) end

    local first = guaItems()
    local EMPTY = {"(open the NPC once, then Refresh)"}
    GUA.dropdown = gl:Dropdown({Title = "Items (empty = all)", Options = #first > 0 and first or EMPTY, Multi = true, Value = {}, Callback = function(sel)
        if type(sel) ~= "table" then return end
        local copy = {}
        for _, n in ipairs(sel) do if n:sub(1, 1) ~= "(" then table.insert(copy, n) end end
        GUA.selected = copy -- the library passes the same table every time, so copy it
    end})
    gl:Button({Title = "Refresh item list", Callback = function()
        local items = guaItems()
        pcall(function() GUA.dropdown:Refresh(#items > 0 and items or EMPTY) end)
        guaStatus("Items found: " .. #items)
    end})
    gl:Toggle({Title = "Auto Claim (when cur/max is full)", Id = "GUA_ENABLED", Value = false, Callback = function(v)
        GUA.enabled = v
        if not v then guaStatus("OFF") end
    end})
    gl:Button({Title = "Check / claim now", Callback = function() task.spawn(guaStep) end})
end
end)()

end
do
-- ================= ANTI AFK =================
-- Roblox kicks after 20 min without input (LocalPlayer.Idled): disable the default handlers, then fake input.
do
    if getconnections then
        pcall(function()
            for _, c in ipairs(getconnections(LP.Idled)) do
                if c.Disable then c:Disable() end
            end
        end)
    end
    local VU = game:GetService("VirtualUser")
    table.insert(conns, LP.Idled:Connect(function()
        pcall(function()
            VU:CaptureController()
            VU:ClickButton2(Vector2.new(0, 0))
        end)
    end))
end

end
do
-- ================= AUTO FARM ITEMS =================
-- Boss drops come live from System.BossDropInfo (the same call the boss HP bar makes).
-- Normal mobs have no drop info there, so only the known material -> mob pairs are listed.
if not IN_RAID_MAP then
    local BOSSES = { "Speed", "Doraemon", "Akaza", "Itachi", "Clover Man", "Vergil", "Spaceship", "Godzilla",
        "Crimson", "Ragna", "Jotaro", "Giorno", "WoU", "Homelander", "Gyutaro", "Flashy Flash", "Sukuna", "Aizen",
        "Kokushibo", "Sung Jinwoo", "Okarun", "Modulo Yuji" }
    local MOB_DROPS = { -- item, mob, island
        { "Blue Orb", "Sonic", "Rock Island" }, { "Green Orb", "Green Lantern", "Rock Island" },
        { "Red Orb", "Spiderman", "Rock Island" }, { "Diamond Orb", "Diamond Knight", "Clover Island" },
        { "Dark Orb", "Darkness man", "Dark Island" }, { "Lightning Orb", "Lightning Knight", "Clover Island" },
        { "Wind Orb", "Wind Knight", "Clover Island" }, { "Demon Orb", "Dark Knight", "Clover Island" },
        { "Time Orb", "DIO Guard", "Event Island" }, { "Golden Orb", "Passione Member", "Colosseum Island" },
        { "Stand Arrow", "Morioh Student", "Morioh Island" }, { "Summon Orb", "Summoner", "City Island" },
        { "Temp V", "Supes", "USA Island" }, { "Brother Head", "Daki", "Halloween Island" },
        { "Gun Bullet", "Armed Man", "Silver Island" }, { "Silver Ingot", "Dragon", "Silver Island" },
    }
    local sources, asked, dropdown, para, lastList, lastMsg = {}, {}, nil, nil, "", nil

    local function status(m) if para and m ~= lastMsg then lastMsg = m; para:SetContent(m) end end

    local function addSource(item, mob, chance, island)
        local list = sources[item] or {}
        sources[item] = list
        list[#list + 1] = { mob = mob, chance = chance, island = island }
        table.sort(list, function(a, b) return (a.chance or 0) > (b.chance or 0) end)
    end
    for _, d in ipairs(MOB_DROPS) do addSource(d[1], d[2], nil, d[3]) end

    local function query(name)
        if asked[name] then return end -- 0 is truthy in Lua: empty answers are not asked again
        local sys = ReplicatedStorage:FindFirstChild("System")
        local remote = sys and sys:FindFirstChild("BossDropInfo")
        if not remote then return end
        local ok, list = pcall(remote.InvokeServer, remote, name)
        if not ok then return end -- retry on the next pass
        asked[name] = type(list) == "table" and #list or 0
        for _, d in ipairs(type(list) == "table" and list or {}) do
            if d.Name and d.Kind ~= "Title" then addSource(d.Name, name, d.Chance) end
        end
    end

    local function refreshList()
        local names = {}
        for item in pairs(sources) do names[#names + 1] = item end
        table.sort(names)
        local key = table.concat(names, "|")
        if key ~= lastList and dropdown then
            lastList = key
            ITEM.refreshing = true
            pcall(function() dropdown:Refresh(names) end)
            ITEM.refreshing = false
        end
    end

    local function aliveMobs()
        local found, root = {}, getMobsRoot()
        for _, m in ipairs(root and root:GetDescendants() or {}) do
            if m:IsA("Model") and isAliveModel(m) and getMobPart(m) then found[m.Name:lower()] = m.Name end
        end
        return found
    end

    local function setTarget(name)
        if name == ITEM.target then return end
        ITEM.target = name
        if not bossLocked then currentTarget = nil end
    end

    -- ask the server about every mob that is currently loaded
    local function queryLoaded()
        for _, real in pairs(aliveMobs()) do query(real) end
    end

    local function step()
        if #ITEM.selected == 0 then setTarget(nil); status("Select at least one item."); return end
        local found = aliveMobs()
        -- best alive boss (server drop data), then best normal mob (known pairs)
        local boss, mob
        for _, item in ipairs(ITEM.selected) do -- selection order = priority
            for _, s in ipairs(sources[item] or {}) do
                if s.island then
                    mob = mob or { s = s, item = item }
                elseif not boss and found[s.mob:lower()] then
                    boss = { s = s, item = item }
                end
            end
        end

        -- keep the current target: no switching while it still gives a selected item
        local cur = ITEM.pick
        if cur then
            local wanted = table.find(ITEM.selected, cur.item) ~= nil
            local alive_ = found[cur.s.mob:lower()] ~= nil
            if not wanted or (not cur.s.island and not alive_) or (cur.s.island and boss) then cur = nil end
        end
        if not cur then
            -- prefer a normal mob type that is alive right now
            if mob and not found[mob.s.mob:lower()] then
                for _, item in ipairs(ITEM.selected) do
                    for _, s in ipairs(sources[item] or {}) do
                        if s.island and found[s.mob:lower()] then mob = { s = s, item = item }; break end
                    end
                    if found[mob.s.mob:lower()] then break end
                end
            end
            cur = boss or mob
            ITEM.pick = cur
            ITEM.lastIslandTp = 0
        end
        if not cur then
            setTarget(nil)
            status("Waiting for a boss that drops the selected items.")
            return
        end

        -- like Auto Farm: the mob name stays fixed, so we wait at the spot while it respawns
        local s, real = cur.s, found[cur.s.mob:lower()]
        setTarget(real or (ITEM.target and ITEM.target:lower() == s.mob:lower() and ITEM.target) or s.mob)
        if real then
            status(s.chance and ("%s from %s (%.2f%%)"):format(cur.item, real, s.chance) or (cur.item .. " from " .. real))
            return
        end
        status("Waiting for " .. s.mob .. " (" .. cur.item .. ")")
        local here = LP.Character and LP.Character:GetAttribute("Island")
        if s.island and here ~= s.island and tick() - ITEM.lastIslandTp > 30 then
            ITEM.lastIslandTp = tick()
            goToIsland(s.island)
        end
    end

    local userSelected
    CONFIG.farmItem = function(name) -- used by Auto Rank; nil = stop and restore the user's choice
        if name then
            userSelected = userSelected or ITEM.selected
            ITEM.selected, ITEM.pick, ITEM.enabled = { name }, nil, true
        else
            ITEM.selected, userSelected = userSelected or ITEM.selected, nil
            ITEM.enabled, ITEM.pick, ITEM.target = false, nil, nil
            currentTarget, bossLocked, farmEngaged = nil, false, false
        end
    end

    local page = ITEM.page
    local s1 = page:CreateSection("🎁 Auto Farm Items", "Left")
    para = s1:Paragraph({Title = "Item status", Content = "Loading drop list..."})
    dropdown = s1:Dropdown({Title = "Select items", Options = {}, Multi = true, Value = {}, Callback = function(v)
        if ITEM.refreshing or type(v) ~= "table" then return end
        ITEM.selected = table.clone(v)
        ITEM.pick = nil
    end})
    s1:Toggle({Title = "Auto Farm Items", Id = "ITEM_ENABLED", Value = false, Callback = function(v)
        ITEM.enabled = v
        if not v then ITEM.pick = nil; ITEM.target = nil; currentTarget = nil; bossLocked = false; farmEngaged = false end
    end})

    task.spawn(function()
        for _, name in ipairs(BOSSES) do query(name) end
        refreshList()
        status("Drop list ready.")
    end)
    task.spawn(function()
        while alive do
            task.wait(5)
            pcall(function() queryLoaded(); refreshList() end)
        end
    end)
    task.spawn(function()
        while alive do
            task.wait(0.5)
            if ITEM.enabled then
                local ok, err = pcall(step)
                if not ok then status("Error: " .. tostring(err)) end
            end
        end
    end)
end

end
do
-- ===================== AUTO RANK SILVER (Bronze -> Silver) =====================
local HttpService = game:GetService("HttpService")
local STATE_FILE = "MarvenRiz_AutoRank.json"
local SCRIPT_URL = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/ScriptALL/Jood%20Piece.lua" -- reloaded after a map change
local NEED = 5
local NOLOAD_FILE = "MarvenRiz_NoAutoLoad.txt" -- content "1" = do not reload / resume after a map change
local function noLoad()
    local ok, v = pcall(function() return isfile and isfile(NOLOAD_FILE) and readfile(NOLOAD_FILE) == "1" end)
    return ok and v == true
end
local R = { active = false, test = true, sim = 0, base = 0, skipBoss = false, holySim = -1, holyBase = 0,
    mode = "silver", rushN = 10, force = "none", spend = false, sixRaided = false }
local para, queued
local bossFarm -- defined in the Gold section

local function status(m)
    local full = R.unsup and (m .. "\n" .. R.unsup) or m
    if para and full ~= R.msg then R.msg = full; para:SetContent(full) end
end

local function save()
    if writefile then
        pcall(writefile, STATE_FILE, HttpService:JSONEncode({ active = R.active, test = R.test, sim = R.sim, base = R.base, skipBoss = R.skipBoss,
            mode = R.mode, rushN = R.rushN, force = R.force, spend = R.spend, kind = R.kind, sixBase = R.sixBase, sixBudget = R.sixBudget,
            sixNeed = R.sixNeed, sixAtOpen = R.sixAtOpen, sixRaided = R.sixRaided,
            goal = R.goal, tkAtOpen = R.tkAtOpen, bpAtOpen = R.bpAtOpen, rpAtOpen = R.rpAtOpen, bpRate = R.bpRate, rpRate = R.rpRate, rItem = R.rItem, rCost = R.rCost, sel = R.sel, t = os.time() }))
    end
end
pcall(function()
    local d = HttpService:JSONDecode(readfile(STATE_FILE))
    R.test, R.sim, R.base, R.skipBoss = d.test, d.sim, d.base, d.skipBoss
    R.mode, R.rushN, R.force, R.spend = d.mode or "silver", d.rushN or 10, d.force or "none", d.spend == true
    R.kind, R.sixBase, R.sixBudget, R.sixNeed, R.sixAtOpen, R.sixRaided = d.kind, d.sixBase, d.sixBudget, d.sixNeed, d.sixAtOpen, d.sixRaided == true
    R.goal, R.tkAtOpen, R.bpAtOpen, R.rpAtOpen, R.bpRate, R.rpRate = d.goal, d.tkAtOpen, d.bpAtOpen, d.rpAtOpen, d.bpRate, d.rpRate
    R.rItem, R.rCost, R.sel = d.rItem, d.rCost, d.sel
    if d.mode == "gold" then R.mode, R.sel = "auto", "Gold" end -- old saves
    -- resume only a fresh run (reloaded by queue_on_teleport after a map change)
    R.active = d.active == true and (os.time() - (d.t or 0)) < 900 and not noLoad()
end)
R.test, R.sim, R.skipBoss, R.force, R.spend = false, 0, false, "none", false -- test options removed from the UI

local function fingers() -- test mode: simulated start amount + what was really gained since ON
    local n = itemCount("Sukuna Finger")
    if R.test then return R.sim + math.max(0, n - R.base) end
    return n
end

local function queueReload()
    local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if noLoad() then return true end -- auto-load disabled: nothing is queued
    if queued or not q then return q ~= nil end
    queued = true
    q(([[
        repeat task.wait() until game:IsLoaded()
        local ok, off = pcall(function() return isfile and isfile(%q) and readfile(%q) == "1" end)
        if ok and off then return end
        if game.PlaceId == %.0f or game.PlaceId == %.0f then task.wait(3); loadstring(game:HttpGet(%q))() end
    ]]):format(NOLOAD_FILE, NOLOAD_FILE, CASTLE.RAID_PLACE, CASTLE.MAIN_PLACE, SCRIPT_URL))
    return true
end

local function farm(on, mob)
    if on then
        CONFIG.AutoFarm = true
        setTargetMobName(mob or "Red Orc")
    elseif R.farming then
        CONFIG.AutoFarm, currentTarget, farmEngaged = false, nil, false
    end
    R.farming = on
end

local function holyCount()
    local n = itemCount("Holy Fragment")
    if R.test and R.holySim >= 0 then return R.holySim + math.max(0, n - R.holyBase) end
    return n
end

local function stopHoly()
    if R.holy and CONFIG.farmItem then CONFIG.farmItem(nil) end
    R.holy = false
end

-- farm every mob/boss that drops Holy Fragment; hop islands while none is alive
local function holyStep(n)
    if not R.holy then
        for _, m in pairs(BOSSAUTO) do if m.isOn() then m.off() end end
        CONFIG.AutoFarm, CONFIG.AutoBoss, currentTarget = false, false, nil
        R.bossOn, R.bossFailed = false, false
        farm(false)
        R.holy, R.idleSince = true, tick()
        CONFIG.farmItem("Holy Fragment")
    end
    if ITEM.pick then
        R.idleSince = tick()
    elseif tick() - R.idleSince > 10 then
        local names = getIslandNames()
        if #names > 0 then
            R.island = (R.island or 0) % #names + 1
            goToIsland(names[R.island])
        end
        R.idleSince = tick()
    end
    status(("Farming Holy Fragment %d/25 | %s"):format(n, ITEM.pick and ITEM.pick.s.mob or "searching"))
end

local function stopStages()
    stopHoly()
    if bossFarm then bossFarm(false) end
    if R.bossOn and BOSSAUTO.SB then BOSSAUTO.SB.off() end
    if R.luOn and BOSSAUTO.LU then BOSSAUTO.LU.off() end
    R.luOn = false
    farm(false)
    if R.opening and CONFIG.openRaid then CONFIG.openRaid(false) end
    if R.raiding and CONFIG.raidOn then CONFIG.raidOn(false) end
    R.bossOn, R.bossFailed, R.opening, R.raiding = false, false, false, false
    R.orbFarm, R.idleAt = false, nil
end

local function finish(msg)
    stopStages()
    R.active = false
    save()
    status(msg)
end

local function rankUp()
    local ls, data, inv = LP:FindFirstChild("leaderstats"), LP:FindFirstChild("Data"), LP:FindFirstChild("InvData")
    local function num(f, n) local v = f and f:FindFirstChild(n); return v and tonumber(v.Value) or 0 end
    local gems, bp, holy = num(data, "Gems"), num(data, "BP"), num(inv, "Holy Fragment")
    local info = ("Gems %d/1500 | BP %d/50 | Holy %d/25"):format(gems, bp, holy)
    if R.test then return finish("[TEST] Enough Sukuna Finger. RankUp NOT sent. " .. info) end
    if gems < 1500 or bp < 50 or holy < 25 then return finish("Enough Sukuna Finger but missing: " .. info) end
    local rank = ls and ls:FindFirstChild("Rank")
    if not (rank and rank.Value == "Bronze") then return finish("Rank is not Bronze") end
    ReplicatedStorage.System.RankUp:FireServer()
    finish("RankUp sent (Bronze -> Silver)")
end

local function leaveRaid()
    if R.leaving then return end
    R.leaving = true
    queueReload() -- the queue from the main map was used up entering the raid: queue again so the script reloads back in the main map
    save()
    task.spawn(function()
        task.wait(3) -- let RankUp / drops reach the server
        for i = 1, 3 do
            status("Leaving raid map... (" .. i .. "/3)")
            pcall(function() game:GetService("TeleportService"):Teleport(CASTLE.MAIN_PLACE, LP) end)
            task.wait(10)
        end
        R.leaving = false
        status("Could not leave the raid map")
    end)
end

-- ===================== AUTO RANK UP GOLD (Gold -> Platinum) =====================
-- needs: Six Eye x2, Gokumonkyo x1, 5000 Gems, 350 BP, 75 Holy Fragment
local BOSS_ALL = { "Speed", "Doraemon", "Rune User1", "Rune User2", "Rune User3", "Key Man", "Beast Warriors",
    "Cloud Pirate", "Akaza", "Itachi", "Clover Man", "Vergil", "Spaceship" }
local RP_COST = 30 -- Raid Point per Six Eye
local BP_PER_TICKET = 45 -- one Rush gives about 45-60 BP: plan with the low end so it is never short
-- rank -> what the rank up needs (Gems / BP / Holy Fragment + items); next = the rank you get
local REQ = {
    Bronze   = { gems = 1500,  bp = 50,   holy = 25,  next = "Silver",   items = { ["Sukuna Finger"] = 5 } },
    Silver   = { gems = 2500,  bp = 150,  holy = 50,  next = "Gold",     items = { ["Sukuna Finger"] = 10, ["Instakill Sword"] = 2 } },
    Gold     = { gems = 5000,  bp = 350,  holy = 75,  next = "Platinum", items = { ["Six Eye"] = 2, Gokumonkyo = 1 } },
    Platinum = { gems = 10000, bp = 500,  holy = 100, next = "Diamond",  items = { ["Sukuna Finger"] = 15, Gokumonkyo = 2 } },
    Diamond  = { gems = 15000, bp = 1500, holy = 125, next = "Immortal", items = { Hogyoku = 20 } },
    Immortal = { gems = 25000, bp = 3000, holy = 150, next = "Radiant",  items = { ["Six Eye"] = 6, ["Aizen Sword"] = 4 } },
    Radiant  = { gems = 30000, bp = 5000, holy = 200, next = "Glorious", items = { ["UI Core"] = 5, ["Sun God Fruit"] = 5 } },
}
-- own table = one local register (the chunk is close to the 200 local limit)
local RK = {
    SUPPORTED = { ["Sun God Fruit"] = true, ["Sukuna Finger"] = true, ["Instakill Sword"] = true, ["Six Eye"] = true, Gokumonkyo = true, Hogyoku = true, ["UI Core"] = true },
    ITEM_FOR = { Finger = "Sukuna Finger", Instakill = "Instakill Sword", Hogyoku = "Hogyoku", SixEye = "Six Eye", Goku = "Gokumonkyo", UI = "UI Core", Sun = "Sun God Fruit" },
    ORDER = { "Gems", "BP", "Holy", "Finger", "Instakill", "Hogyoku", "SixEye", "Goku", "UI", "Sun" },
    UI_BP = 5000, -- BP per UI Core (Rush points)
    SUN_COST = 25000, -- Sun Tokens (Data.SunTokens) per Sun God Fruit
    RUSH_BATCH = 100, -- max Rush Tickets farmed before each Rush raid (big BP goals are done in several raids)
}

local function num(folder, name)
    local f = LP:FindFirstChild(folder)
    local v = f and f:FindFirstChild(name)
    return v and tonumber(v.Value) or 0
end

local function npcPos(name, fallback)
    local f = Workspace:FindFirstChild("NPC")
    local n = f and f:FindFirstChild(name)
    if n then
        local ok, pos = pcall(npcPosition, n)
        if ok and pos then return pos end
    end
    return fallback
end

local function tpTo(pos)
    local root = getMyRoot()
    if not root then return false end
    holdCFrame = nil
    root.AssemblyLinearVelocity = Vector3.zero
    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 6))
    return true
end

local function ensureIsland(name)
    local isl = LP.Character and LP.Character:GetAttribute("Island")
    if isl ~= name and tick() - (R.lastTp or 0) > 5 then
        R.lastTp = tick()
        goToIsland(name)
    end
end

-- remote that costs something (craft / buy / claim): blocked in Test mode unless "allow spending" is on
local function spend(label, fn)
    if R.test and not R.spend then status("[TEST] would " .. label .. " (spending is off)"); return false end
    status(label)
    pcall(fn)
    return true
end

bossFarm = function(on)
    if on and not R.gBoss then
        for _, m in pairs(BOSSAUTO) do if m.isOn() then m.off() end end
        CONFIG.AutoFarm, currentTarget = false, nil
        R.prevBoss = CONFIG.BossNames
        CONFIG.BossNames = table.clone(BOSS_ALL)
        CONFIG.AutoBoss = true
        lastBossSelection, lastBossName = "", nil
        R.gBoss = true
    elseif not on and R.gBoss then
        CONFIG.AutoBoss, CONFIG.BossNames = false, R.prevBoss or {}
        currentTarget, bossLocked, farmEngaged = nil, false, false
        R.gBoss = false
    end
end

local function short(stage, req)
    if R.test and R.force ~= "none" then return stage == R.force end -- test: only the forced stage is "missing"
    if stage == "Gems" then return num("Data", "Gems") < req.gems end
    if stage == "BP" then return num("Data", "BP") < req.bp end
    if stage == "Holy" then return itemCount("Holy Fragment") < req.holy end
    local item = RK.ITEM_FOR[stage]
    local want = item and req.items[item]
    return want ~= nil and itemCount(item) < want
end

-- Rush Ticket loop: farm Chinese Warrior until R.rushN tickets, open the Rush gate, raid until out of tickets
local function rushLoop(goal)
    if R.opening then return status("Opening Rush gate...") end
    local tickets, bp = itemCount("Rush Ticket"), num("Data", "BP")
    -- smart plan: tickets = missing BP / learned BP per ticket (first run uses the textbox value)
    local need = math.max(1, math.ceil(math.max(0, goal - bp) / BP_PER_TICKET))
    if tickets >= math.min(need, RK.RUSH_BATCH) then
        farm(false)
        queueReload()
        R.kind, R.opening, R.goal, R.tkAtOpen, R.bpAtOpen = "Rush", true, goal, tickets, bp
        save()
        CONFIG.openRaid(true, "Rush")
        return status("Opening Rush gate...")
    end
    farm(true, "Chinese Warrior")
    ensureIsland("Rush Island")
    status(("Farming Chinese Warrior | Rush Ticket %d/%d | BP %d/%d%s"):format(tickets, math.min(need, RK.RUSH_BATCH), bp, goal,
        (" | ~%d BP/ticket"):format(BP_PER_TICKET)))
end

-- items that are not automated yet, e.g. "Hogyoku 0/20" (reported in the status, never blocks the other stages)
function RK.unsupported(req)
    local list = {}
    for name, n in pairs(req.items) do
        local have = itemCount(name)
        if not RK.SUPPORTED[name] and have < n then list[#list + 1] = ("%s %d/%d"):format(name, have, n) end
    end
    table.sort(list)
    return #list > 0 and ("Not supported yet: " .. table.concat(list, ", ")) or nil
end

-- NPC Guarantee progress, read from the GUI the game keeps up to date: Main.<Item>.Frame.TextLabel1 = "cur/max ..."
function RK.gua(item)
    local pg = LP:FindFirstChild("PlayerGui")
    local g = pg and pg:FindFirstChild("MainGui")
    g = g and g:FindFirstChild("GUARANTEE")
    local m = g and g:FindFirstChild("Main")
    local f = m and m:FindFirstChild(item)
    local lbl = f and f:FindFirstChild("TextLabel1", true)
    if lbl and lbl:IsA("TextLabel") then
        local a, b = lbl.Text:match("(%d+)%s*/%s*(%d+)")
        if a then return tonumber(a), tonumber(b) end
    end
end

function RK.gTxt(item)
    local cur, max = RK.gua(item)
    return cur and (" | Guarantee %d/%d"):format(cur, max) or ""
end

-- claim from the Guarantee when it is ready (remote only, no NPC trip, so it also works while fighting)
function RK.claim(item)
    local cur, max = RK.gua(item)
    if not (cur and max and max > 0 and cur >= max) or tick() - (R.claimAt or 0) < 4 then return end
    R.claimAt = tick()
    if spend(("claim %s from Guarantee (%d/%d)"):format(item, cur, max), function()
        ReplicatedStorage.System.Guarantee:FireServer(item)
    end) then task.wait(0.5) end
end

function RK.sbOff()
    if R.bossOn and BOSSAUTO.SB then BOSSAUTO.SB.off() end
    R.bossOn = false
end

-- Summon route: needs 1 main orb (Curse Orb for Sukuna / Hollow Orb for Aizen) + 1 Summon Orb.
-- No main orb -> not used. No Summon Orb -> farm Summoner on City Island, then summon again.
-- returns true while this route is busy this tick
function RK.bossRoute(spec)
    local boss, orb = spec.boss, spec.orb
    if tick() < (R.bossBadUntil or 0) then return false end
    local main, summon = itemCount(orb), itemCount("Summon Orb")
    if R.bossOn and not SB.enabled then -- Auto Boss Summon paused itself: no boss spawned in 30s
        R.bossOn, R.bossBadUntil = false, tick() + 60
        return false
    end
    if R.bossOn and SB.selected == boss and SB.find() ~= nil then
        R.idleAt = nil
        status(("Fighting %s | %s %d | Summon Orb %d | %s %d/%d%s"):format(boss, orb, main, summon, spec.item, itemCount(spec.item), spec.want, RK.gTxt(spec.item)))
        return true
    end
    if R.bossOn then
        if main >= 1 and summon >= 1 then
            R.idleAt = nil
            status(("Waiting for %s to spawn | %s %d | Summon Orb %d"):format(boss, orb, main, summon))
            return true
        end
        R.idleAt = R.idleAt or tick() -- the game takes the orbs a moment before the boss appears
        if tick() - R.idleAt < 4 then return true end
        RK.sbOff()
    end
    R.idleAt = nil
    if main < 1 then -- no main orb (Auto only runs while you own it)
        if R.orbFarm then farm(false); R.orbFarm = false end
        return false
    end
    if summon < 1 then
        R.orbFarm = true
        farm(true, "Summoner")
        ensureIsland("City Island")
        status(("%s: farming Summon Orb (Summoner, City Island) | %s %d | %s %d/%d%s"):format(boss, orb, main, spec.item, itemCount(spec.item), spec.want, RK.gTxt(spec.item)))
        return true
    end
    farm(false)
    R.orbFarm = false
    for _, m in pairs(BOSSAUTO) do if m.isOn() then m.off() end end
    CONFIG.AutoFarm, CONFIG.AutoBoss, currentTarget = false, false, nil
    BOSSAUTO.SB.on(boss)
    R.bossOn = true
    status("Summoning " .. boss)
    return true
end

-- RaidShop entry names are the game's own (Six Eye = "Six Eye2"): the known one, then entries next to
-- "Six Eye2" that contain the item name, then the item name itself. Every try is verified, the working one is kept.
function RK.shopKeys(item, key)
    R.shopKey = R.shopKey or {}
    if R.shopKey[item] then return { R.shopKey[item] } end
    local list, seen = {}, {}
    local function add(k) if k and not seen[k] then seen[k] = true; list[#list + 1] = k end end
    add(key)
    for _, root in ipairs({ ReplicatedStorage, LP:FindFirstChild("PlayerGui") }) do
        for _, d in ipairs(root and root:GetDescendants() or {}) do
            if d.Name == "Six Eye2" and d.Parent then
                for _, sib in ipairs(d.Parent:GetChildren()) do
                    if sib.Name:lower():find(item:lower(), 1, true) then add(sib.Name) end
                end
            end
        end
    end
    add(item); add(item .. "2")
    return list
end

function RK.buy(item, qty, key, cur)
    cur = cur or "RP"
    for _, k in ipairs(RK.shopKeys(item, key)) do
        local before, curBefore = itemCount(item), num("Data", cur)
        pcall(function() ReplicatedStorage.System.RaidShop:FireServer(k, qty) end)
        local t = tick()
        repeat task.wait(0.25) until itemCount(item) > before or num("Data", cur) < curBefore or tick() - t > 2
        if itemCount(item) > before or num("Data", cur) < curBefore then
            R.shopKey[item], R.buyFail = k, 0
            return true
        end
    end
    R.buyFail = (R.buyFail or 0) + 1
    return false
end

-- Raid Point route: buy with Raid Point when enough, otherwise farm only the Raid Tickets still needed
-- (missing Raid Point / learned RP per ticket), open the gate, raid, leave as soon as enough
function RK.rpStage(spec)
    if R.opening then return status("Opening Raid gate...") end
    local have = itemCount(spec.item)
    local need = math.max(1, spec.want - have)
    local tickets, rp = itemCount("Raid Ticket"), num("Data", "RP")
    if (R.buyFail or 0) >= 3 then
        return finish(("Cannot buy %s with Raid Point: shop entry not found (send me a RaidShop scan)"):format(spec.item))
    end
    local can = math.min(need, math.floor(rp / spec.cost))
    if can >= 1 then
        if R.test and not R.spend then return status(("[TEST] would buy %s x%d (Raid Point %d)"):format(spec.item, can, rp)) end
        farm(false)
        tpTo(npcPos("RPNPC", Vector3.new(188.1, 18.8, 498.1)))
        task.wait(0.5)
        spend(("buy %s x%d (Raid Point %d)"):format(spec.item, can, rp), function() RK.buy(spec.item, can, spec.key) end)
        task.wait(1)
        return
    end
    local missing = spec.cost * need - rp
    local tNeed = math.max(1, math.ceil(missing / (R.rpRate or 1)))
    if tickets < tNeed then
        farm(true) -- Red Orc drops Raid Ticket
        ensureIsland("Ninja Island")
        return status(("%s %d/%d | Raid Point %d/%d | farming Raid Ticket %d/%d%s"):format(spec.item, have, spec.want, rp, spec.cost * need, tickets, tNeed, RK.gTxt(spec.item)))
    end
    farm(false)
    queueReload()
    R.kind, R.sixBase, R.sixBudget, R.sixNeed, R.sixAtOpen, R.rpAtOpen, R.rItem, R.rCost, R.opening = "Raid", tickets, tNeed, need, have, rp, spec.item, spec.cost, true
    save()
    CONFIG.openRaid(true, "Raid")
    status(("%s %d/%d | opening Raid (~%d tickets for %d Raid Point)"):format(spec.item, have, spec.want, tNeed, missing))
end

-- routes in order: Guarantee -> boss summon (if you own the orb) -> Raid Point
function RK.itemStage(spec)
    if spec.claim then RK.claim(spec.item) end
    if spec.boss and RK.bossRoute(spec) then return end
    RK.rpStage(spec)
end

function RK.fingerStage(req)
    RK.itemStage({ item = "Sukuna Finger", want = req.items["Sukuna Finger"] or 1, cost = 5, boss = "Sukuna", orb = "Curse Orb", claim = true })
end
function RK.instakillStage(req) -- Raid Point only (no Aizen boss any more)
    RK.itemStage({ item = "Instakill Sword", want = req.items["Instakill Sword"] or 1, cost = 15, claim = true })
end
-- Hogyoku: Aizen boss while you own a Hollow Orb (Guarantee is checked every tick, also while fighting),
-- no Hollow Orb -> Raid Point route (20 Raid Point per Hogyoku)
function RK.hogyokuStage(req)
    RK.itemStage({ item = "Hogyoku", want = req.items["Hogyoku"] or 1, cost = 20, key = "Hogyoku", boss = "Aizen", orb = "Hollow Orb", claim = true })
end
-- BP still needed for the missing UI Core (5000 BP each)
function RK.uiBP(req)
    local want = req.items["UI Core"]
    return want and math.max(0, want - itemCount("UI Core")) * RK.UI_BP or 0
end
-- UI Core: Rush raids for BP, then buy at the BP shop (5000 BP each), keeping the BP the rank up needs
function RK.uiStage(req)
    if R.opening then return status("Opening Rush gate...") end
    local item = "UI Core"
    local have = itemCount(item)
    local need = math.max(1, (req.items[item] or 1) - have)
    local bp = num("Data", "BP")
    if (R.buyFail or 0) >= 3 then
        return finish("Cannot buy UI Core with BP: shop entry not found (send me a BP shop scan)")
    end
    local can = math.min(need, math.floor(math.max(0, bp - req.bp) / RK.UI_BP))
    if can >= 1 then
        farm(false)
        tpTo(npcPos("BPShop", Vector3.new(661.6, 15.3, 1639.5)))
        task.wait(0.5)
        spend(("buy UI Core x%d (BP %d)"):format(can, bp), function() RK.buy(item, can, "UI Core", "BP") end)
        task.wait(1)
        return
    end
    rushLoop(RK.UI_BP * need + req.bp)
end
-- Sun God Fruit: buy at the Sun Shop with Sun Tokens (25000 each). Not enough tokens -> Auto Boss Luffy (Gear5)
-- (summons with 1 Sun + 1 Cloud, no Sun/Cloud -> fights Cloud Pirate by itself) until the tokens are there
function RK.sunStage(req)
    local item = "Sun God Fruit"
    local have = itemCount(item)
    local need = math.max(1, (req.items[item] or 1) - have)
    local tokens = num("Data", "SunTokens")
    if (R.buyFail or 0) >= 3 then
        return finish("Cannot buy Sun God Fruit with Sun Tokens: shop entry not found (send me a scan)")
    end
    local can = math.min(need, math.floor(tokens / RK.SUN_COST))
    if can >= 1 then
        if R.luOn then BOSSAUTO.LU.off(); R.luOn = false end
        farm(false)
        tpTo(npcPos("SunShop", Vector3.new(-2485.6, 10.7, 119.0)))
        task.wait(0.5)
        for _ = 1, can do
            if not spend(("buy Sun God Fruit (Sun Tokens %d)"):format(num("Data", "SunTokens")), function()
                RK.buy(item, 1, "Sun God Fruit", "SunTokens")
            end) then break end
            task.wait(0.5)
        end
        return
    end
    if not R.luOn then
        for _, m in pairs(BOSSAUTO) do if m.isOn() then m.off() end end
        CONFIG.AutoFarm, CONFIG.AutoBoss, currentTarget = false, false, nil
        BOSSAUTO.LU.on()
        R.luOn = true
    end
    status(("Sun God Fruit %d/%d | Sun Tokens %d/%d | Sun %d | Cloud %d | Luffy (Gear5) boss"):format(
        have, req.items[item] or 1, tokens, RK.SUN_COST * need, itemCount("Sun"), itemCount("Cloud")))
end

function RK.sixStage(req)
    RK.itemStage({ item = "Six Eye", want = req.items["Six Eye"] or 1, cost = RP_COST, key = "Six Eye2" })
end

local function gokuStage(req)
    local gems = num("Data", "Gems")
    local bpBuy = 2500 + req.bp -- 2500 for the item + the BP kept for the rank up
    if itemCount("Blindfold") >= 2 and itemCount("Curse Energy") >= 50 and gems >= 2500 then
        local t = Workspace:FindFirstChild("Crafting Table")
        tpTo(t and t.Position or Vector3.new(15.6, 24.6, 203.6))
        task.wait(0.4)
        spend("craft Gokumonkyo (10% success)", function() ReplicatedStorage.System.CraftItem:FireServer("Gokumonkyo") end)
        return
    end
    local g = LP:FindFirstChild("Guarantee")
    local crafted = g and g:FindFirstChild("Gokumonkyo")
    if crafted and crafted.Value >= 15 then
        tpTo(npcPos("GuaranteeNPC", Vector3.new(-35.3, 22.3, 143.5)))
        task.wait(0.5)
        spend("claim Gokumonkyo from Guarantee", function() ReplicatedStorage.System.Guarantee:FireServer("Gokumonkyo") end)
        return
    end
    local bp = num("Data", "BP")
    if bp >= bpBuy then
        tpTo(npcPos("BPShop", Vector3.new(661.6, 15.3, 1639.5)))
        task.wait(0.5)
        spend("buy Gokumonkyo (2500 BP)", function() ReplicatedStorage.System.RaidShop:FireServer("Gokumonkyo", 1) end)
        return
    end
    rushLoop(bpBuy)
end

local STAGES = {
    Gems = function(req)
        bossFarm(true)
        status(("Gems %d/%d | farming bosses"):format(num("Data", "Gems"), req.gems))
    end,
    BP = function(req) rushLoop(req.bp + RK.uiBP(req)) end,
    Holy = function(req)
        bossFarm(true)
        if not R.holy then R.holy, R.idleSince = true, tick(); CONFIG.farmItem("Holy Fragment") end
        if ITEM.pick or bossLocked or currentTarget then
            R.idleSince = tick()
        elseif tick() - R.idleSince > 10 then
            local names = getIslandNames()
            if #names > 0 then
                R.island = (R.island or 0) % #names + 1
                goToIsland(names[R.island])
            end
            R.idleSince = tick()
        end
        status(("Holy Fragment %d/%d | bosses + drop mobs"):format(itemCount("Holy Fragment"), req.holy))
    end,
    Finger = RK.fingerStage,
    Instakill = RK.instakillStage,
    Hogyoku = RK.hogyokuStage,
    SixEye = RK.sixStage,
    Goku = gokuStage,
    UI = RK.uiStage,
    Sun = RK.sunStage,
}

local function learnRate() -- measure points gained per ticket spent in this raid, used to plan the next one
    if R.kind == "Raid" then
        local used, gain = (R.sixBase or 0) - itemCount("Raid Ticket"), num("Data", "RP") - (R.rpAtOpen or 0)
        if used >= 1 and gain > 0 then R.rpRate = gain / used end
    end
end

local function leaveNow(msg)
    if CONFIG.raidOn then CONFIG.raidOn(false) end
    R.raiding = false
    learnRate()
    if R.kind == "Raid" then R.sixRaided = true end
    R.kind = nil
    save()
    status(msg)
    leaveRaid()
end

local function goldRaid()
    if R.leaving then return end
    if not R.raiding and CONFIG.raidOn then R.raiding = true; CONFIG.raidOn(true) end
    local raid = Workspace:FindFirstChild("Raid")
    local ended = raid and raid:GetAttribute("End") == true
    if R.kind == "Rush" then
        local tk, bp, goal = itemCount("Rush Ticket"), num("Data", "BP"), R.goal or 350
        if not (R.test and R.force ~= "none") and bp >= goal then return leaveNow(("BP goal reached (%d/%d) - leaving"):format(bp, goal)) end
        if ended and tk < 1 then return leaveNow("Rush tickets used up - leaving") end
        return status(("Rush raid | Rush Ticket %d | BP %d/%d"):format(tk, bp, goal))
    elseif R.kind == "Raid" then
        local item, cost = R.rItem or "Six Eye", R.rCost or RP_COST
        local gain = itemCount(item) - (R.sixAtOpen or 0)
        local used = (R.sixBase or 0) - itemCount("Raid Ticket")
        local remain, rp = (R.sixNeed or 1) - gain, num("Data", "RP")
        if remain <= 0 then return leaveNow(("Got enough %s - leaving"):format(item)) end
        if not (R.test and R.force ~= "none") and rp >= cost * remain then
            return leaveNow(("Raid Point enough (%d/%d) - leaving"):format(rp, cost * remain))
        end
        if ended and used >= (R.sixBudget or 30) then return leaveNow("Raid ticket budget used - leaving") end
        return status(("%s raid | still need %d | Raid Point %d/%d | tickets used %d/%d"):format(item, remain, rp, cost * remain, used, R.sixBudget or 30))
    end
    status("Raiding (no Gold task attached)")
end

local function goldRankUp(rankName)
    local nextName = REQ[rankName] and REQ[rankName].next or "?"
    if R.test then return finish(("[TEST] all %s requirements met - RankUp NOT sent"):format(rankName)) end
    local ls = LP:FindFirstChild("leaderstats")
    local rank = ls and ls:FindFirstChild("Rank")
    if not (rank and rank.Value == rankName) then return finish("Rank is not " .. rankName) end
    ReplicatedStorage.System.RankUp:FireServer()
    finish(("RankUp sent (%s -> %s)"):format(rankName, nextName))
end

local function goldStep()
    if CONFIG.AutoRoll then CONFIG.AutoRoll = false end -- Auto Random Chance spends Gems
    if IN_RAID_MAP then return goldRaid() end
    local rankName = (R.sel and R.sel ~= "auto") and R.sel or nil -- the rank picked in the dropdown, or the rank you have
    if not rankName then
        local ls = LP:FindFirstChild("leaderstats")
        local rk = ls and ls:FindFirstChild("Rank")
        rankName = rk and rk.Value
        if not rankName then return status("Waiting for rank data") end
    end
    local req = REQ[rankName]
    if not req then return finish(rankName .. ": no rank-up requirements (max rank or unknown)") end
    if not R.test then
        local rk = LP:FindFirstChild("leaderstats") and LP.leaderstats:FindFirstChild("Rank")
        if rk and rk.Value ~= rankName then return finish(("Your rank is %s, not %s - pick the right rank"):format(tostring(rk.Value), rankName)) end
    end
    R.unsup = RK.unsupported(req)
    local stage
    for _, st in ipairs(RK.ORDER) do
        if short(st, req) then stage = st break end
    end
    if not stage then
        stopStages()
        if R.unsup then return finish(rankName .. ": only items without Auto are missing - nothing to do") end
        return goldRankUp(rankName)
    end
    if R.stage ~= stage then
        stopStages()
        R.stage = stage
    end
    STAGES[stage](req)
end

local function step()
    if R.mode == "gold" or R.mode == "auto" then return goldStep() end
    if not R.test then
        local ls = LP:FindFirstChild("leaderstats")
        local rank = ls and ls:FindFirstChild("Rank")
        if not rank then return status("Waiting for rank data") end
        if rank.Value ~= "Bronze" then return finish("Rank is " .. rank.Value .. " - turn on Test mode to try") end
    end
    if not IN_RAID_MAP then
        local holy = holyCount()
        if holy < 25 and CONFIG.farmItem then return holyStep(holy) end
        stopHoly()
    end
    local have = fingers()
    if have >= NEED then
        rankUp()
        if IN_RAID_MAP then leaveRaid() end
        return
    end
    local tickets, need = itemCount("Raid Ticket"), (NEED - have) * 5

    if IN_RAID_MAP then
        if not R.raiding and CONFIG.raidOn then R.raiding = true; CONFIG.raidOn(true) end
        return status(("Raiding | Sukuna Finger %d/%d"):format(have, NEED))
    end

    -- step 1: summon Sukuna until the game can not spawn it (SB pauses itself after 30s)
    if not R.bossFailed and not (R.test and R.skipBoss) then
        if not R.bossOn then
            for _, m in pairs(BOSSAUTO) do if m.isOn() then m.off() end end
            CONFIG.AutoFarm, CONFIG.AutoBoss, currentTarget = false, false, nil
            BOSSAUTO.SB.on("Sukuna")
            R.bossOn = true
        elseif not SB.enabled then
            R.bossFailed, R.bossOn = true, false
        end
        return status(("Step 1: Sukuna boss | Finger %d/%d"):format(have, NEED))
    end

    -- step 2: tickets from Red Orc, then open the raid gate
    if R.opening or tickets >= need then
        if not R.opening then
            farm(false)
            if not queueReload() then status("Executor has no queue_on_teleport") end
            R.opening = true
            CONFIG.openRaid(true)
        end
        return status(("Step 2: opening Raid | Finger %d/%d"):format(have, NEED))
    end
    farm(true)
    local isl = LP.Character and LP.Character:GetAttribute("Island")
    if isl ~= "Ninja Island" and tick() - (R.lastTp or 0) > 5 then
        R.lastTp = tick()
        goToIsland("Ninja Island")
    end
    status(("Step 2: farming Red Orc | Ticket %d/%d | Finger %d/%d"):format(tickets, need, have, NEED))
end

local page = tabMain:CreatePage("Auto Rank")
local s1 = page:CreateSection("🏅 Auto Rank Up", "Left")
local s2 = page:CreateSection("📊 Status", "Right")
local function turnOn(mode)
    if R.active then stopStages() end
    R.mode, R.active, R.stage = mode, true, nil
    R.base, R.holyBase = itemCount("Sukuna Finger"), itemCount("Holy Fragment")
    R.sixRaided = false
    R.unsup, R.bossBadUntil, R.buyFail = nil, nil, 0
    queueReload()
    save()
end
local function turnOff(mode)
    if not (R.active and R.mode == mode) then return end
    R.active = false
    stopStages()
    status("OFF")
    save()
end
local RANK_LABELS = { "Auto (current rank)" }
for _, rk in ipairs({ "Bronze", "Silver", "Gold", "Platinum", "Diamond", "Immortal", "Radiant" }) do
    RANK_LABELS[#RANK_LABELS + 1] = rk .. " -> " .. REQ[rk].next
end
local function selLabel()
    if not R.sel or R.sel == "auto" then return RANK_LABELS[1] end
    return R.sel .. " -> " .. (REQ[R.sel] and REQ[R.sel].next or "?")
end
s1:Dropdown({Title = "Rank up", NoConfig = true, Options = RANK_LABELS, Value = selLabel(), Callback = function(v)
    if type(v) == "table" then v = v[1] end
    v = tostring(v or "")
    R.sel = v:find("Auto", 1, true) and "auto" or v:match("^(%a+)")
    R.stage = nil
    if R.active then stopStages() end
    save()
end})
s1:Toggle({Title = "Auto-load after map change", Desc = "OFF = the script will not reload / resume Auto Rank by itself after you leave or rejoin a map (Auto Rank raids then need a manual re-execute)", NoConfig = true, Value = not noLoad(), Callback = function(v)
    if v == not noLoad() then return end
    if writefile then pcall(writefile, NOLOAD_FILE, v and "0" or "1") end
    if not v then
        R.active = false -- the saved run must not resume either
        stopStages()
        save()
        status("Auto-load OFF - Auto Rank stopped")
    end
end})
s1:Toggle({Title = "Auto Rank Up", NoConfig = true, Value = R.active and R.mode == "auto", Callback = function(v)
    if v then
        if R.active and R.mode == "auto" then return end
        turnOn("auto")
    else
        turnOff("auto")
    end
end})
para = s2:Paragraph({Title = "Auto Rank", Content = R.active and "Resuming..." or "OFF"})

task.spawn(function()
    task.wait(2) -- after the config autoload
    while alive do
        if R.active then
            if IN_RAID_MAP then queueReload() end -- also covers the game sending us back by itself
            local ok, err = pcall(step)
            if not ok then status("Error: " .. tostring(err)) end
            if tick() - (R.lastSave or 0) > 30 then R.lastSave = tick(); save() end -- keeps the resume stamp fresh
        end
        task.wait(1)
    end
end)
end
do
-- ================= MAP CULLING (keep only the area around you) =================
-- Far map pieces are moved out of Workspace (client side only, nothing is deleted) and put back when you get
-- near them. Protected, never touched: Mobs, NPC, Raid, characters, Terrain, anything with a ClickDetector /
-- ProximityPrompt (NPCs, fishing spots), SpawnLocations, and parts named raid/rush/gate/portal/spawn/tower.
-- Auto features: every island teleport restores the destination first, and any sudden jump of the character
-- (NPC trips, boss/mob teleports, respawn) restores the new area in the same frame.
MAPCULL = { enabled = false, radius = 900, status = "OFF" }
local M = MAPCULL
local SKIP = { Mobs = true, NPC = true, Raid = true, Camera = true, Terrain = true, SakuraIslandESP = true }
local KEYWORDS = { "raid", "rush", "gate", "portal", "spawn", "tower" }
local units, known = {}, setmetatable({}, { __mode = "k" })
local lastScan, lastFramePos = 0, nil

local function protectedName(n)
    n = n:lower()
    for _, k in ipairs(KEYWORDS) do
        if n:find(k, 1, true) then return true end
    end
    return false
end
local function interactive(i)
    return i:FindFirstChildWhichIsA("ClickDetector", true) ~= nil or i:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
end

local added = 0
local function addUnit(inst, pos, ext)
    known[inst] = true
    units[#units + 1] = { inst = inst, pos = pos, ext = ext, parent = inst.Parent, stashed = false }
    added += 1
    if added % 300 == 0 then task.wait() end
end

local function classify(inst)
    if known[inst] then return end
    if inst:IsA("Folder") then
        for _, c in ipairs(inst:GetChildren()) do classify(c) end
    elseif inst:IsA("Model") then
        if inst:FindFirstChildOfClass("Humanoid") then return end
        if protectedName(inst.Name) or interactive(inst) then known[inst] = true; return end
        local ok, size = pcall(inst.GetExtentsSize, inst)
        if not ok then return end
        if size.Magnitude > 600 then -- huge map model: split it into its children
            for _, c in ipairs(inst:GetChildren()) do classify(c) end
            return
        end
        local ok2, cf = pcall(inst.GetPivot, inst)
        if ok2 then addUnit(inst, cf.Position, size.Magnitude / 2) end
    elseif inst:IsA("BasePart") then
        if inst:IsA("Terrain") or inst:IsA("SpawnLocation") or protectedName(inst.Name) or interactive(inst) then known[inst] = true; return end
        local m = math.max(inst.Size.X, inst.Size.Y, inst.Size.Z)
        if m > 500 then known[inst] = true; return end -- huge ground piece: always kept
        addUnit(inst, inst.Position, m / 2)
    end
end

local function scan()
    for _, c in ipairs(Workspace:GetChildren()) do
        if not SKIP[c.Name] and not c:IsA("Camera") and not c:IsA("Terrain") then
            pcall(classify, c)
        end
    end
end

local function restore(u)
    local ok = pcall(function() u.inst.Parent = u.parent end)
    u.stashed = false
    return ok
end

local function update(center, sync)
    local R, n = M.radius, 0
    for _, u in ipairs(units) do
        local d = (u.pos - center).Magnitude - u.ext
        if u.stashed then
            if d < R then restore(u) end
        elseif d > R * 1.15 then
            local p = u.inst.Parent
            if p then
                u.parent = p
                u.inst.Parent = nil
                u.stashed = true
            end
        end
        n += 1
        if not sync and n % 500 == 0 then task.wait() end
    end
end

local function restoreAll()
    for _, u in ipairs(units) do
        if u.stashed then restore(u) end
    end
end

M.update, M.restoreAll = update, restoreAll
function M.set(on)
    M.enabled = on and true or false
    lastFramePos, lastScan, M.scanned = nil, 0, false
    if not M.enabled then
        restoreAll()
        M.status = "OFF"
    end
end

-- island teleports (Teleport button + every Auto feature that calls goToIsland): load the destination first
local origTeleport = teleportToIsland
teleportToIsland = function(name)
    if M.enabled and M.scanned then
        pcall(function()
            for _, it in ipairs(getIslandPoints()) do
                if it.name == name then update(it.pos, true); break end
            end
        end)
    end
    return origTeleport(name)
end

-- any sudden jump of the character (NPC trips, boss teleports, respawn): restore the new area at once
table.insert(conns, RunService.Heartbeat:Connect(function()
    if not M.enabled or not M.scanned then return end
    local root = getMyRoot()
    if not root then return end
    local p = root.Position
    if lastFramePos and (p - lastFramePos).Magnitude > 100 then pcall(update, p, true) end
    lastFramePos = p
end))

task.spawn(function()
    while alive do
        task.wait(0.5)
        if M.enabled then
            local ok, err = pcall(function()
                local root = getMyRoot()
                if not root then return end
                if not M.scanned or tick() - lastScan > 15 then
                    lastScan = tick()
                    scan()
                    M.scanned = true
                end
                update(root.Position, false)
                local stashed = 0
                for _, u in ipairs(units) do if u.stashed then stashed += 1 end end
                M.status = ("Map culling: %d/%d pieces hidden"):format(stashed, #units)
            end)
            if not ok then M.status = "Error: " .. tostring(err) end
        end
    end
    restoreAll()
end)
end
do
-- ================= MAIN LOOPS =================
table.insert(conns, RunService.RenderStepped:Connect(function()
    scanAndApply()
    updateBillboards()
    autoFarmStep()
end))

table.insert(conns, RunService.Heartbeat:Connect(function()
    autoRollStep()
end))
end
do
    pcall(function()
        Window.ApplyTabLayout({
            { "Automation", { "Farm", "Boss", "Raid Gate", "Auto ALL Raid", "Auto Rank" } },
            { "Utilities",  { "Guarantee", "Weapon Craft", "Fishing", "Random", "Island & Store" } },
            { "Settings",   { "Combat", "ESP", "Interface", "Config" } },
        })
    end)
end
