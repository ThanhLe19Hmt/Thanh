-- ============================================
-- AUTO LOADER (MULTI-MAP)
-- ============================================

-- ⚠️ KHAI BÁO PLACE ID
local PLACEID_RockFruit_SEA1 = 119091355492870
local PLACEID_RockFruit_SEA2 = 132854526011923
local PLACEID_RockFruit_MOON = 82878101790702

local PLACEID_SYI_1 = 77900175935766
local PLACEID_SYI_2 = 109001332046330

local PLACEID_JOODPIECE = 117676969731858

local PLACEID_ARISE_MAIN = 87039211657390      -- Arise Crossover (map chính)
local PLACEID_ARISE_DUNGEON = 128336380114944  -- Arise Dungeon (Dark Dungeon)

-- ⚠️ KHAI BÁO URL
local URL_RockFruitSea1and2andMoon = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/ScriptALL/Rock%20Fruit.lua"
local URL_SYI  = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/ScriptALL/Survive%20Your%20Ideas.lua"
local URL_JOODPIECE  = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/ScriptALL/Jood%20Piece.lua"
local URL_ARISE  = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/ScriptALL/Arise%20Crossover.lua"

local placeId = game.PlaceId

-- Hàm tải và chạy script
local function LoadScript(url, mapName)
    print("[LOADER] Đang tải script cho: " .. mapName .. "...")
    
    local success, source = pcall(function()
        return game:HttpGet(url)
    end)

    if not success or not source or source == "" then
        warn("[LOADER] Không thể tải script từ: " .. url)
        return false
    end

    local execSuccess, execErr = pcall(function()
        local func, compileErr = loadstring(source)
        if not func then
            error("Compile error: " .. tostring(compileErr))
        end
        func()
    end)

    if not execSuccess then
        warn("[LOADER] Lỗi khi chạy script: " .. tostring(execErr))
        return false
    end
    
    print("[LOADER] Tải thành công: " .. mapName)
    return true
end

-- Kiểm tra Place ID và tải script tương ứng
if placeId == PLACEID_RockFruit_SEA1 then
    LoadScript(URL_RockFruitSea1and2andMoon, "Sea 1")
    
elseif placeId == PLACEID_RockFruit_SEA2 then
    LoadScript(URL_RockFruitSea1and2andMoon, "Sea 2")
    
elseif placeId == PLACEID_RockFruit_MOON then
    LoadScript(URL_RockFruitSea1and2andMoon, "Moon")
    
elseif placeId == PLACEID_SYI_1 or placeId == PLACEID_SYI_2 then
    LoadScript(URL_SYI, "Survive Your Ideas")
	
elseif placeId == PLACEID_JOODPIECE then
    LoadScript(URL_JOODPIECE, "Jood Piece")

elseif placeId == PLACEID_ARISE_MAIN then
    LoadScript(URL_ARISE, "Arise Crossover")

elseif placeId == PLACEID_ARISE_DUNGEON then
    LoadScript(URL_ARISE, "Arise Crossover (Dark Dungeon)")
    
else
    print("[LOADER] Game này không nằm trong danh sách hỗ trợ. (Place ID: " .. placeId .. ")")
end
