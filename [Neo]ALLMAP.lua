-- AUTO LOADER (MULTI-MAP): mỗi game chỉ cần 1 Place ID bất kỳ
local BASE = "https://raw.githubusercontent.com/ThanhLe19Hmt/Thanh/refs/heads/main/ScriptALL/"

local GAMES = {
    -- { tên, file, Place ID... }
    { "Rock Fruit",         "Rock%20Fruit.lua",           119091355492870, 132854526011923, 82878101790702 },
    { "Survive Your Ideas", "Survive%20Your%20Ideas.lua", 77900175935766, 109001332046330 },
    { "Jood Piece",         "Jood%20Piece.lua",           117676969731858 },
    { "Arise Crossover",    "Arise%20Crossover.lua",      87039211657390, 128336380114944 },
    { "Sailor Piece",    "Sailor%20Piece.lua",      77747658251236 },
	{ "Blox Fruit",    "BloxFruit.lua",      85211729168715 },
	{ "Ood Piece",    "Ood%20Piece.lua",      112491002310914 },
	{ "Rise Piece",    "Rise%20Piece.lua",      116601019173178 },
}

local HttpService = game:GetService("HttpService")

-- Đổi Place ID -> Game ID (universe)
local function universeOf(placeId)
    local ok, id = pcall(function()
        local body = game:HttpGet("https://apis.roblox.com/universes/v1/places/" .. placeId .. "/universe")
        return HttpService:JSONDecode(body).universeId
    end)
    return ok and id or nil
end

local function findGame()
    -- 1) Trùng Place ID: khỏi gọi mạng
    for _, g in ipairs(GAMES) do
        if table.find(g, game.PlaceId) then return g end
    end
    -- 2) Map raid/dungeon/sea mới: so Game ID
    for _, g in ipairs(GAMES) do
        if universeOf(g[3]) == game.GameId then return g end
    end
end

local g = findGame()
if not g then
    warn("[LOADER] Game chưa hỗ trợ. Place ID: " .. game.PlaceId)
    return
end

local ok, err = pcall(function()
    local func, compileErr = loadstring(game:HttpGet(BASE .. g[2]))
    assert(func, compileErr)
    func()
end)
if ok then
    print("[LOADER] Tải thành công: " .. g[1])
else
    warn("[LOADER] Lỗi " .. g[1] .. ": " .. tostring(err))
end
