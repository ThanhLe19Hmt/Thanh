-- Giao diện Redz Library V5 (gốc), giữ nguyên API mà Jood_Piece.lua đang gọi
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local source = game:HttpGet("https://raw.githubusercontent.com/tlredz/Library/refs/heads/main/V5/Source.lua")
source = source:gsub("Comnection", "Connection") -- vá lỗi gõ sai trong SetTheme của Redz
local redz = loadstring(source)()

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

---------------------------------------------------------------- thông báo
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
	f.Text = tostring(o.Title or "Thông báo") .. "\n" .. tostring(o.Description or "")
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
	local pad = Instance.new("UIPadding", f)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	f.Parent = noteGui.Holder
	task.delay(o.Duration or 3, function() f:Destroy() end)
end

---------------------------------------------------------------- các phần tử
local function newSection(tab, index, title)
	local container, count = tab.Cont, 0
	-- mỗi section có dải LayoutOrder riêng để phần tử thêm sau vẫn nằm đúng chỗ
	local function place(create, order)
		if not order then
			count = count + 1
			order = index * 1000 + count
		end
		local handle = create()
		local kids = container:GetChildren()
		local frame = kids[#kids]
		frame.LayoutOrder = order
		return handle, frame, order
	end

	if title and title ~= "" then
		place(function() return tab:AddSection({ title }) end)
	end

	local S = {}
	local function register(name, api)
		if name then Win.ConfigElements[name] = api end
		return api
	end

	function S:Button(c)
		place(function() return tab:AddButton({ Name = c.Title, Desc = c.Desc, Callback = function() if c.Callback then c.Callback() end end }) end)
	end

	function S:Paragraph(c)
		local p = place(function() return tab:AddParagraph({ c.Title or "", c.Content or "" }) end)
		return {
			SetTitle = function(a, b) p:SetTitle(tostring(b == nil and a or b)) end,
			SetContent = function(a, b) p:SetDesc(tostring(b == nil and a or b)) end,
		}
	end

	function S:Toggle(c)
		local state, disabled, t = c.Value == true, false, nil
		t = place(function()
			return tab:AddToggle({ Name = c.Title, Desc = c.Desc, Default = state, Callback = function(v)
				if disabled and v then
					task.defer(function() t:Set(false, true) end)
					return
				end
				state = v
				if c.Callback then c.Callback(v) end
			end })
		end)
		return register(c.Title, {
			Set = function(v)
				v = v == true
				if (disabled and v) or v == state then return end
				state = v
				t:Set(v, true)
			end,
			Get = function() return state end,
			SetDisabled = function(v)
				disabled = v and true or false
				if disabled and state then state = false; t:Set(false, true) end
			end,
		})
	end

	-- Redz không có API đặt lại giá trị ổn định, nên tạo lại phần tử tại đúng vị trí
	local function rebuildable(create)
		local handle, frame, order = place(create)
		return function()
			frame:Destroy()
			handle, frame = place(create, order)
		end
	end

	function S:Slider(c)
		local value = c.Value or c.Min or 0
		local rebuild = rebuildable(function()
			return tab:AddSlider({ Name = c.Title, Desc = c.Desc, Min = c.Min or 0, Max = c.Max or 100, Increase = 1, Default = value, Callback = function(v)
				value = v
				if c.Callback then c.Callback(v) end
			end })
		end)
		return register(c.Title, {
			Set = function(v) value = tonumber(v) or value; rebuild() end,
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
		local generation = 0
		local rebuild = rebuildable(function()
			generation = generation + 1
			local mine = generation
			local default = value
			if multi then
				default = {}
				for _, v in ipairs(value) do default[v] = true end
			end
			return tab:AddDropdown({ Name = c.Title, Desc = c.Desc, Options = options, Default = default, MultiSelect = multi, Callback = function(sel)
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
		end)
		local api = {
			Get = function() return value end,
			Set = function(v) value = v; normalize(); rebuild() end,
			Refresh = function(_, new) options = new or options; normalize(); rebuild() end,
		}
		return api
	end

	function S:Dropdown(c) return register(c.Title, dropdown(c)) end

	-- Redz không có bảng màu: chọn từ danh sách màu có sẵn
	function S:ColorPicker(c)
		local colors = {
			{ "Đỏ", Color3.fromRGB(255, 60, 60) }, { "Cam", Color3.fromRGB(255, 150, 30) },
			{ "Vàng", Color3.fromRGB(255, 230, 50) }, { "Xanh lá", Color3.fromRGB(40, 230, 120) },
			{ "Xanh dương", Color3.fromRGB(60, 130, 255) }, { "Tím", Color3.fromRGB(150, 80, 255) },
			{ "Hồng", Color3.fromRGB(255, 70, 160) }, { "Trắng", Color3.fromRGB(255, 255, 255) },
		}
		local names = { "Mặc định" }
		for _, v in ipairs(colors) do names[#names + 1] = v[1] end
		local current = c.Value
		register(c.Title, dropdown({ Title = c.Title, Options = names, Value = names[1], Callback = function(n)
			current = c.Value
			for _, v in ipairs(colors) do
				if v[1] == n then current = v[2] end
			end
			if c.Callback then c.Callback(current) end
		end }))
	end

	function S:Textbox(c)
		local text = c.Value or ""
		place(function()
			return tab:AddTextBox({ Name = c.Title, Default = text, PlaceholderText = c.Placeholder, Callback = function(v)
				text = v
				if c.Callback then c.Callback(v) end
			end })
		end)
		return { Get = function() return text end }
	end

	return S
end

local function newPage(name)
	local tab = Win.Redz:MakeTab({ name })
	local layout = tab.Cont:FindFirstChildOfClass("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	local n = 0
	return {
		CreateSection = function(_, title)
			n = n + 1
			return newSection(tab, n, title)
		end,
	}
end

---------------------------------------------------------------- cửa sổ
function Library:CreateWindow(o)
	o = o or {}
	local old = findRedzGui()
	if old then old:Destroy() end

	redz:SetTheme("Darker")
	local window = redz:MakeWindow({
		Title = o.Title or "MarvenRiz Hub",
		SubTitle = (o.Subtitle and o.Subtitle ~= "") and o.Subtitle or "by MarvenRiz",
		SaveFolder = false,
	})
	window:AddMinimizeButton({
		Button = { Image = "rbxassetid://91752692737186", BackgroundTransparency = 0 },
		Corner = { CornerRadius = UDim.new(0, 8) },
	})

	local gui = findRedzGui()
	Win = { Redz = window, ConfigElements = {}, MainFrame = gui and gui:FindFirstChild("Hub") }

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
		if el then pcall(el.Set, v) end
	end
	return true
end

function SaveManager:LoadAutoloadConfig()
	if not canFile then return false end
	local ok, name = pcall(function() return readfile(self.Folder .. "/autoload.txt") end)
	return ok and name ~= "" and self:Load(name) or false
end

function SaveManager:BuildConfigTab()
	local s = newPage("Config"):CreateSection("Config")
	local name = "default"
	s:Textbox({ Title = "Tên config", Placeholder = "default", Callback = function(v)
		local clean = v:gsub("[^%w_%-]", "")
		if clean ~= "" then name = clean end
	end })
	local function report(ok, text)
		Library:Notify({ Title = "Config", Description = ok and text or "Không thực hiện được" })
	end
	s:Button({ Title = "Lưu config", Callback = function() report(self:Save(name), "Đã lưu " .. name) end })
	s:Button({ Title = "Tải config", Callback = function() report(self:Load(name), "Đã tải " .. name) end })
	s:Button({ Title = "Tự tải config này", Callback = function()
		local ok = canFile and pcall(function()
			ensureFolder()
			writefile(self.Folder .. "/autoload.txt", name)
		end)
		report(ok, "Sẽ tự tải " .. name)
	end })
	s:Button({ Title = "Tắt tự tải", Callback = function()
		local ok = canFile and pcall(function()
			ensureFolder()
			writefile(self.Folder .. "/autoload.txt", "")
		end)
		report(ok, "Đã tắt")
	end })
end

return Library
