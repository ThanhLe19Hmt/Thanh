-- NeoHub UI: local Library = loadstring(game:HttpGet(url))()
do
    local env = (getgenv and getgenv()) or _G
    local function def(name, fn)
        if rawget(env, name) == nil and rawget(_G, name) == nil then pcall(function() env[name] = fn end) end
    end
    def("cloneref", function(o) return o end)
    def("keyrelease", function() end)
end
-- Redz Library V5 UI (original), keeping the API for scripts
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

print("[LOAD] " .. os.clock() .. " loading Redz library"); local source = game:HttpGet("https://raw.githubusercontent.com/tlredz/Library/refs/heads/main/V5/Source.lua")
local function rep(a, b) local i, j = source:find(a, 1, true); if i then source = source:sub(1, i - 1) .. b .. source:sub(j + 1) end end
rep('local function MakeDrag(Instance)', 'local DragTw = setmetatable({}, {__mode = "k"})\nlocal function MakeDrag(Instance)')
rep('Size = UDim2.new(1, 0, 0, 28),\n\t\tBackgroundTransparency = 1,\n\t\tName = "Top Bar"', 'Size = UDim2.new(1, 0, 0, 38),\n\t\tBackgroundTransparency = 1,\n\t\tName = "Top Bar"') -- taller title bar
rep('})MakeDrag(MainFrame)', '})') -- fixed menu, dragging disabled
rep('CreateTween({Instance, "Position", Position, 0.35})', 'do local o = DragTw[Instance]; if o then o:Cancel() end; DragTw[Instance] = CreateTween({Instance, "Position", Position, 0.12}) end') -- slight 0.12s drag smoothing; the old tween is cancelled so it never jitters
rep('CreateTween({MainFrame, "Size", SaveSize, 0.25, true})', 'if DragTw[MainFrame] then DragTw[MainFrame]:Cancel() end; MainFrame.Size = SaveSize; MainFrame.Position = UDim2.new(0.5, -SaveSize.X.Offset / 2, 0.5, -SaveSize.Y.Offset / 2)') -- open menu: appears instantly at screen center
rep('CreateTween({MainFrame, "Size", UDim2.fromOffset(MainFrame.Size.X.Offset, 28), 0.25, true})', 'if DragTw[MainFrame] then DragTw[MainFrame]:Cancel() end; MainFrame.Size = UDim2.fromOffset(184, 38); MainFrame.Position = UDim2.new(0.5, -92, 0, 10)') -- minimize instantly
rep('return UDim2.fromOffset(152, ScrollSize)', 'return UDim2.fromOffset(152, ScrollSize + 26)') -- room for the dropdown search box
-- multi dropdown limit: block the extra pick before it is selected
rep('Option.Stats = not Option.Stats', 'if not Option.Stats and Configs.MaxSelect then local n = 0; for _, v in pairs(Selected) do if v then n = n + 1 end end; if n >= Configs.MaxSelect then if Configs.OnMax then Configs.OnMax() end return end end; Option.Stats = not Option.Stats')
rep('New.MouseEnter:Connect(function()\n\t\tNew.BackgroundTransparency = 0.4\n\tend)\n\tNew.MouseLeave:Connect(function()\n\t\tNew.BackgroundTransparency = 0\n\tend)', 'New.MouseEnter:Connect(function() TweenService:Create(New, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.65}):Play() end)\n\tNew.MouseLeave:Connect(function() TweenService:Create(New, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.4}):Play() end)') -- smooth hover
rep('Font = Enum.Font.GothamBold,\n\t\t\t\tTextScaled = true,', 'Font = Enum.Font.GothamMedium,\n\t\t\t\tTextScaled = false, TextSize = 10, TextTruncate = "AtEnd",') -- dropdown value: normal size instead of huge scaled text
rep('local Label = {}\n\tfunction Label:SetTitle(NewTitle)', 'Create("UISizeConstraint", DescL, { MinSize = Vector2.new(150, 0) })\n\tlocal Label = {}\n\tfunction Label:SetTitle(NewTitle)') -- description never collapses to 1 letter per line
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
	{" - farming "," - đang farm "," - ฟาร์ม "}, {"Godzilla + ","Godzilla + ","Godzilla + "}, {"Krampus + ","Krampus + ","Krampus + "}, {"retry ","thử lại ","ลองใหม่ "},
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
	local accent = Win and Win.Accent or Color3.fromRGB(215, 215, 215)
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
		f.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(250, 216)
		corner(f, 10); stroke(f, accent, 1.5)
		f.Parent = gui
		P.frame = f

		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromOffset(12, 6), UDim2.fromOffset(200, 22)
		t.Font, t.TextSize, t.TextXAlignment = Enum.Font.GothamBold, 12, Enum.TextXAlignment.Left
		t.TextColor3, t.Text = Color3.fromRGB(240, 240, 240), "Color"
		t.Parent = f
		P.title = t

		local x = Instance.new("TextButton")
		x.Text, x.Font, x.TextSize, x.AutoButtonColor = "X", Enum.Font.GothamBold, 12, false
		x.TextColor3, x.BackgroundTransparency = Color3.fromRGB(165, 165, 165), 1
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
		corner(prev, 6); stroke(prev, Color3.fromRGB(75, 75, 75), 1)
		prev.Parent = f
		P.prev = prev
		local hex = Instance.new("TextBox")
		hex.BackgroundColor3, hex.BorderSizePixel = Color3.fromRGB(20, 20, 20), 0
		hex.Position, hex.Size = UDim2.fromOffset(60, 176), UDim2.fromOffset(108, 28)
		hex.Font, hex.TextSize, hex.TextColor3 = Enum.Font.GothamMedium, 12, Color3.fromRGB(240, 240, 240)
		hex.PlaceholderText, hex.ClearTextOnFocus = "#RRGGBB", false
		corner(hex, 6)
		hex.Parent = f
		P.hex = hex
		local done = Instance.new("TextButton")
		done.Text, done.Font, done.TextSize, done.AutoButtonColor = "Done", Enum.Font.GothamBold, 12, false
		done.TextColor3, done.BackgroundColor3, done.BorderSizePixel = Color3.new(0, 0, 0), accent, 0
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
	accent = Color3.fromRGB(215, 215, 215), accent2 = Color3.fromRGB(255, 255, 255),
	cardBg = Color3.fromRGB(14, 14, 14), line = Color3.fromRGB(65, 65, 65),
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
		st.Color, st.Thickness = Color3.fromRGB(85, 85, 85), 1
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

	print("[LOAD] " .. os.clock() .. " creating window"); local ACCENT = Color3.fromRGB(215, 215, 215) -- deep blue accent (change here if you like)
	local TOPH, MINIW = 38, 184 -- title bar height, width when minimized
	do
		local T = redz.Themes.Darker
		T["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(22, 22, 22)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
		})
		T["Color Hub 2"] = Color3.fromRGB(14, 14, 14)
		T["Color Stroke"] = Color3.fromRGB(60, 60, 60)
		T["Color Theme"] = ACCENT
		T["Color Text"] = Color3.fromRGB(240, 240, 240)
		T["Color Dark Text"] = Color3.fromRGB(150, 150, 150)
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

	-- master switch for N background + effects (saved)
	local FX_FILE = "MarvenRiz_Effects.txt"
	Win.Effects = true
	pcall(function() if isfile and isfile(FX_FILE) then Win.Effects = readfile(FX_FILE) ~= "off" end end)
	Win.GetEffects = function() return Win.Effects end
	Win.SetEffects = function(v)
		Win.Effects = v and true or false
		if writefile then pcall(writefile, FX_FILE, Win.Effects and "on" or "off") end
		if Win.ApplyBackground then Win.ApplyBackground() end
	end

	-- transparent "glass" background (bigger number = more see-through)
	local BG_ALPHA, CARD_ALPHA = 0.3, 0.4
	if Win.MainFrame then
		local cardColor = redz.Themes.Darker["Color Hub 2"]
		local function glass(o)
			if o:IsA("GuiObject") and o.BackgroundColor3 == cardColor and o.BackgroundTransparency < CARD_ALPHA then
				o.BackgroundTransparency = CARD_ALPHA
			end
		end
		Win.MainFrame.BackgroundTransparency = BG_ALPHA
		for _, o in ipairs(Win.MainFrame:GetDescendants()) do glass(o) end
		Win.MainFrame.DescendantAdded:Connect(function(o) task.defer(glass, o) end)
	end

	-- menu background: black with a glowing N (can be switched off, the choice is saved)
	if Win.MainFrame then
		local BG_FILE = "MarvenRiz_Background.txt"
		local bg = Instance.new("Frame")
		bg.Name, bg.BackgroundTransparency, bg.ZIndex = "NeoBg", 1, 0
		bg.Size = UDim2.fromScale(1, 1)
		local logo = Instance.new("Frame", bg)
		logo.BackgroundTransparency, logo.AnchorPoint = 1, Vector2.new(0.5, 0.5)
		logo.Position, logo.Size = UDim2.fromScale(0.5, 0.55), UDim2.fromOffset(160, 180)
		for _, d in ipairs({ { 16, 90, 26, 180, 0 }, { 80, 90, 26, 196, -36 }, { 144, 90, 26, 180, 0 } }) do
			for k = 3, 0, -1 do -- 3..1 = glow layers, 0 = the letter itself
				local f = Instance.new("Frame", logo)
				f.AnchorPoint, f.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(d[1], d[2])
				f.Size, f.Rotation = UDim2.fromOffset(d[3] + k * 10, d[4] + k * 10), d[5]
				f.BorderSizePixel, f.BackgroundColor3 = 0, Color3.new(1, 1, 1)
				f.BackgroundTransparency = k == 0 and 0.78 or 0.92 + k * 0.02
				Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6 + k * 5)
				if k > 0 then
					TweenService:Create(f, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
						{ BackgroundTransparency = 0.96 + k * 0.01 }):Play()
				end
			end
		end
		bg.Parent = Win.MainFrame
		local enabled = true
		pcall(function() if isfile and isfile(BG_FILE) then enabled = readfile(BG_FILE) ~= "off" end end)
		local function apply()
			local on = enabled and Win.Effects
			bg.Visible = on
			Win.MainFrame.BackgroundColor3 = on and Color3.new(0, 0, 0) or Win.MainFrame.BackgroundColor3
			Win.MainFrame.BackgroundTransparency = on and 0 or BG_ALPHA
		end
		Win.ApplyBackground = apply
		Win.GetBackground = function() return enabled end
		Win.SetBackground = function(v)
			enabled = v and true or false
			if writefile then pcall(writefile, BG_FILE, enabled and "on" or "off") end
			apply()
		end
		apply()
	end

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
			title.TextColor3 = Color3.fromRGB(0, 170, 255) -- title color (change here)
			local sub = title:FindFirstChild("SubTitle")
			if sub then sub.Visible = false end -- hide the "by ..." line
		end

		-- "N" booms in, slowly fades, crumbles into dust, repeat
		local function blinkN(parent, size)
			local n = Instance.new("TextLabel")
			n.Name, n.BackgroundTransparency, n.Text = "BlinkN", 1, "N"
			n.AnchorPoint, n.Position, n.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
			n.Font, n.TextSize, n.TextColor3 = Enum.Font.GothamBlack, size, Color3.new(1, 1, 1)
			n.TextStrokeColor3 = Color3.new(1, 1, 1)
			local scale = Instance.new("UIScale", n)
			n.Parent = parent
			local function dust()
				for _ = 1, 28 do
					local p = Instance.new("Frame")
					local x, y = (math.random() - 0.5) * size * 0.7, (math.random() - 0.5) * size * 0.75
					p.BorderSizePixel, p.BackgroundColor3 = 0, Color3.new(1, 1, 1)
					p.AnchorPoint, p.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, x, 0.5, y)
					p.Size = UDim2.fromOffset(2, 2)
					p.BackgroundTransparency, p.ZIndex = 1, n.ZIndex + 1
					p.Parent = parent
					task.delay(math.random() * 0.6, function() -- staggered so it crumbles gradually
						p.BackgroundTransparency = 0.1
						local t = 0.7 + math.random() * 0.5
						tw(p, t, { Position = UDim2.new(0.5, x + math.random(-4, 16), 0.5, y - math.random(2, 18)),
							BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1) })
						task.delay(t, function() p:Destroy() end)
					end)
				end
			end
			task.spawn(function()
				while n.Parent do
					if not Win.Effects then -- plain static N
						scale.Scale, n.TextTransparency, n.TextStrokeTransparency = 1, 0, 0.6
						repeat task.wait(0.2) until Win.Effects or not n.Parent
					end
					-- boom in
					scale.Scale, n.TextTransparency, n.TextStrokeTransparency = 2.2, 0, 0.6
					TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					task.wait(1.5)
					tw(n, 1.5, { TextTransparency = 0.6, TextStrokeTransparency = 0.85 }) -- slow fade
					task.wait(1.5)
					dust()
					tw(n, 0.8, { TextTransparency = 1, TextStrokeTransparency = 1 })
					task.wait(2)
				end
			end)
		end

		-- square icon next to the left border
		local icon = Instance.new("Frame")
		icon.Name, icon.BorderSizePixel, icon.BackgroundColor3 = "HubIcon", 0, Color3.new(0, 0, 0)
		icon.AnchorPoint, icon.Position = Vector2.new(0, 0.5), UDim2.new(0, 5, 0.5, 0)
		icon.Size = UDim2.fromOffset(26, 26)
		Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 6)
		local iconStroke = Instance.new("UIStroke", icon)
		iconStroke.Color, iconStroke.Thickness, iconStroke.Transparency = Color3.new(1, 1, 1), 1, 0.6
		icon.Parent = topBar
		blinkN(icon, 18)

		-- blue border around the menu
		local frameStroke = Instance.new("UIStroke", main)
		frameStroke.Color, frameStroke.Thickness, frameStroke.Transparency = Color3.new(1, 1, 1), 1, 0.8
		frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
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
		clock.TextColor3 = Color3.fromRGB(215, 215, 215)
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
		local MINI_SCALE = 1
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
		-- dust effect: the menu rectangle crumbles away / assembles from particles
		local fxGui, fxToken, menuOpen = nil, 0, true
		local lastPos, lastSize = main.AbsolutePosition, main.AbsoluteSize
		local function remember()
			if main.Visible and main.Size.Y.Offset > TOPH then lastPos, lastSize = main.AbsolutePosition, main.AbsoluteSize end
		end
		main:GetPropertyChangedSignal("AbsolutePosition"):Connect(remember)
		main:GetPropertyChangedSignal("AbsoluteSize"):Connect(remember)

		local function stopFx()
			fxToken = fxToken + 1
			if fxGui then fxGui:Destroy(); fxGui = nil end
		end
		local function dustFx(pos, size, assemble, done)
			stopFx()
			local tok = fxToken
			local g = Instance.new("ScreenGui")
			g.Name, g.ResetOnSpawn, g.DisplayOrder, g.IgnoreGuiInset = "NeoDust", false, 999, true
			local root = Instance.new("Frame", g)
			root.BackgroundTransparency, root.Size = 1, UDim2.fromScale(1, 1)
			g.Parent = guiParent()
			fxGui = g
			local origin = pos - root.AbsolutePosition
			local COLS, ROWS = 18, 12
			local w, h = size.X / COLS, size.Y / ROWS
			-- hide: every tile is sucked into the menu icon, closest tiles first
			local icon = not assemble and gui:FindFirstChild("NeoOrb")
			local target, maxDist = nil, 1
			if icon then
				target = icon.AbsolutePosition + icon.AbsoluteSize / 2
				for _, x in ipairs({ pos.X, pos.X + size.X }) do
					for _, y in ipairs({ pos.Y, pos.Y + size.Y }) do
						maxDist = math.max(maxDist, (Vector2.new(x, y) - target).Magnitude)
					end
				end
			end
			for c = 0, COLS - 1 do
				for r = 0, ROWS - 1 do
					local home = UDim2.fromOffset(origin.X + (c + 0.5) * w, origin.Y + (r + 0.5) * h)
					local away = home + UDim2.fromOffset(math.random(20, 90), -math.random(10, 80))
					local full = UDim2.fromOffset(math.ceil(w) + 1, math.ceil(h) + 1)
					local p = Instance.new("Frame")
					p.BorderSizePixel, p.AnchorPoint = 0, Vector2.new(0.5, 0.5)
					p.BackgroundColor3 = math.random() < 0.1 and Color3.fromRGB(215, 215, 215) or Color3.fromRGB(14, 14, 14)
					p.Position, p.Size = assemble and away or home, assemble and UDim2.fromOffset(2, 2) or full
					p.BackgroundTransparency = assemble and 1 or 0
					p.Parent = root
					if target then
						local dist = (pos + Vector2.new((c + 0.5) * w, (r + 0.5) * h) - target).Magnitude
						task.delay(dist / maxDist * 0.4, function()
							if tok ~= fxToken then return end
							local t = target - root.AbsolutePosition
							TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
								Position = UDim2.fromOffset(t.X, t.Y), Size = UDim2.fromOffset(1, 1),
							}):Play()
							task.delay(0.55, function() p:Destroy() end)
						end)
						continue
					end
					local sweep = (assemble and c or COLS - 1 - c) / COLS
					task.delay(sweep * 0.5 + math.random() * 0.2, function()
						if tok ~= fxToken then return end
						TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, assemble and Enum.EasingDirection.Out or Enum.EasingDirection.In), {
							Position = assemble and home or away,
							Size = assemble and full or UDim2.fromOffset(1, 1),
							BackgroundTransparency = assemble and 0 or 1,
						}):Play()
					end)
				end
			end
			task.delay(1.3, function()
				if tok ~= fxToken then return end
				stopFx()
				if done then done() end
			end)
		end
		local function hideMenu(pos, size)
			menuOpen = false
			if Win.Effects then
				main.Visible = false
				dustFx(pos, size, false)
				return
			end
			stopFx()
			if main.Size.Y.Offset <= TOPH then main.Visible = false return end
			animate(restScale, restScale * 0.9, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function() main.Visible = false end)
		end
		local function showMenu()
			menuOpen = true
			if not Win.Effects then
				stopFx()
				main.Visible = true
				animate(restScale * 0.92, restScale, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				return
			end
			main.Visible = false
			dustFx(main.AbsolutePosition, main.AbsoluteSize, true, function() main.Visible = true end)
		end
		Win.ToggleMenu = function()
			if menuOpen then hideMenu(lastPos, lastSize) else showMenu() end
		end
		window.Minimize = function() Win.ToggleMenu() end -- the hotkey calls window:Minimize()

		-- minimized = the menu disappears and only a round floating button stays (tap: open, hold and drag: move)
		local UIS = game:GetService("UserInputService")

		-- smooth drag by the title bar, with afterimages
		local dragPos -- last place the user put the menu
		do
			local dragInput, from, startPos, target, lastGhost = nil, nil, nil, nil, 0
			local conn
			local function ghost()
				local g = Instance.new("Frame")
				g.Name, g.BorderSizePixel = "NeoGhost", 0
				g.AnchorPoint, g.Position, g.Size = main.AnchorPoint, main.Position, main.Size
				g.BackgroundColor3, g.BackgroundTransparency = Color3.fromRGB(215, 215, 215), 0.85
				g.ZIndex = main.ZIndex - 1
				Instance.new("UICorner", g).CornerRadius = UDim.new(0, 8)
				Instance.new("UIScale", g).Scale = uiScale.Scale
				local st = Instance.new("UIStroke", g)
				st.Color, st.Transparency = Color3.new(1, 1, 1), 0.6
				g.Parent = main.Parent
				tw(g, 0.3, { BackgroundTransparency = 1 })
				tw(st, 0.3, { Transparency = 1 })
				task.delay(0.3, function() g:Destroy() end)
			end
			local function stop()
				if conn then conn:Disconnect(); conn = nil end
			end
			local function step(dt)
				if not main.Visible then dragInput = nil; stop(); return end
				local a = 1 - math.exp(-22 * dt) -- frame-rate independent smoothing
				local p = main.Position
				local dx, dy = target.X.Offset - p.X.Offset, target.Y.Offset - p.Y.Offset
				if math.abs(dx) + math.abs(dy) < 0.6 then
					main.Position = target
					if not dragInput then stop() end
					return
				end
				main.Position = UDim2.new(target.X.Scale, p.X.Offset + dx * a, target.Y.Scale, p.Y.Offset + dy * a)
				if Win.Effects and math.abs(dx) + math.abs(dy) > 4 and os.clock() - lastGhost > 0.04 then
					lastGhost = os.clock()
					ghost()
				end
			end
			topBar.Active = true
			topBar.InputBegan:Connect(function(i)
				if animating or (i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch) then return end
				dragInput, from, startPos = i, i.Position, main.Position
				target = startPos
				if not conn then conn = game:GetService("RunService").RenderStepped:Connect(step) end
			end)
			UIS.InputChanged:Connect(function(i)
				if not dragInput then return end
				if i.UserInputType ~= Enum.UserInputType.MouseMovement and i ~= dragInput then return end
				local k = main.AbsoluteSize.X / (main.Size.X.Offset * uiScale.Scale) -- screen pixels per offset
				local d = (i.Position - from) / k
				target = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				dragPos = target
			end)
			UIS.InputEnded:Connect(function(i)
				if dragInput and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then dragInput = nil end
			end)
			main.Destroying:Connect(stop)
		end

		local orb = Instance.new("ImageButton")
		orb.Name, orb.AutoButtonColor, orb.Visible = "NeoOrb", false, false
		orb.AnchorPoint, orb.Position, orb.Size = Vector2.new(0.5, 0.5), UDim2.new(0, 46, 0.3, 0), UDim2.fromOffset(46, 46)
		orb.BackgroundColor3, orb.Image = Color3.new(0, 0, 0), ""
		Instance.new("UICorner", orb).CornerRadius = UDim.new(0, 10)
		local ring = Instance.new("UIStroke", orb)
		ring.Color, ring.Thickness, ring.Transparency = Color3.new(1, 1, 1), 1.5, 0.45
		ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local orbScale = Instance.new("UIScale", orb)
		orb.Parent = gui
		blinkN(orb, 28)

		local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
		local pressAt, startPos, moved
		orb.MouseEnter:Connect(function() tw(orbScale, 0.15, { Scale = 1.08 }); tw(ring, 0.15, { Transparency = 0 }) end)
		orb.MouseLeave:Connect(function() tw(orbScale, 0.2, { Scale = 1 }); tw(ring, 0.2, { Transparency = 0.45 }) end)
		orb.InputBegan:Connect(function(i)
			if isPress(i) then
				pressAt, startPos, moved = i.Position, orb.Position, false
				tw(orbScale, 0.08, { Scale = 0.92 })
			end
		end)
		UIS.InputChanged:Connect(function(i)
			if not pressAt then return end
			if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
			local d = i.Position - pressAt
			if math.abs(d.X) + math.abs(d.Y) > 6 then moved = true end
			if moved then
				orb.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		UIS.InputEnded:Connect(function(i)
			if not pressAt or not isPress(i) then return end
			pressAt = nil
			tw(orbScale, 0.12, { Scale = 1 })
			if not moved then window.MinimizeBtn() end -- restore the menu
		end)

		local lastMini = main.Size.Y.Offset <= TOPH
		main:GetPropertyChangedSignal("Size"):Connect(function()
			local mini = main.Size.Y.Offset <= TOPH
			if mini == lastMini then return end
			lastMini = mini
			orb.Visible = mini
			if mini then
				hideMenu(lastPos, lastSize)
				orbScale.Scale = 0.6
				tw(orbScale, 0.22, { Scale = 1 })
			else
				main.Visible = false
				task.defer(function()
					animating, appliedX, appliedY = false, 0, 0 -- Position was just set by the library
					if dragPos then main.Position = dragPos end -- reopen where it was dragged to
					showMenu()
				end)
			end
		end)
		-- hotkey while minimized opens the menu
		window.Minimize = function()
			if lastMini then window.MinimizeBtn() else Win.ToggleMenu() end
		end

		for _, bname in ipairs({ "Close", "Minimize" }) do
			local btn = main:FindFirstChild(bname, true)
			if btn and btn:IsA("ImageButton") then
				local sc = Instance.new("UIScale", btn)
				btn.MouseEnter:Connect(function() tw(sc, 0.14, { Scale = 1.1 }) end)
				btn.MouseLeave:Connect(function() tw(sc, 0.18, { Scale = 1 }) end)
			end
		end

		-- welcome screen: black backdrop, glowing N, shimmer title, spinner, then everything turns to dust
		main.Visible = false
		task.spawn(function()
			local ok, err = pcall(function()
				if not Win.Effects then main.Visible = true return end -- no welcome screen
				local TS = game:GetService("TweenService")
				local intro = Instance.new("ScreenGui")
				intro.Name, intro.ResetOnSpawn, intro.DisplayOrder = "NeoIntro", false, 1000
				intro.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
				intro.IgnoreGuiInset = true
				pcall(function() intro.ScreenInsets = Enum.ScreenInsets.None end)
				intro.Parent = guiParent()

				local function make(class, parent, props)
					local o = Instance.new(class)
					for k, v in pairs(props) do o[k] = v end
					o.Parent = parent
					return o
				end
				local function round(o, r) make("UICorner", o, { CornerRadius = r }) end
				local function loop(o, t, props, reverse)
					TS:Create(o, TweenInfo.new(t, reverse and Enum.EasingStyle.Sine or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, reverse == true), props):Play()
				end
				local white, black, mid = Color3.new(1, 1, 1), Color3.new(0, 0, 0), Vector2.new(0.5, 0.5)
				-- N = left bar, diagonal, right bar: x, y, width, height, rotation (in an 80x90 box)
				local SHAPE = { { 8, 45, 14, 90, 0, -60, 0 }, { 40, 45, 14, 98, -36, 0, -60 }, { 72, 45, 14, 90, 0, 60, 0 } }

				local back = make("Frame", intro, { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Active = true,
					BackgroundColor3 = black, BackgroundTransparency = 1 })
				tw(back, 0.5, { BackgroundTransparency = 0 })
				local card = make("Frame", back, { AnchorPoint = mid, Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(300, 260), BackgroundTransparency = 1 })
				local logo = make("Frame", card, { AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0, 75),
					Size = UDim2.fromOffset(80, 90), BackgroundTransparency = 1 })

				local bars = {}
				for i, d in ipairs(SHAPE) do
					bars[i] = make("Frame", logo, { AnchorPoint = mid, Position = UDim2.fromOffset(d[1] + d[6], d[2] + d[7]),
						Size = UDim2.fromOffset(d[3], d[4]), Rotation = d[5], BorderSizePixel = 0, ZIndex = 2,
						BackgroundColor3 = white, BackgroundTransparency = 1 })
					round(bars[i], UDim.new(0, 4))
				end
				task.wait(0.6)
				for i, d in ipairs(SHAPE) do
					tw(bars[i], 0.7, { Position = UDim2.fromOffset(d[1], d[2]), BackgroundTransparency = 0 })
					task.wait(0.55)
				end
				task.wait(0.2)

				-- aura: soft layers around each bar that breathe, plus sparks rising from the letter
				local glows = {}
				for _, d in ipairs(SHAPE) do
					for k = 1, 4 do
						local g = make("Frame", logo, { AnchorPoint = mid, Position = UDim2.fromOffset(d[1], d[2]),
							Size = UDim2.fromOffset(d[3], d[4]), Rotation = d[5], BorderSizePixel = 0,
							BackgroundColor3 = white, BackgroundTransparency = 1 })
						round(g, UDim.new(0, 4 + k * 4))
						glows[#glows + 1] = g
						tw(g, 0.5, { Size = UDim2.fromOffset(d[3] + k * 7, d[4] + k * 7), BackgroundTransparency = 0.8 + k * 0.04 })
						task.delay(0.55, function()
							if g.Parent then loop(g, 0.9, { Size = UDim2.fromOffset(d[3] + k * 11, d[4] + k * 11) }, true) end
						end)
					end
				end
				for i = 1, 18 do
					local x = math.random(-5, 85)
					local spark = make("Frame", logo, { AnchorPoint = mid, Position = UDim2.fromOffset(x, math.random(40, 95)),
						Size = UDim2.fromOffset(3, 3), BorderSizePixel = 0, BackgroundColor3 = white, BackgroundTransparency = 0.2 })
					round(spark, UDim.new(1, 0))
					glows[#glows + 1] = spark
					TS:Create(spark, TweenInfo.new(1 + math.random(), Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, i * 0.08),
						{ Position = UDim2.fromOffset(x + math.random(-12, 12), math.random(-30, 5)), BackgroundTransparency = 1 }):Play()
				end

				-- title: a "|" sweeps left and right, letters behind it turn black (white outline keeps them readable)
				local row = make("Frame", card, { AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0, 170),
					Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 })
				make("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder })
				local letters, title = {}, "Welcome to NeoHub"
				for i = 1, #title do
					local ch = title:sub(i, i)
					local l = make("TextLabel", row, { LayoutOrder = i, Text = ch, Font = Enum.Font.GothamBold, TextSize = 24,
						TextColor3 = white, TextTransparency = 1, BackgroundTransparency = 1,
						Size = UDim2.fromOffset(ch == " " and 8 or 0, 30),
						AutomaticSize = ch == " " and Enum.AutomaticSize.None or Enum.AutomaticSize.X })
					local st = make("UIStroke", l, { Color = white, Thickness = 0.8, Transparency = 1 })
					letters[i] = { l = l, st = st }
					tw(l, 0.5, { TextTransparency = 0 })
					tw(st, 0.5, { Transparency = 0.45 })
				end
				local cursor = make("Frame", card, { AnchorPoint = mid, Size = UDim2.fromOffset(3, 32), BorderSizePixel = 0,
					BackgroundColor3 = white })
				cursor.BackgroundTransparency = 1
				task.spawn(function()
					local SWEEP, PAUSE = 1.4, 1.2 -- seconds for one pass / rest between passes
					local forward = true
					task.wait(0.3)
					while intro.Parent and row.Parent do
						local start = os.clock()
						repeat
							if not row.Parent then return end
							local k = math.min((os.clock() - start) / SWEEP, 1)
							local p = TS:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
							if not forward then p = 1 - p end
							local width = row.AbsoluteSize.X
							cursor.Position = UDim2.new(0.5, (p - 0.5) * width, 0, 170)
							cursor.BackgroundTransparency = 1 - math.min(1, math.sin(k * math.pi) * 3) -- fade in / out
							local x = row.AbsolutePosition.X + (p * 1.2 - 0.1) * width
							for _, it in ipairs(letters) do
								local center = it.l.AbsolutePosition.X + it.l.AbsoluteSize.X / 2
								it.l.TextColor3 = white:Lerp(black, math.clamp((x - center) / 24 + 0.5, 0, 1))
							end
							task.wait()
						until k >= 1
						forward = not forward
						task.wait(PAUSE)
					end
				end)

				-- loading: a mini N spins fast with afterimages, rests, spins again
				local spin = make("Frame", card, { AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0, 225),
					Size = UDim2.fromOffset(24, 27), BackgroundTransparency = 1 })
				local ghosts = {}
				for g = 5, 0, -1 do -- oldest first so the real N is drawn on top
					local f = make("Frame", spin, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 - g })
					for _, d in ipairs(SHAPE) do
						make("Frame", f, { AnchorPoint = mid, Position = UDim2.fromOffset(d[1] * 0.3, d[2] * 0.3),
							Size = UDim2.fromOffset(4, d[4] * 0.3), Rotation = d[5], BorderSizePixel = 0, BackgroundColor3 = white,
							BackgroundTransparency = g == 0 and 0 or 0.45 + g * 0.1 })
					end
					ghosts[#ghosts + 1] = { f = f, lag = g * 0.035 }
				end
				task.spawn(function()
					while spin.Parent do
						for _, it in ipairs(ghosts) do
							local SPIN, REST, TURNS = 0.55, 0.6, 1 -- seconds spinning / resting, turns per spin
							local k = math.min(((os.clock() - it.lag) % (SPIN + REST)) / SPIN, 1)
							it.f.Rotation = TS:GetValue(k, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut) * 360 * TURNS
						end
						task.wait()
					end
				end)
				task.wait(4.5) -- loading time

				-- snap: the menu appears underneath while the backdrop and the N blow away as dust
				local origin, size = back.AbsolutePosition, back.AbsoluteSize
				local logoAt = logo.AbsolutePosition - origin
				local function dust(frame, delay)
					local info = TweenInfo.new(0.7 + math.random() * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, delay)
					TS:Create(frame, info, { BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Rotation = math.random(-180, 180),
						Position = frame.Position + UDim2.fromOffset(math.random(30, 160), -math.random(20, 140)) }):Play()
				end
				local COLS, ROWS = 24, 14
				local w, h = size.X / COLS, size.Y / ROWS
				for c = 0, COLS - 1 do
					for r = 0, ROWS - 1 do
						local tile = make("Frame", back, { AnchorPoint = mid, Position = UDim2.fromOffset((c + 0.5) * w, (r + 0.5) * h),
							Size = UDim2.fromOffset(math.ceil(w) + 1, math.ceil(h) + 1), BorderSizePixel = 0, BackgroundColor3 = black })
						dust(tile, (COLS - 1 - c) / COLS * 1.3 + math.random() * 0.35) -- right side goes first
					end
				end
				for _, d in ipairs(SHAPE) do
					local a = math.rad(d[5])
					for u = -1, 1 do
						for v = -7, 7 do
							local du, dv = u * d[3] / 3, v * d[4] / 15
							local grain = make("Frame", back, { AnchorPoint = mid, BorderSizePixel = 0, BackgroundColor3 = white, ZIndex = 3,
								Size = UDim2.fromOffset(6, 7), Rotation = d[5],
								Position = UDim2.fromOffset(logoAt.X + d[1] + du * math.cos(a) - dv * math.sin(a),
									logoAt.Y + d[2] + du * math.sin(a) + dv * math.cos(a)) })
							dust(grain, 0.2 + (7 - v) / 14 * 0.3 + math.random() * 0.6)
						end
					end
				end
				back.BackgroundTransparency = 1
				card:Destroy()
				main.Visible = true
				animate(0.9, 1, 0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				task.wait(3)
				intro:Destroy()
			end)
			if not ok then
				warn("[NeoHub] intro: " .. tostring(err))
				local g = guiParent():FindFirstChild("NeoIntro")
				if g then g:Destroy() end
				main.Visible = true
			end
		end)

		-- FPS + play time
		local frames = 0
		local fpsConn = RunService.Heartbeat:Connect(function() frames = frames + 1 end)
		local start = os.clock()
		task.spawn(function()
			while clock.Parent and gui.Parent do
				local t = math.floor(os.clock() - start)
				clock.Text = string.format("%02d:%02d:%02d | %d FPS", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60, frames)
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
		b.TextColor3, b.PlaceholderColor3 = Color3.fromRGB(240, 240, 240), Color3.fromRGB(150, 150, 150)
		b.BackgroundColor3, b.BorderSizePixel = Color3.fromRGB(22, 22, 22), 0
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
			r.BackgroundColor3, r.BorderSizePixel = Color3.fromRGB(22, 22, 22), 0
			r.Font, r.TextSize = Enum.Font.GothamMedium, 10
			r.TextColor3, r.TextXAlignment = Color3.fromRGB(240, 240, 240), Enum.TextXAlignment.Left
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
	s:Toggle({ Title = "Visual Effects", Desc = "N background, dust and afterimage effects", NoConfig = true, Value = Win.GetEffects(), Callback = function(v) Win.SetEffects(v) end })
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
