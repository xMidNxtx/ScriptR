local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Hub = {}
Hub.__index = Hub
local Tab = {}
Tab.__index = Tab
local Card = {}
Card.__index = Card

local C = {
	Win = Color3.fromRGB(21, 17, 38),
	Win2 = Color3.fromRGB(13, 11, 26),
	Accent = Color3.fromRGB(139, 92, 246),
	Accent2 = Color3.fromRGB(183, 156, 255),
	Hero1 = Color3.fromRGB(167, 139, 250),
	Hero2 = Color3.fromRGB(109, 40, 217),
	Text = Color3.fromRGB(240, 236, 255),
	Mut = Color3.fromRGB(150, 144, 175),
	Dim = Color3.fromRGB(105, 99, 130),
	Off = Color3.fromRGB(190, 186, 205),
	Good = Color3.fromRGB(52, 211, 153),
	Bad = Color3.fromRGB(255, 120, 140),
	White = Color3.new(1, 1, 1),
}

local W, H, SIDE, GAP = 840, 520, 196, 14
local MAIN_X, MAIN_W = SIDE + 22, W - SIDE - 44

local ICONS = {
	farm = { 0, 0 },
	egg = { 48, 0 },
	player = { 96, 0 },
	teleport = { 144, 0 },
	misc = { 192, 0 },
	settings = { 0, 48 },
	collect = { 48, 48 },
	rebirth = { 96, 48 },
	gift = { 144, 48 },
	check = { 192, 48 },
	chevron = { 0, 96 },
	minus = { 48, 96 },
	close = { 96, 96 },
	spinner = { 144, 96 },
	trend = { 192, 96 },
	star = { 0, 144 },
	bolt = { 48, 144 },
	sword = { 96, 144 },
	home = { 144, 144 },
	key = { 192, 144 },
}
local FALLBACK = { close = "x", minus = "-", chevron = "v", check = "+", spinner = "o", trend = "^" }

local DEFAULT_ICONS = "https://raw.githubusercontent.com/xMidNxtx/ScriptR/main/endhub-icons.png"

local function new(class, props, children)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function tween(o, t, props, style, dir, delay, rep, rev)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end

local function round(r)
	return new("UICorner", { CornerRadius = typeof(r) == "number" and UDim.new(0, r) or r or UDim.new(1, 0) })
end

local function stroke(t, color, thick)
	return new("UIStroke", { Color = color or C.White, Transparency = t or 0.92, Thickness = thick or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextColor3 = C.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local ts = tonumber(base.TextSize) or 13
	base.TextSize = ts <= 12.5 and ts + 2 or ts <= 15 and ts + 1 or ts
	return new("TextLabel", base)
end

local function tr(v, lang)
	if type(v) ~= "table" then
		return v
	end
	return v[lang] or v[string.lower(lang)] or v.EN or v.en or v.TH or v.th or ""
end

local function key(v)
	return tr(v, "EN")
end

local function caps(s, props, hub)
	props = props or {}
	props.Text = ""
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextSize = props.TextSize or 10.5
	props.TextColor3 = props.TextColor3 or C.Dim
	props.Size = props.Size or UDim2.new(1, 0, 0, 14)
	local o = text(props)
	if hub then
		hub:_tx(o, s, string.upper)
	else
		o.Text = string.upper(tostring(s))
	end
	return o
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64decode(s)
	local map = {}
	for i = 1, 64 do
		map[B64:byte(i)] = i - 1
	end
	s = s:gsub("[^%w%+/=]", "")
	local out = {}
	for i = 1, #s, 4 do
		local a, b, c, d = map[s:byte(i)], map[s:byte(i + 1)], map[s:byte(i + 2)], map[s:byte(i + 3)]
		if not a or not b then
			break
		end
		local v = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
		local b1, b2, b3 = v // 65536, (v // 256) % 256, v % 256
		if not c then
			out[#out + 1] = string.char(b1)
		elseif not d then
			out[#out + 1] = string.char(b1, b2)
		else
			out[#out + 1] = string.char(b1, b2, b3)
		end
	end
	return table.concat(out)
end

local function image(src, b64, file)
	if type(src) == "string" and src:match("^rbxasset") then
		return src
	end
	local customAsset = getcustomasset or getsynasset
	if not (writefile and customAsset) then
		return nil
	end
	local ok, asset = pcall(function()
		local bytes
		if b64 then
			bytes = b64decode(b64)
		elseif type(src) == "string" and src:match("^https?://") then
			bytes = game:HttpGet(src)
		end
		if not bytes or #bytes < 8 or bytes:sub(2, 4) ~= "PNG" then
			return nil
		end
		writefile(file, bytes)
		return customAsset(file)
	end)
	return ok and asset or nil
end

local function guiParent()
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		return h
	end
	local core
	ok = pcall(function()
		core = game:GetService("CoreGui")
		local probe = Instance.new("Folder")
		probe.Parent = core
		probe:Destroy()
	end)
	if ok and core then
		return core
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function sessionEnv()
	local ok, g = pcall(function()
		return getgenv and getgenv()
	end)
	if ok and type(g) == "table" then
		return g
	end
	return shared or _G
end

local function guiRoots()
	local roots = {}
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		table.insert(roots, h)
	end
	ok, h = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and h then
		table.insert(roots, h)
	end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		table.insert(roots, pg)
	end
	return roots
end

local function cleanupSession()
	local env = sessionEnv()
	local old = env.EndHub
	env.EndHub = {}
	if type(old) == "table" then
		for _, key in ipairs({ "Hub", "Loader" }) do
			local o = old[key]
			if type(o) == "table" and type(o.Destroy) == "function" then
				pcall(o.Destroy, o)
			end
		end
	end
	for _, root in ipairs(guiRoots()) do
		pcall(function()
			for _, name in ipairs({ "EndHub", "EndHubLoader" }) do
				local g = root:FindFirstChild(name)
				while g do
					g:Destroy()
					g = root:FindFirstChild(name)
				end
			end
		end)
	end
	return env.EndHub
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Hub:T(v)
	return tr(v, self.Lang)
end

function Hub:_tx(obj, v, fmt, prop)
	prop = prop or "Text"
	local function apply()
		local s = tostring(tr(v, self.Lang) or "")
		obj[prop] = fmt and fmt(s) or s
		if prop == "Text" and obj:IsA("GuiObject") and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
			local base = obj:GetAttribute("BaseTS") or obj.TextSize
			obj:SetAttribute("BaseTS", base)
			obj.TextSize = s:find("\224[\184\185]") and math.floor(base * 1.15 + 0.5) or base
		end
	end
	apply()
	if type(v) == "table" then
		table.insert(self.LangHooks, apply)
	end
	return apply
end

function Hub:OnLang(fn)
	table.insert(self.LangHooks, fn)
end

function Hub:SetLang(lang, instant)
	lang = string.upper(tostring(lang or ""))
	if (lang ~= "TH" and lang ~= "EN") or lang == self.Lang then
		return
	end
	self.Lang = lang
	for _, fn in ipairs(self.LangHooks) do
		pcall(fn, lang)
	end
	if self.PaintLang then
		self.PaintLang(instant)
	end
	self:_changed()
end

function Hub:GetLang()
	return self.Lang
end

function Hub:_icon(parent, name, size, color, props)
	local o
	local r = ICONS[name]
	if self.Sheet and r then
		o = new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = self.Sheet,
			ImageRectOffset = Vector2.new(r[1], r[2]),
			ImageRectSize = Vector2.new(48, 48),
			ImageColor3 = color,
			Size = UDim2.fromOffset(size, size),
		})
	else
		o = text({
			Text = FALLBACK[name] or string.upper(string.sub(name or "?", 1, 1)),
			Font = Enum.Font.GothamBold,
			TextSize = math.floor(size * 0.55),
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.fromOffset(size, size),
		})
	end
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tintIcon(o, color, t)
	if o:IsA("ImageLabel") then
		tween(o, t or 0.2, { ImageColor3 = color })
	else
		tween(o, t or 0.2, { TextColor3 = color })
	end
end

local function spinIcon(o)
	return tween(o, 0.8, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, -1)
end

function Hub.new(opts)
	opts = opts or {}
	local session = cleanupSession()
	local self = setmetatable({}, Hub)
	session.Hub = self
	self.Live = true
	self.Lite = opts.Lite == true
	self.Tabs = {}
	self.Conns = {}
	self.Toggles = {}
	self.Cleanups = {}
	self.ToggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
	self.Sheet = image(opts.Icons or DEFAULT_ICONS, opts.IconsBase64, "endhub_icons.png")
	self.Logo = image(opts.Logo, opts.LogoBase64, "endhub_logo.png")
	self.Open = true
	self.LangHooks = {}
	self:_loadConfig(opts)
	local want = string.upper(tostring(self.Saved.__lang or opts.Lang or "EN"))
	self.Lang = (want == "TH" or want == "EN") and want or "EN"

	local gui = new("ScreenGui", {
		Name = "EndHub",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 9998,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.Gui = gui

	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	self.Holder = holder
	self.FitScale = new("UIScale", { Parent = holder })
	local openF = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })
	self.OpenF = openF
	self.OpenScale = new("UIScale", { Scale = 0.94, Parent = openF })

	new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 22),
		Size = UDim2.new(1, 110, 1, 110),
		BackgroundTransparency = 1,
		Image = "rbxassetid://6014261993",
		ImageColor3 = Color3.fromRGB(6, 2, 14),
		ImageTransparency = 0.35,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		Parent = openF,
	})

	local win = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = openF,
	}, {
		round(22),
		stroke(0.9),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Win, C.Win2) }),
	})
	self.Win = win

	new("Frame", {
		Position = UDim2.fromOffset(SIDE, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		Parent = win,
	})

	local brandLogo = new("Frame", {
		Position = UDim2.fromOffset(20, 20),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = self.Logo and 1 or 0,
		BackgroundColor3 = C.White,
		Parent = win,
	}, { round(10) })
	if self.Logo then
		new("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = self.Logo,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			Parent = brandLogo,
		})
	else
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new(C.Hero1, C.Hero2), Parent = brandLogo })
		text({ Size = UDim2.fromScale(1, 1), Text = "E", Font = Enum.Font.GothamBlack, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Parent = brandLogo })
	end
	self:_tx(text({ Position = UDim2.fromOffset(64, 20), Size = UDim2.fromOffset(120, 18), Font = Enum.Font.GothamBold, TextSize = 15, Parent = win }), opts.Title or "End Hub")
	self:_tx(text({ Position = UDim2.fromOffset(64, 39), Size = UDim2.fromOffset(124, 14), TextSize = 11.5, TextColor3 = C.Mut, TextTruncate = Enum.TextTruncate.AtEnd, Parent = win }), opts.Subtitle or "")

	local langBox = new("Frame", {
		Position = UDim2.fromOffset(14, 66),
		Size = UDim2.fromOffset(SIDE - 28, 32),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.965,
		Parent = win,
	}, { round(10), stroke(0.93) })
	local langPill = new("Frame", {
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(0.5, -4, 1, -6),
		BackgroundColor3 = C.Accent,
		BackgroundTransparency = 0.78,
		Parent = langBox,
	}, { round(8), stroke(0.55, C.Accent2) })
	local langBtns = {}
	for i, item in ipairs({ { "TH", "ไทย" }, { "EN", "English" } }) do
		local code = item[1]
		local b = new("TextButton", {
			Position = UDim2.fromScale((i - 1) / 2, 0),
			Size = UDim2.fromScale(0.5, 1),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = item[2],
			Font = Enum.Font.GothamMedium,
			TextSize = 12.5,
			TextColor3 = C.Mut,
			ZIndex = 2,
			Parent = langBox,
		})
		b.MouseEnter:Connect(function()
			if self.Lang ~= code then
				tween(b, 0.15, { TextColor3 = C.Text })
			end
		end)
		b.MouseLeave:Connect(function()
			if self.Lang ~= code then
				tween(b, 0.15, { TextColor3 = C.Mut })
			end
		end)
		b.Activated:Connect(function()
			self:SetLang(code)
		end)
		langBtns[code] = b
	end
	self.PaintLang = function(instant)
		local t = instant and 0 or 0.25
		tween(langPill, t, { Position = self.Lang == "TH" and UDim2.fromOffset(3, 3) or UDim2.new(0.5, 1, 0, 3) })
		for code, b in pairs(langBtns) do
			local on = code == self.Lang
			b.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
			tween(b, t, { TextColor3 = on and C.Text or C.Mut })
		end
	end
	self.PaintLang(true)

	self.NavScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 108),
		Size = UDim2.new(0, SIDE - 10, 1, -108 - 76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.White,
		ScrollBarImageTransparency = 0.8,
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		Parent = win,
	})
	self.Nav = new("Frame", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -18, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = self.NavScroll,
	}, { new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })
	self.NavOrder = 0
	self.Indicator = new("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(3, 18),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Visible = false,
		Parent = self.NavScroll,
	}, { round(UDim.new(0, 2)) })

	local lp = Players.LocalPlayer
	local user = opts.User or {}
	local uc = new("Frame", {
		Position = UDim2.new(0, 14, 1, -66),
		Size = UDim2.fromOffset(SIDE - 28, 52),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.965,
		Parent = win,
	}, { round(12), stroke(0.93) })
	local av = new("ImageLabel", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = C.Hero1,
		Image = lp and ("rbxthumb://type=AvatarHeadShot&id=" .. lp.UserId .. "&w=48&h=48") or "",
		Parent = uc,
	}, { round() })
	new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 2, 1, 2),
		Size = UDim2.fromOffset(11, 11),
		BackgroundColor3 = C.Good,
		Parent = av,
	}, { round(), stroke(0, C.Win2, 2) })
	text({ Position = UDim2.fromOffset(52, 10), Size = UDim2.fromOffset(110, 16), Text = user.Name or (lp and lp.DisplayName) or "Player", Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd, Parent = uc })
	self.Tier = text({ Position = UDim2.fromOffset(52, 28), Size = UDim2.fromOffset(110, 13), Font = Enum.Font.GothamBold, TextSize = 10.5, TextColor3 = C.Accent2, Parent = uc })
	self:_tx(self.Tier, user.Tier or { th = "คีย์ฟรี", en = "Free key" }, string.upper)

	self.HeadTitle = text({ Position = UDim2.fromOffset(MAIN_X, 20), Size = UDim2.fromOffset(300, 26), Text = "", Font = Enum.Font.GothamBold, TextSize = 22, Parent = win })
	self.HeadDesc = text({ Position = UDim2.fromOffset(MAIN_X, 48), Size = UDim2.fromOffset(330, 16), Text = "", TextSize = 12.5, TextColor3 = C.Mut, Parent = win })
	self:OnLang(function()
		local cur = self.Current
		if cur then
			self.HeadTitle.Text = tostring(self:T(cur.Name))
			self.HeadDesc.Text = tostring(self:T(cur.Desc))
		end
	end)

	local function iconButton(name, x, onClick, hover)
		local b = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, x, 0, 22),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = C.White,
			BackgroundTransparency = 0.95,
			AutoButtonColor = false,
			Text = "",
			Parent = win,
		}, { round(9), stroke(0.92) })
		self:_icon(b, name, 18, Color3.fromRGB(200, 196, 215), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		local sc = new("UIScale", { Parent = b })
		b.MouseEnter:Connect(function()
			tween(b, 0.15, { BackgroundColor3 = hover or C.White, BackgroundTransparency = hover and 0.75 or 0.9 })
		end)
		b.MouseLeave:Connect(function()
			tween(b, 0.15, { BackgroundColor3 = C.White, BackgroundTransparency = 0.95 })
			tween(sc, 0.15, { Scale = 1 })
		end)
		b.MouseButton1Down:Connect(function()
			tween(sc, 0.1, { Scale = 0.9 })
		end)
		b.MouseButton1Up:Connect(function()
			tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		b.Activated:Connect(onClick)
		return b
	end
	iconButton("close", -22, function()
		self:Close()
	end, C.Bad)
	iconButton("minus", -60, function()
		self:Hide()
	end)
	local chip = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -98, 0, 22),
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.965,
		Parent = win,
	}, {
		round(9),
		stroke(0.92),
		new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 10) }),
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local keyLbl = text({
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0.9,
		BackgroundColor3 = C.White,
		Text = self.ToggleKey.Name,
		Font = Enum.Font.GothamBold,
		TextSize = 11.5,
		Parent = chip,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = keyLbl })
	round(6).Parent = keyLbl
	self:_tx(text({ LayoutOrder = 2, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, TextSize = 11.5, TextColor3 = C.Mut, Parent = chip }), { th = "เพื่อซ่อน", en = "to hide" })

	self.Pages = new("Frame", {
		Position = UDim2.fromOffset(MAIN_X, 80),
		Size = UDim2.new(0, MAIN_W + 8, 1, -96),
		BackgroundTransparency = 1,
		Parent = win,
	})

	local cam = workspace.CurrentCamera
	local vp0 = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local wp = self.Saved.__win
	if type(wp) == "table" and tonumber(wp[1]) and tonumber(wp[2]) then
		self.WinPos = wp
		holder.Position = UDim2.new(0.5, math.clamp(wp[1], -vp0.X / 2 + 80, vp0.X / 2 - 80), 0.5, math.clamp(wp[2], -vp0.Y / 2 + 40, vp0.Y / 2 - 40))
	end

	local drag = new("Frame", { Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE - 200, 0, 72), BackgroundTransparency = 1, Parent = win })
	local drag2 = new("Frame", { Size = UDim2.fromOffset(SIDE, 62), BackgroundTransparency = 1, Parent = win })
	for _, d in ipairs({ drag, drag2 }) do
		d.InputBegan:Connect(function(input)
			if not isPress(input) then
				return
			end
			local start, from = Vector2.new(input.Position.X, input.Position.Y), holder.Position
			self:_drag(function(pos)
				local delta = pos - start
				holder.Position = UDim2.new(from.X.Scale, from.X.Offset + delta.X, from.Y.Scale, from.Y.Offset + delta.Y)
			end, function()
				self.WinPos = { holder.Position.X.Offset, holder.Position.Y.Offset }
				self:_changed()
			end)
		end)
	end

	self.Toasts = new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.fromOffset(300, 400),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	self.ToastScale = new("UIScale", { Parent = self.Toasts })
	self.ToastN = 0

	local fab = new("ImageButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -20),
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = C.Win,
		AutoButtonColor = false,
		Visible = false,
		Parent = gui,
	}, { round(16), stroke(0.55, C.Accent, 1.5) })
	self.FabScale = new("UIScale", { Parent = fab })
	local fp = self.Saved.__fab
	if type(fp) == "table" and tonumber(fp[1]) and tonumber(fp[2]) then
		self.FabPos = fp
		fab.Position = UDim2.new(0, math.clamp(fp[1], 8, math.max(8, vp0.X - 60)), 1, math.clamp(fp[2], -vp0.Y + 60, -8))
	end
	if self.Logo then
		new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Image = self.Logo, ResampleMode = Enum.ResamplerMode.Pixelated, Parent = fab })
	else
		text({ Size = UDim2.fromScale(1, 1), Text = "E", Font = Enum.Font.GothamBlack, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Parent = fab })
	end
	fab.MouseEnter:Connect(function()
		tween(self.FabScale, 0.2, { Scale = 1.08 }, Enum.EasingStyle.Back)
	end)
	fab.MouseLeave:Connect(function()
		tween(self.FabScale, 0.2, { Scale = 1 })
	end)
	fab.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		local start, from = Vector2.new(input.Position.X, input.Position.Y), fab.Position
		self.FabMoved = false
		self:_drag(function(pos)
			local d = pos - start
			if not self.FabMoved and d.Magnitude < 6 then
				return
			end
			if not self.FabMoved then
				self.FabMoved = true
				tween(self.FabScale, 0.2, { Scale = 1.12 }, Enum.EasingStyle.Back)
			end
			local vs = gui.AbsoluteSize
			local sz = fab.AbsoluteSize
			local x = math.clamp(from.X.Offset + d.X, 8, math.max(8, vs.X - sz.X - 8))
			local y = math.clamp(from.Y.Offset + d.Y, -vs.Y + sz.Y + 8, -8)
			fab.Position = UDim2.new(0, x, 1, y)
		end, function()
			if self.FabMoved then
				tween(self.FabScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
				self.FabPos = { fab.Position.X.Offset, fab.Position.Y.Offset }
				self:_changed()
			end
		end)
	end)
	fab.Activated:Connect(function()
		if self.FabMoved then
			self.FabMoved = false
			return
		end
		self:Show()
	end)
	self.Fab = fab

	local function fit()
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local s = math.clamp(math.min((vp.X - 24) / W, (vp.Y - 24) / H), 0.45, 1)
		self.FitScale.Scale = s
		self.ToastScale.Scale = math.max(s, 0.75)
	end
	fit()
	if cam then
		table.insert(self.Conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	end

	table.insert(self.Conns, UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
	end))
	table.insert(self.Conns, UserInputService.InputChanged:Connect(function(input)
		if self.DragFn and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			self.DragFn(Vector2.new(input.Position.X, input.Position.Y))
		end
	end))
	table.insert(self.Conns, UserInputService.InputEnded:Connect(function(input)
		if self.DragFn and isPress(input) then
			local done = self.DragEnd
			self.DragFn, self.DragEnd = nil, nil
			if done then
				done()
			end
		end
	end))

	gui.Parent = guiParent()
	tween(self.OpenScale, 0.4, { Scale = 1 })
	return self
end

function Hub:_drag(fn, onEnd)
	self.DragFn, self.DragEnd = fn, onEnd
end

function Hub:Show()
	if self.Open then
		return
	end
	self.Open = true
	tween(self.FabScale, 0.15, { Scale = 0.6 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In).Completed:Once(function()
		if not self.Open then
			return
		end
		self.Fab.Visible = false
	end)
	self.OpenF.Visible = true
	self.OpenScale.Scale = 0.94
	self.OpenF.Position = UDim2.fromOffset(0, 10)
	tween(self.OpenScale, 0.36, { Scale = 1 })
	tween(self.OpenF, 0.36, { Position = UDim2.fromOffset(0, 0) })
	if self.Current then
		self.Current:_replay()
	end
end

function Hub:Hide()
	if not self.Open then
		return
	end
	self.Open = false
	self.DragFn = nil
	tween(self.OpenF, 0.2, { Position = UDim2.fromOffset(0, 8) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(self.OpenScale, 0.2, { Scale = 0.95 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In).Completed:Once(function()
		if self.Open then
			return
		end
		self.OpenF.Visible = false
		self.Fab.Visible = true
		self.FabScale.Scale = 0.5
		tween(self.FabScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

function Hub:Toggle()
	if self.Open then
		self:Hide()
	else
		self:Show()
	end
end

function Hub:Notify(opts)
	opts = opts or {}
	self.ToastN += 1
	local dur = opts.Duration or 3.2
	local slot = new("Frame", { LayoutOrder = self.ToastN, Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Parent = self.Toasts })
	local body = new("Frame", {
		Position = UDim2.fromOffset(330, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Win,
		BackgroundTransparency = 0.04,
		ClipsDescendants = true,
		Parent = slot,
	}, { round(16), stroke(0.88) })
	local tile = new("Frame", {
		Position = UDim2.fromOffset(14, 15),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = opts.Error and C.Bad or C.Accent,
		Parent = body,
	}, { round(10) })
	local ic = self:_icon(tile, opts.Icon or (opts.Error and "close" or "check"), 22, C.White, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	local icScale = new("UIScale", { Scale = 0.3, Parent = ic })
	text({ Position = UDim2.fromOffset(60, 14), Size = UDim2.new(1, -72, 0, 17), Text = tostring(self:T(opts.Title) or ""), Font = Enum.Font.GothamBold, TextSize = 13.5, TextTruncate = Enum.TextTruncate.AtEnd, Parent = body })
	text({ Position = UDim2.fromOffset(60, 33), Size = UDim2.new(1, -72, 0, 15), Text = tostring(self:T(opts.Text) or ""), TextSize = 11.5, TextColor3 = C.Mut, TextTruncate = Enum.TextTruncate.AtEnd, Parent = body })
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = opts.Error and C.Bad or C.Accent2,
		BorderSizePixel = 0,
		Parent = body,
	})
	tween(body, 0.42, { Position = UDim2.fromOffset(0, 0) })
	tween(icScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.15)
	tween(bar, dur, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear).Completed:Once(function()
		tween(body, 0.24, { Position = UDim2.fromOffset(330, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In).Completed:Once(function()
			tween(slot, 0.2, { Size = UDim2.new(1, 0, 0, 0) }).Completed:Once(function()
				slot:Destroy()
			end)
		end)
	end)
end

function Hub:Tab(opts)
	opts = opts or {}
	local tab = setmetatable({ Hub = self, Name = opts.Name or "Tab", Desc = opts.Desc or "", Anim = {}, StatList = {}, Order = 0 }, Tab)
	tab.Key = tostring(key(tab.Name))
	if opts.Section and key(opts.Section) ~= self.LastSection then
		self.LastSection = key(opts.Section)
		self.NavOrder += 1
		local sec = caps(opts.Section, {
			LayoutOrder = self.NavOrder,
			Size = UDim2.new(1, 0, 0, #self.Tabs == 0 and 22 or 34),
			TextYAlignment = Enum.TextYAlignment.Bottom,
			Parent = self.Nav,
		}, self)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingBottom = UDim.new(0, 6), Parent = sec })
	end
	self.NavOrder += 1
	local btn = new("TextButton", {
		LayoutOrder = self.NavOrder,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = C.Accent,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = self.Nav,
	}, { round(10) })
	tab.Btn = btn
	tab.Icon = self:_icon(btn, opts.Icon or "star", 21, C.Mut, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0) })
	tab.Label = text({ Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -70, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = C.Mut, Parent = btn })
	self:_tx(tab.Label, tab.Name)
	tab.Badge = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.92,
		Text = tostring(opts.Badge or ""),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.Mut,
		Visible = opts.Badge ~= nil,
		Parent = btn,
	}, { round() })
	btn.MouseEnter:Connect(function()
		if self.Current ~= tab then
			tween(tab.Label, 0.15, { TextColor3 = C.Text })
			tween(btn, 0.15, { BackgroundTransparency = 0.96 })
		end
	end)
	btn.MouseLeave:Connect(function()
		if self.Current ~= tab then
			tween(tab.Label, 0.15, { TextColor3 = C.Mut })
			tween(btn, 0.15, { BackgroundTransparency = 1 })
		end
	end)
	btn.Activated:Connect(function()
		tab:Select()
	end)

	tab.Page = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = C.Accent2,
		ScrollBarImageTransparency = 0.5,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = self.Pages,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }),
	})

	table.insert(self.Tabs, tab)
	if not self.Current then
		task.defer(function()
			if not self.Current then
				tab:Select()
			end
		end)
	end
	return tab
end

function Tab:SetBadge(n)
	self.Badge.Text = tostring(n or "")
	self.Badge.Visible = n ~= nil and n ~= 0
end

function Tab:Select()
	local hub = self.Hub
	if hub.Current == self then
		return
	end
	local prev = hub.Current
	hub.Current = self
	if prev then
		prev.Page.Visible = false
		tween(prev.Btn, 0.2, { BackgroundTransparency = 1 })
		tween(prev.Label, 0.2, { TextColor3 = C.Mut })
		tintIcon(prev.Icon, C.Mut)
	end
	self.Page.Visible = true
	self.Page.CanvasPosition = Vector2.zero
	tween(self.Btn, 0.2, { BackgroundTransparency = 0.82 })
	tween(self.Label, 0.2, { TextColor3 = C.Text })
	tintIcon(self.Icon, C.Accent2)

	local ind = hub.Indicator
	local y = self.Btn.AbsolutePosition.Y - hub.Nav.AbsolutePosition.Y
	local k = hub.Win.AbsoluteSize.Y / H
	if k <= 0 then
		k = 1
	end
	local target = UDim2.fromOffset(0, y / k + 9)
	if ind.Visible then
		tween(ind, 0.35, { Position = target })
	else
		ind.Position = target
		ind.Visible = true
	end

	hub.HeadTitle.Text = tostring(hub:T(self.Name))
	hub.HeadDesc.Text = tostring(hub:T(self.Desc))
	for i, o in ipairs({ hub.HeadTitle, hub.HeadDesc }) do
		o.TextTransparency = 1
		local p = o.Position
		o.Position = p + UDim2.fromOffset(0, 6)
		tween(o, 0.35, { TextTransparency = 0, Position = p }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, (i - 1) * 0.05)
	end
	self:_replay()
end

function Tab:_replay()
	for i, body in ipairs(self.Anim) do
		body.Position = UDim2.fromOffset(0, 12)
		tween(body, 0.45, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, math.min(i, 8) * 0.04)
	end
	for _, s in ipairs(self.StatList) do
		s:_replay()
	end
end

function Tab:_slot(height)
	self.Order += 1
	local slot = new("Frame", {
		LayoutOrder = self.Order,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = self.Page,
	})
	return slot
end

function Tab:_columns()
	if self.Cols then
		return self.Cols
	end
	local row = self:_slot()
	local function col(x, w)
		return new("Frame", {
			Position = UDim2.new(x, x > 0 and GAP / 2 or 0, 0, 0),
			Size = UDim2.new(w, -GAP / 2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = row,
		}, { new("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	self.Cols = { col(0, 0.535), col(0.535, 0.465) }
	return self.Cols
end

local function sparkline(parent, pts)
	local w, h = 84, 36
	local segs = {}
	for i = 1, #pts - 1 do
		local x1, y1 = (i - 1) / (#pts - 1) * w, h - pts[i] * h
		local x2, y2 = i / (#pts - 1) * w, h - pts[i + 1] * h
		local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		segs[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
			Size = UDim2.fromOffset(len + 1.5, 2),
			Rotation = math.deg(math.atan2(y2 - y1, x2 - x1)),
			BackgroundColor3 = C.White,
			BorderSizePixel = 0,
			Parent = parent,
		}, { round(UDim.new(0, 1)) })
	end
	return segs
end

function Tab:Stats(list)
	local slot = self:_slot(98)
	local total = 0
	for _, s in ipairs(list) do
		total += s.Hero and 1.45 or 1
	end
	local gaps = GAP * (#list - 1)
	local x = 0
	local out = {}
	for i, s in ipairs(list) do
		local wgt = (s.Hero and 1.45 or 1) / total
		local outer = new("Frame", {
			Position = UDim2.new(x, (i - 1) * GAP - gaps * x, 0, 0),
			Size = UDim2.new(wgt, -gaps * wgt, 1, 0),
			BackgroundTransparency = 1,
			Parent = slot,
		})
		x += wgt
		local body = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.White,
			BackgroundTransparency = s.Hero and 0 or 0.965,
			ClipsDescendants = true,
			Parent = outer,
		}, { round(18) })
		table.insert(self.Anim, body)
		local stat = { Body = body, Hub = self.Hub }
		if s.Hero then
			new("UIGradient", { Rotation = 25, Color = ColorSequence.new(C.Hero1, C.Hero2), Parent = body })
			if not self.Hub.Lite then
				local sh = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = body }, { round(18) })
				local g = new("UIGradient", {
					Rotation = 20,
					Offset = Vector2.new(-1, 0),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.42, 1),
						NumberSequenceKeypoint.new(0.5, 0.82),
						NumberSequenceKeypoint.new(0.58, 1),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Parent = sh,
				})
				tween(g, 2.4, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 1.6, -1)
				local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 23), Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 1, Parent = body }, { round() })
				local rs = stroke(0.2, C.White, 1.5)
				rs.Parent = ring
				tween(ring, 1.4, { Size = UDim2.fromOffset(20, 20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, -1)
				tween(rs, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, -1)
			end
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 23), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.White, Parent = body }, { round() })
			caps(s.Label or "", { Position = UDim2.fromOffset(32, 16), Size = UDim2.new(1, -40, 0, 14), TextColor3 = C.White, TextTransparency = 0.08, Parent = body }, self.Hub)
			local vr = new("Frame", {
				Position = UDim2.fromOffset(18, 42),
				Size = UDim2.fromOffset(0, 38),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Parent = body,
			}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }) })
			stat.Value = text({ LayoutOrder = 1, Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, Text = tostring(s.Value or ""), Font = Enum.Font.GothamBold, TextSize = 32, Parent = vr })
			self.Hub:_tx(text({ LayoutOrder = 2, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Font = Enum.Font.GothamBold, TextSize = 13, TextTransparency = 0.15, Parent = vr }), s.Unit or "")
			local sp = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18), Size = UDim2.fromOffset(84, 36), BackgroundTransparency = 1, Parent = body })
			stat.Spark = sparkline(sp, s.Spark or { 0.15, 0.32, 0.26, 0.5, 0.42, 0.66, 0.6, 0.95 })
		else
			stroke(0.93).Parent = body
			caps(s.Label or "", { Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 0, 14), Parent = body }, self.Hub)
			stat.Value = text({ Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -32, 0, 32), Text = tostring(s.Value or ""), Font = Enum.Font.GothamBold, TextSize = 26, Parent = body })
			stat.Sub = text({ Position = UDim2.fromOffset(s.Trend and 34 or 16, 70), Size = UDim2.new(1, -50, 0, 14), Text = tostring(self.Hub:T(s.Sub or "")), Font = s.Trend and Enum.Font.GothamBold or Enum.Font.Gotham, TextSize = 11.5, TextColor3 = s.Trend and C.Accent2 or C.Mut, Parent = body })
			if s.Trend then
				self.Hub:_icon(body, "trend", 16, C.Accent2, { Position = UDim2.fromOffset(14, 69) })
			end
			stat.SubVal = s.Sub or ""
			if type(s.Sub) == "table" then
				self.Hub:OnLang(function()
					stat.Sub.Text = tostring(stat.Hub:T(stat.SubVal))
				end)
			end
		end
		function stat:Set(value, sub)
			if self.Num then
				self.Num:Destroy()
				self.Num = nil
			end
			if value ~= nil then
				self.Value.Text = tostring(value)
			end
			if sub ~= nil and self.Sub then
				if type(sub) == "table" and type(self.SubVal) ~= "table" then
					local st = self
					self.Hub:OnLang(function()
						st.Sub.Text = tostring(st.Hub:T(st.SubVal))
					end)
				end
				self.SubVal = sub
				self.Sub.Text = tostring(self.Hub:T(sub))
			end
		end
		function stat:Count(to, fmt, dur)
			self.CountTo, self.Fmt, self.Dur = to, fmt, dur
			self:_replay()
		end
		function stat:_replay()
			if self.Spark then
				for j, seg in ipairs(self.Spark) do
					seg.BackgroundTransparency = 1
					tween(seg, 0.18, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.15 + j * 0.06)
				end
			end
			if not self.CountTo then
				return
			end
			if self.Num then
				self.Num:Destroy()
			end
			local fmt = self.Fmt or function(n)
				return tostring(math.floor(n + 0.5))
			end
			local nv = Instance.new("NumberValue")
			self.Num = nv
			nv.Changed:Connect(function(v)
				self.Value.Text = fmt(v)
			end)
			self.Value.Text = fmt(0)
			tween(nv, self.Dur or 1.1, { Value = self.CountTo }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0.15)
		end
		table.insert(self.StatList, stat)
		out[i] = stat
	end
	return out
end

function Tab:Card(opts)
	opts = opts or {}
	local parent
	if opts.Full then
		parent = self:_slot()
	else
		local cols = self:_columns()
		parent = cols[opts.Column == 2 and 2 or 1]
	end
	local n = #parent:GetChildren()
	local outer = new("Frame", { LayoutOrder = n, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = parent })
	local body = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.965,
		Parent = outer,
	}, {
		round(18),
		stroke(0.93),
		new("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	table.insert(self.Anim, body)
	local card = setmetatable({ Tab = self, Hub = self.Hub, Body = body, Order = 0, Title = opts.Title }, Card)
	if opts.Title then
		local head = card:_row(24)
		self.Hub:_tx(text({ Size = UDim2.new(0.6, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 14.5, Parent = head }), opts.Title)
		card.Info = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 1, 0), TextSize = 12, TextColor3 = C.Mut, TextXAlignment = Enum.TextXAlignment.Right, Parent = head })
		card.InfoVal = opts.Info or ""
		card.Info.Text = tostring(self.Hub:T(card.InfoVal))
		self.Hub:OnLang(function()
			card.Info.Text = tostring(card.Hub:T(card.InfoVal))
		end)
		card.HeadRow = head
		if opts.Collapsible then
			card.Info.Position = UDim2.new(1, -26, 0, 0)
			card.Chevron = self.Hub:_icon(head, "chevron", 18, C.Mut, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0) })
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 5, Parent = head })
			hit.Activated:Connect(function()
				card:SetFolded(not card.Folded)
			end)
			card:SetFolded(opts.Collapsed ~= false, true)
		end
	end
	return card
end

function Card:SetFolded(v, instant)
	self.Folded = v == true
	for _, ch in ipairs(self.Body:GetChildren()) do
		if ch:IsA("GuiObject") and ch ~= self.HeadRow then
			ch.Visible = not self.Folded
		end
	end
	if self.Chevron then
		if instant then
			self.Chevron.Rotation = self.Folded and 0 or 180
		else
			tween(self.Chevron, 0.25, { Rotation = self.Folded and 0 or 180 })
		end
	end
end

function Card:SetInfo(s)
	if self.Info then
		self.InfoVal = s
		self.Info.Text = tostring(self.Hub:T(s))
	end
end

function Card:_id(name, opts)
	if opts.Save == false then
		return nil
	end
	return self.Hub:_makeId(opts.Id or (self.Tab.Key .. "/" .. tostring(key(self.Title) or "") .. "/" .. tostring(key(name))))
end

function Card:_row(height, auto)
	self.Order += 1
	return new("Frame", {
		LayoutOrder = self.Order,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = auto and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		BackgroundTransparency = 1,
		Visible = not self.Folded,
		Parent = self.Body,
	})
end

function Card:_field(label, height, desc)
	local row = self:_row(nil, true)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local head
	if label then
		head = new("Frame", { LayoutOrder = -2, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Parent = row })
		caps(label, { Size = UDim2.new(0.6, 0, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head }, self.Hub)
		row:SetAttribute("Head", true)
	end
	if desc then
		self.Hub:_tx(text({ LayoutOrder = -1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 11.5, TextColor3 = C.Mut, TextWrapped = true, Parent = row }), desc)
	end
	return row, head
end

function Card:Divider()
	local r = self:_row(9)
	new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0.94, BorderSizePixel = 0, Parent = r })
end

function Card:Label(s)
	local r = self:_row(nil, true)
	local hub = self.Hub
	local val = s
	local l = text({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(hub:T(val) or ""), TextSize = 12.5, TextColor3 = C.Mut, TextWrapped = true, Parent = r })
	hub:OnLang(function()
		l.Text = tostring(hub:T(val) or "")
	end)
	return {
		Set = function(_, v)
			val = v
			l.Text = tostring(hub:T(v) or "")
		end,
	}
end

function Card:Toggle(opts)
	opts = opts or {}
	local hub = self.Hub
	local id = self:_id(opts.Name or "Toggle", opts)
	local value = opts.Default == true
	local saved = hub:_saved(id)
	if type(saved) == "boolean" then
		value = saved
	end
	local row = self:_row(54)
	local btn = new("TextButton", {
		Size = UDim2.new(1, 8, 1, 0),
		Position = UDim2.fromOffset(-4, 0),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = row,
	}, { round(12) })
	local tile = new("Frame", { Position = UDim2.fromOffset(8, 11), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = C.White, BackgroundTransparency = 0.93, Parent = btn }, { round(9) })
	local tileGrad = new("UIGradient", { Rotation = 45, Color = ColorSequence.new(C.Hero1, C.Accent), Enabled = false, Parent = tile })
	local ic = hub:_icon(tile, opts.Icon or "bolt", 21, C.Mut, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	hub:_tx(text({ Position = UDim2.fromOffset(52, opts.Desc and 10 or 0), Size = UDim2.new(1, -110, 0, opts.Desc and 17 or 54), Font = Enum.Font.GothamBold, TextSize = 13.5, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn }), opts.Name or "Toggle")
	if opts.Desc then
		hub:_tx(text({ Position = UDim2.fromOffset(52, 28), Size = UDim2.new(1, -110, 0, 15), TextSize = 11.5, TextColor3 = C.Mut, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn }), opts.Desc)
	end
	local sw = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(40, 23),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.88,
		Parent = btn,
	}, { round() })
	local swGrad = new("UIGradient", { Color = ColorSequence.new(C.Hero1, C.Accent), Enabled = false, Parent = sw })
	local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = C.Off, Parent = sw }, { round() })

	local api = {}
	local function paint(instant)
		local t = instant and 0 or 0.26
		swGrad.Enabled = value
		tileGrad.Enabled = value
		tween(sw, t, { BackgroundTransparency = value and 0 or 0.88 })
		tween(knob, t, { Position = UDim2.new(0, value and 20 or 3, 0.5, 0), BackgroundColor3 = value and C.White or C.Off }, Enum.EasingStyle.Back)
		tween(tile, t, { BackgroundTransparency = value and 0 or 0.93 })
		tintIcon(ic, value and C.White or C.Mut, t)
	end
	function api:Set(v, silent)
		value = v == true
		paint()
		hub:_changed()
		if not silent and opts.Callback then
			task.spawn(opts.Callback, value)
		end
	end
	function api:Get()
		return value
	end
	table.insert(hub.Toggles, { Api = api, Callback = opts.Callback })
	hub:_flag(id, {
		Get = function()
			return value
		end,
		Set = function(v)
			api:Set(v == true)
		end,
		Default = opts.Default == true,
	})
	btn.MouseEnter:Connect(function()
		tween(btn, 0.15, { BackgroundTransparency = 0.97 })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.15, { BackgroundTransparency = 1 })
		tween(knob, 0.15, { Size = UDim2.fromOffset(17, 17) })
	end)
	btn.MouseButton1Down:Connect(function()
		tween(knob, 0.12, { Size = UDim2.fromOffset(21, 17) })
	end)
	btn.MouseButton1Up:Connect(function()
		tween(knob, 0.2, { Size = UDim2.fromOffset(17, 17) })
	end)
	btn.Activated:Connect(function()
		api:Set(not value)
	end)
	paint(true)
	if value and opts.Callback then
		task.spawn(opts.Callback, true)
	end
	return api
end

function Card:Dropdown(opts)
	opts = opts or {}
	if opts.Multi then
		return self:_multi(opts)
	end
	local hub = self.Hub
	local items = opts.Options or {}
	local function txt(o)
		return tostring(key(type(o) == "table" and o.Text or o))
	end
	local function show(o)
		return tostring(hub:T(type(o) == "table" and o.Text or o))
	end
	local function hint(o)
		local h = type(o) == "table" and o.Hint or nil
		return h and tostring(hub:T(h)) or nil
	end
	local function out(o)
		return type(o) == "table" and (o.Value or txt(o)) or o
	end
	local function find(list, t)
		for _, it in ipairs(list) do
			if txt(it) == t then
				return it
			end
		end
	end
	local id = self:_id(opts.Label or "Dropdown", opts)
	local current = opts.Default or items[1]
	local saved = hub:_saved(id)
	local loaded = type(saved) == "string" and find(items, saved)
	local chosen = loaded and true or false
	if loaded then
		current = loaded
	end
	local row = self:_field(opts.Label, nil, opts.Desc)
	local box = new("TextButton", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.95,
		AutoButtonColor = false,
		Text = "",
		Parent = row,
	}, { round(10), stroke(0.91) })
	local lbl = new("Frame", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -44, 1, 0), BackgroundTransparency = 1, Parent = box }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local main = text({ LayoutOrder = 1, Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Font = Enum.Font.GothamBold, TextSize = 13.5, Parent = lbl })
	local sub = text({ LayoutOrder = 2, Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, TextSize = 11.5, TextColor3 = C.Mut, Parent = lbl })
	local chev = hub:_icon(box, "chevron", 18, C.Mut, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
	local list = new("ScrollingFrame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.97,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = row,
	}, {
		round(10),
		stroke(0.92),
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local open = false
	local api = {}
	local entries = {}
	local function paint()
		main.Text = current and show(current) or tostring(hub:T({ th = "เลือก…", en = "Select…" }))
		sub.Text = current and hint(current) or ""
		for _, e in ipairs(entries) do
			local on = current ~= nil and txt(e.Item) == txt(current)
			e.Label.TextColor3 = on and C.Accent2 or C.Text
			e.Check.Visible = on
		end
	end
	local function setOpen(v)
		open = v
		local h = v and (math.min(#entries, 8) * 30 + 8) or 0
		tween(chev, 0.25, { Rotation = v and 180 or 0 })
		tween(box, 0.2, { BackgroundTransparency = v and 0.92 or 0.95 })
		if v then
			list.Visible = true
		end
		tween(list, 0.28, { Size = UDim2.new(1, 0, 0, h) }).Completed:Once(function()
			if not open then
				list.Visible = false
			end
		end)
	end
	local function build()
		for _, e in ipairs(entries) do
			e.Btn:Destroy()
		end
		table.clear(entries)
		for i, it in ipairs(items) do
			local b = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.White, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = list }, { round(7) })
			local l = text({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -40, 1, 0), Text = show(it) .. (hint(it) and ("  <font color=\"#968FAF\">" .. hint(it) .. "</font>") or ""), TextSize = 13, Parent = b })
			local ck = hub:_icon(b, "check", 16, C.Accent2, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Visible = false })
			b.MouseEnter:Connect(function()
				tween(b, 0.12, { BackgroundTransparency = 0.94 })
			end)
			b.MouseLeave:Connect(function()
				tween(b, 0.12, { BackgroundTransparency = 1 })
			end)
			b.Activated:Connect(function()
				api:Set(it)
				setOpen(false)
			end)
			entries[i] = { Btn = b, Label = l, Check = ck, Item = it }
		end
		paint()
	end
	function api:Set(v, silent)
		current = v
		chosen = true
		paint()
		hub:_changed()
		if not silent and opts.Callback then
			task.spawn(opts.Callback, out(v))
		end
	end
	function api:Get()
		return current
	end
	function api:Refresh(newItems, keep)
		items = newItems or {}
		local before = current and txt(current) or nil
		local pick
		if not chosen and type(saved) == "string" then
			pick = find(items, saved)
			if pick then
				chosen = true
			end
		end
		pick = pick or (before and find(items, before))
		if pick then
			current = pick
		elseif not keep then
			current = items[1]
		end
		build()
		if open then
			setOpen(true)
		end
		local after = current and txt(current) or nil
		if after ~= before then
			hub:_changed()
			if opts.Callback and current ~= nil then
				task.spawn(opts.Callback, out(current))
			end
		end
	end
	box.Activated:Connect(function()
		setOpen(not open)
	end)
	build()
	hub:_flag(id, {
		Get = function()
			return current and txt(current) or nil
		end,
		Set = function(v)
			api:Set(find(items, v) or items[1])
		end,
		Default = opts.Default and txt(opts.Default) or (items[1] and txt(items[1])),
	})
	if loaded and opts.Callback then
		task.spawn(opts.Callback, out(current))
	end
	hub:OnLang(function()
		for _, e in ipairs(entries) do
			e.Label.Text = show(e.Item) .. (hint(e.Item) and ("  <font color=\"#968FAF\">" .. hint(e.Item) .. "</font>") or "")
		end
		paint()
	end)
	return api
end

function Card:_multi(opts)
	local hub = self.Hub
	local items = opts.Options or {}
	local function txt(o)
		return tostring(key(type(o) == "table" and o.Text or o))
	end
	local function show(o)
		return tostring(hub:T(type(o) == "table" and o.Text or o))
	end
	local id = self:_id(opts.Label or "Dropdown", opts)
	local sel = {}
	local function load(v)
		sel = {}
		if type(v) ~= "table" then
			return
		end
		for k, x in pairs(v) do
			if type(k) == "number" then
				sel[txt(x)] = true
			elseif x then
				sel[tostring(k)] = true
			end
		end
	end
	load(opts.Default)
	local saved = hub:_saved(id)
	local loaded = type(saved) == "table"
	if loaded then
		load(saved)
	end
	local row = self:_field(opts.Label, nil, opts.Desc)
	local box = new("TextButton", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.White, BackgroundTransparency = 0.95, AutoButtonColor = false, Text = "", Parent = row }, { round(10), stroke(0.91) })
	local main = text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -44, 1, 0), Font = Enum.Font.GothamBold, TextSize = 13.5, TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
	local chev = hub:_icon(box, "chevron", 18, C.Mut, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
	local list = new("ScrollingFrame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.97,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = row,
	}, {
		round(10),
		stroke(0.92),
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local open = false
	local api = {}
	local entries = {}
	local function list_()
		local o = {}
		for _, it in ipairs(items) do
			if sel[txt(it)] then
				o[#o + 1] = txt(it)
			end
		end
		return o
	end
	local function map()
		local m = {}
		for _, k in ipairs(list_()) do
			m[k] = true
		end
		return m
	end
	local function paint()
		local s = {}
		for _, it in ipairs(items) do
			if sel[txt(it)] then
				s[#s + 1] = show(it)
			end
		end
		if #s == 0 then
			main.Text = tostring(hub:T({ th = "เลือก…", en = "Select…" }))
		elseif #s <= 2 then
			main.Text = table.concat(s, ", ")
		else
			main.Text = s[1] .. ", " .. s[2] .. "  <font color=\"#968FAF\">+" .. (#s - 2) .. "</font>"
		end
		for _, e in ipairs(entries) do
			local on = sel[txt(e.Item)] == true
			e.Label.TextColor3 = on and C.Accent2 or C.Text
			e.Check.Visible = on
		end
	end
	local function setOpen(v)
		open = v
		local h = v and (math.min(#entries, 8) * 30 + 8) or 0
		tween(chev, 0.25, { Rotation = v and 180 or 0 })
		tween(box, 0.2, { BackgroundTransparency = v and 0.92 or 0.95 })
		if v then
			list.Visible = true
		end
		tween(list, 0.28, { Size = UDim2.new(1, 0, 0, h) }).Completed:Once(function()
			if not open then
				list.Visible = false
			end
		end)
	end
	local function fire()
		hub:_changed()
		if opts.Callback then
			task.spawn(opts.Callback, map())
		end
	end
	local function build()
		for _, e in ipairs(entries) do
			e.Btn:Destroy()
		end
		table.clear(entries)
		for i, it in ipairs(items) do
			local b = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.White, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = list }, { round(7) })
			local l = text({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -40, 1, 0), Text = show(it), TextSize = 13, Parent = b })
			local ck = hub:_icon(b, "check", 16, C.Accent2, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Visible = false })
			b.MouseEnter:Connect(function()
				tween(b, 0.12, { BackgroundTransparency = 0.94 })
			end)
			b.MouseLeave:Connect(function()
				tween(b, 0.12, { BackgroundTransparency = 1 })
			end)
			b.Activated:Connect(function()
				local k = txt(it)
				sel[k] = not sel[k] or nil
				paint()
				fire()
			end)
			entries[i] = { Btn = b, Label = l, Check = ck, Item = it }
		end
		paint()
	end
	function api:Set(v, silent)
		load(v)
		paint()
		if silent then
			hub:_changed()
		else
			fire()
		end
	end
	function api:Get()
		return map()
	end
	function api:Refresh(newItems)
		local before = table.concat(list_(), "\0")
		items = newItems or {}
		build()
		if open then
			setOpen(true)
		end
		if table.concat(list_(), "\0") ~= before then
			fire()
		end
	end
	box.Activated:Connect(function()
		setOpen(not open)
	end)
	build()
	hub:_flag(id, {
		Get = function()
			local o = {}
			for k, on in pairs(sel) do
				if on then
					o[#o + 1] = k
				end
			end
			table.sort(o)
			return o
		end,
		Set = function(v)
			api:Set(v)
		end,
		Default = {},
	})
	if loaded and opts.Callback then
		task.spawn(opts.Callback, map())
	end
	hub:OnLang(function()
		for _, e in ipairs(entries) do
			e.Label.Text = show(e.Item)
		end
		paint()
	end)
	return api
end

function Card:Input(opts)
	opts = opts or {}
	local hub = self.Hub
	local id = self:_id(opts.Label or "Input", opts)
	local value = tostring(opts.Default or "")
	local saved = hub:_saved(id)
	local loaded = type(saved) == "string"
	if loaded then
		value = saved
	end
	local row = self:_field(opts.Label, nil, opts.Desc)
	local box = new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.White, BackgroundTransparency = 0.95, Parent = row }, { round(10) })
	local st = stroke(0.91)
	st.Parent = box
	local tb = new("TextBox", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = C.Text,
		PlaceholderColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = value,
		Parent = box,
	})
	local function ph()
		tb.PlaceholderText = tostring(hub:T(opts.Placeholder or "") or "")
	end
	ph()
	hub:OnLang(ph)
	local api = {}
	function api:Set(v, silent)
		value = tostring(v or "")
		tb.Text = value
		hub:_changed()
		if not silent and opts.Callback then
			task.spawn(opts.Callback, value)
		end
	end
	function api:Get()
		return value
	end
	tb.Focused:Connect(function()
		tween(box, 0.15, { BackgroundTransparency = 0.92 })
		tween(st, 0.15, { Transparency = 0.4, Color = C.Accent })
	end)
	tb.FocusLost:Connect(function()
		tween(box, 0.15, { BackgroundTransparency = 0.95 })
		tween(st, 0.15, { Transparency = 0.91, Color = C.White })
		if tb.Text ~= value then
			api:Set(tb.Text)
		end
	end)
	hub:_flag(id, {
		Get = function()
			return value
		end,
		Set = function(v)
			api:Set(v)
		end,
		Default = tostring(opts.Default or ""),
	})
	if loaded and opts.Callback then
		task.spawn(opts.Callback, value)
	end
	return api
end

function Card:Log(opts)
	opts = opts or {}
	local max = opts.MaxLines or 60
	local row = self:_row(opts.Height or 160)
	local sf = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 0.97,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = row,
	}, {
		round(10),
		stroke(0.93),
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})
	local lbl = text({ Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 11.5, TextColor3 = C.Mut, TextWrapped = true, RichText = false, TextYAlignment = Enum.TextYAlignment.Top, Parent = sf })
	local lines = {}
	local api = {}
	function api:Add(t)
		table.insert(lines, 1, os.date("%H:%M:%S") .. "  " .. tostring(t))
		while #lines > max do
			table.remove(lines)
		end
		lbl.Text = table.concat(lines, "\n")
	end
	api.Info, api.Warn, api.Error, api.Success = api.Add, api.Add, api.Add, api.Add
	function api:Clear()
		table.clear(lines)
		lbl.Text = ""
	end
	return api
end

function Card:Segment(opts)
	opts = opts or {}
	local items = opts.Options or {}
	local n = math.max(#items, 1)
	local hub = self.Hub
	local id = self:_id(opts.Label or "Segment", opts)
	local idx = 1
	for i, v in ipairs(items) do
		if opts.Default ~= nil and key(v) == key(opts.Default) then
			idx = i
		end
	end
	local saved = hub:_saved(id)
	local loaded = false
	for i, v in ipairs(items) do
		if saved ~= nil and key(v) == saved then
			idx, loaded = i, true
		end
	end
	local row = self:_field(opts.Label, nil, opts.Desc)
	local wrap = new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.White, BackgroundTransparency = 0.96, Parent = row }, { round(11), stroke(0.92) })
	local inner = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, Parent = wrap })
	local pill = new("Frame", { Size = UDim2.new(1 / n, 0, 1, 0), Position = UDim2.fromScale((idx - 1) / n, 0), BackgroundColor3 = C.White, BackgroundTransparency = 0.88, Parent = inner }, { round(8), stroke(0.9) })
	local btns = {}
	local api = {}
	local function paint(instant)
		tween(pill, instant and 0 or 0.32, { Position = UDim2.fromScale((idx - 1) / n, 0) })
		for i, b in ipairs(btns) do
			tween(b, 0.2, { TextColor3 = i == idx and C.Text or C.Mut })
		end
	end
	for i, v in ipairs(items) do
		local b = new("TextButton", {
			Position = UDim2.fromScale((i - 1) / n, 0),
			Size = UDim2.new(1 / n, 0, 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 14.5,
			TextColor3 = C.Mut,
			AutoButtonColor = false,
			ZIndex = 2,
			Parent = inner,
		})
		hub:_tx(b, v)
		b.Activated:Connect(function()
			api:Set(v)
		end)
		btns[i] = b
	end
	function api:Set(v, silent)
		for i, x in ipairs(items) do
			if key(x) == key(v) then
				idx = i
			end
		end
		paint()
		hub:_changed()
		if not silent and opts.Callback then
			task.spawn(opts.Callback, key(items[idx]))
		end
	end
	function api:Get()
		return key(items[idx])
	end
	paint(true)
	hub:_flag(id, {
		Get = function()
			return key(items[idx])
		end,
		Set = function(v)
			api:Set(v)
		end,
		Default = key(opts.Default or items[1]),
	})
	if loaded and opts.Callback then
		task.spawn(opts.Callback, key(items[idx]))
	end
	return api
end

function Card:Slider(opts)
	opts = opts or {}
	local hub = self.Hub
	local min, max, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
	local suffix = opts.Suffix or ""
	local id = self:_id(opts.Label or "Slider", opts)
	local value = math.clamp(opts.Default or min, min, max)
	local saved = hub:_saved(id)
	local loaded = type(saved) == "number"
	if loaded then
		value = math.clamp(saved, min, max)
	end
	local row, head = self:_field(opts.Label, nil, opts.Desc)
	local valLbl = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.Accent2, TextXAlignment = Enum.TextXAlignment.Right, Parent = head or row })
	local area = new("TextButton", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = row })
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = C.White, BackgroundTransparency = 0.9, Parent = area }, { round() })
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, Parent = track }, { round(), new("UIGradient", { Color = ColorSequence.new(C.Accent2, C.Accent) }) })
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = C.White, ZIndex = 2, Parent = track }, { round(), stroke(0.45, C.Accent, 3) })
	local ksc = new("UIScale", { Parent = knob })
	local api = {}
	local function fmt(v)
		if opts.Format then
			return opts.Format(v)
		end
		local s = step < 1 and string.format("%." .. tostring(math.max(0, math.ceil(-math.log10(step)))) .. "f", v) or tostring(math.floor(v + 0.5))
		return s .. tostring(hub:T(suffix))
	end
	local function paint(instant)
		local p = (value - min) / math.max(max - min, 1e-9)
		local t = instant and 0 or 0.12
		tween(fill, t, { Size = UDim2.fromScale(p, 1) }, Enum.EasingStyle.Quad)
		tween(knob, t, { Position = UDim2.fromScale(p, 0.5) }, Enum.EasingStyle.Quad)
		valLbl.Text = fmt(value)
	end
	local function setFromX(x, fire)
		local ap, as = track.AbsolutePosition.X, track.AbsoluteSize.X
		local p = math.clamp((x - ap) / math.max(as, 1), 0, 1)
		local v = min + (max - min) * p
		v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		if v ~= value then
			value = v
			paint()
			hub:_changed()
			if fire and opts.Callback then
				task.spawn(opts.Callback, value)
			end
		end
	end
	function api:Set(v, silent)
		value = math.clamp(v, min, max)
		paint()
		hub:_changed()
		if not silent and opts.Callback then
			task.spawn(opts.Callback, value)
		end
	end
	function api:Get()
		return value
	end
	area.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		tween(ksc, 0.2, { Scale = 1.2 }, Enum.EasingStyle.Back)
		setFromX(input.Position.X, true)
		hub:_drag(function(pos)
			setFromX(pos.X, true)
		end, function()
			tween(ksc, 0.2, { Scale = 1 })
		end)
	end)
	paint(true)
	if type(suffix) == "table" then
		hub:OnLang(function()
			valLbl.Text = fmt(value)
		end)
	end
	hub:_flag(id, {
		Get = function()
			return value
		end,
		Set = function(v)
			api:Set(v)
		end,
		Default = math.clamp(opts.Default or min, min, max),
	})
	if loaded and opts.Callback then
		task.spawn(opts.Callback, value)
	end
	return api
end

function Card:Button(opts)
	opts = opts or {}
	local hub = self.Hub
	local row = self:_row(44)
	local primary = opts.Primary ~= false
	local btn = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.White,
		BackgroundTransparency = primary and 0 or 0.94,
		AutoButtonColor = false,
		Text = "",
		Parent = row,
	}, { round(12) })
	local grad = new("UIGradient", { Color = ColorSequence.new(C.Hero1, C.Accent), Enabled = primary, Parent = btn })
	if not primary then
		stroke(0.9).Parent = btn
	end
	local glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 1, Parent = btn }, { round(12) })
	local sc = new("UIScale", { Parent = btn })
	local content = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = btn }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local ic = hub:_icon(content, opts.Icon or "bolt", 21, C.White, { LayoutOrder = 1 })
	local lbl = text({ LayoutOrder = 2, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = tostring(hub:T(opts.Text or "Button")), Font = Enum.Font.GothamBold, TextSize = 14, Parent = content })
	local state = "idle"
	local spin
	local function setState(s, msg)
		state = s
		if spin then
			spin:Cancel()
			spin = nil
			ic.Rotation = 0
		end
		local name, label, colors = opts.Icon or "bolt", opts.Text or "Button", ColorSequence.new(C.Hero1, C.Accent)
		if s == "loading" then
			name, label = "spinner", opts.LoadingText or { th = "กำลังทำงาน…", en = "Working…" }
		elseif s == "done" then
			name, label = "check", msg or opts.DoneText or { th = "เสร็จแล้ว", en = "Done" }
		elseif s == "error" then
			name, label, colors = "close", msg or { th = "ล้มเหลว", en = "Failed" }, ColorSequence.new(C.Bad, Color3.fromRGB(220, 70, 100))
		end
		if hub.Sheet and ICONS[name] and ic:IsA("ImageLabel") then
			ic.ImageRectOffset = Vector2.new(ICONS[name][1], ICONS[name][2])
		end
		grad.Color = colors
		if s ~= "idle" and not primary then
			grad.Enabled = true
			btn.BackgroundTransparency = 0
		elseif s == "idle" and not primary then
			grad.Enabled = false
			btn.BackgroundTransparency = 0.94
		end
		lbl.Text = tostring(hub:T(label))
		if s == "loading" then
			spin = spinIcon(ic)
		end
		local isc = ic:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = ic })
		isc.Scale = 0.4
		tween(isc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	btn.MouseEnter:Connect(function()
		tween(glow, 0.15, { BackgroundTransparency = 0.9 })
	end)
	btn.MouseLeave:Connect(function()
		tween(glow, 0.15, { BackgroundTransparency = 1 })
		tween(sc, 0.15, { Scale = 1 })
	end)
	btn.MouseButton1Down:Connect(function()
		tween(sc, 0.1, { Scale = 0.97 })
	end)
	btn.MouseButton1Up:Connect(function()
		tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	btn.Activated:Connect(function()
		if state ~= "idle" then
			return
		end
		if not opts.Callback then
			return
		end
		setState("loading")
		task.spawn(function()
			local ok, res = pcall(opts.Callback)
			if not hub.Gui then
				return
			end
			if ok then
				setState("done", (type(res) == "string" or type(res) == "table") and res or nil)
			else
				setState("error")
				hub:Notify({ Title = opts.Text or { th = "ผิดพลาด", en = "Error" }, Text = tostring(res), Error = true })
			end
			task.wait(1.6)
			if hub.Gui then
				setState("idle")
			end
		end)
	end)
	hub:OnLang(function()
		if state == "idle" then
			lbl.Text = tostring(hub:T(opts.Text or "Button"))
		end
	end)
	return {
		SetText = function(_, s)
			opts.Text = s
			if state == "idle" then
				lbl.Text = tostring(hub:T(s))
			end
		end,
	}
end

function Hub:Alive()
	return self.Live == true
end

function Hub:Connect(signal, fn)
	local c = signal:Connect(fn)
	if self.Live then
		table.insert(self.Conns, c)
	else
		c:Disconnect()
	end
	return c
end

function Hub:Close()
	if not self.Live or self.Closing then
		return
	end
	self.Closing = true
	self.DragFn, self.DragEnd = nil, nil
	tween(self.OpenF, 0.22, { Position = UDim2.fromOffset(0, 10) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(self.OpenScale, 0.22, { Scale = 0.92 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	task.delay(0.24, function()
		self:Destroy()
	end)
end

function Hub:_loadConfig(opts)
	self.Flags, self.FlagIds, self.Saved = {}, {}, {}
	if opts.Config == false or not (writefile and readfile) then
		return
	end
	local folder = opts.ConfigFolder or "EndHub"
	self.ConfigPath = folder .. "/" .. tostring(opts.ConfigName or game.PlaceId) .. ".json"
	pcall(function()
		if makefolder and not (isfolder and isfolder(folder)) then
			makefolder(folder)
		end
	end)
	local ok, data = pcall(function()
		if isfile and not isfile(self.ConfigPath) then
			return nil
		end
		return HttpService:JSONDecode(readfile(self.ConfigPath))
	end)
	if ok and type(data) == "table" then
		self.Saved = data
	end
end

function Hub:_makeId(id)
	local base, n = id, 1
	while self.FlagIds[id] do
		n += 1
		id = base .. "#" .. n
	end
	self.FlagIds[id] = true
	return id
end

function Hub:_saved(id)
	if id then
		return self.Saved[id]
	end
end

function Hub:_flag(id, entry)
	if id then
		self.Flags[id] = entry
	end
end

function Hub:_changed()
	if not self.ConfigPath or not self.Live then
		return
	end
	self.Dirty = true
	if self.SaveQueued then
		return
	end
	self.SaveQueued = true
	task.delay(1, function()
		self.SaveQueued = false
		self:SaveConfig()
	end)
end

function Hub:SaveConfig()
	if not self.ConfigPath or not self.Dirty then
		return
	end
	self.Dirty = false
	local out = {}
	for k, v in pairs(self.Saved) do
		out[k] = v
	end
	for id, f in pairs(self.Flags) do
		out[id] = f.Get()
	end
	out.__win = self.WinPos
	out.__fab = self.FabPos
	out.__lang = self.Lang
	self.Saved = out
	pcall(writefile, self.ConfigPath, HttpService:JSONEncode(out))
end

function Hub:ResetConfig()
	for _, f in pairs(self.Flags) do
		f.Set(f.Default)
	end
	self.WinPos, self.FabPos = nil, nil
	self.Holder.Position = UDim2.fromScale(0.5, 0.5)
	self.Fab.Position = UDim2.new(0, 20, 1, -20)
	self.Saved = {}
	self.Dirty = true
	self:SaveConfig()
end

function Hub:OnDestroy(fn)
	table.insert(self.Cleanups, fn)
end

function Hub:Destroy()
	if not self.Live then
		return
	end
	self:SaveConfig()
	self.Live = false
	self.DragFn, self.DragEnd = nil, nil
	for _, t in ipairs(self.Toggles) do
		if t.Callback and t.Api:Get() then
			task.spawn(pcall, t.Callback, false)
		end
	end
	for _, fn in ipairs(self.Cleanups) do
		task.spawn(pcall, fn)
	end
	table.clear(self.Cleanups)
	table.clear(self.LangHooks)
	self.PaintLang = nil
	for _, c in ipairs(self.Conns) do
		c:Disconnect()
	end
	table.clear(self.Conns)
	if self.Gui then
		self.Gui:Destroy()
		self.Gui = nil
	end
	local env = sessionEnv()
	if type(env.EndHub) == "table" and env.EndHub.Hub == self then
		env.EndHub.Hub = nil
	end
end

Hub.Loader = (function()
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")

local Loader = {}
Loader.__index = Loader

local C = {
	Bg = Color3.fromRGB(22, 18, 40),
	Bg2 = Color3.fromRGB(12, 10, 26),
	Accent = Color3.fromRGB(139, 92, 246),
	Accent2 = Color3.fromRGB(183, 156, 255),
	Light = Color3.fromRGB(212, 195, 255),
	Text = Color3.fromRGB(240, 236, 255),
	Mut = Color3.fromRGB(150, 144, 175),
	Dim = Color3.fromRGB(110, 104, 135),
	Bad = Color3.fromRGB(255, 120, 140),
}

local SAND = {
	Color3.fromRGB(226, 228, 170),
	Color3.fromRGB(210, 212, 152),
	Color3.fromRGB(236, 237, 186),
	Color3.fromRGB(196, 198, 138),
	Color3.fromRGB(219, 221, 160),
}

local W, H, PAD = 360, 388, 28
local CX, CY, RX, RY = 60, 74, 60, 17
local SEGS = 24

local function new(class, props, children)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function tween(o, t, props, style, dir, rep, rev)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, rep or 0, rev or false), props)
	tw:Play()
	return tw
end

local function round(r)
	return new("UICorner", { CornerRadius = r or UDim.new(1, 0) })
end

local function label(props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextColor3 = C.Text,
		TextSize = 12,
		ZIndex = 2,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end

local function guiParent()
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		return h
	end
	local core
	ok = pcall(function()
		core = game:GetService("CoreGui")
		local probe = Instance.new("Folder")
		probe.Parent = core
		probe:Destroy()
	end)
	if ok and core then
		return core
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function sessionEnv()
	local ok, g = pcall(function()
		return getgenv and getgenv()
	end)
	if ok and type(g) == "table" then
		return g
	end
	return shared or _G
end

local function guiRoots()
	local roots = {}
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		table.insert(roots, h)
	end
	ok, h = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and h then
		table.insert(roots, h)
	end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		table.insert(roots, pg)
	end
	return roots
end

local function cleanupSession()
	local env = sessionEnv()
	local old = env.EndHub
	env.EndHub = {}
	if type(old) == "table" then
		for _, key in ipairs({ "Hub", "Loader" }) do
			local o = old[key]
			if type(o) == "table" and type(o.Destroy) == "function" then
				pcall(o.Destroy, o)
			end
		end
	end
	for _, root in ipairs(guiRoots()) do
		pcall(function()
			for _, name in ipairs({ "EndHub", "EndHubLoader" }) do
				local g = root:FindFirstChild(name)
				while g do
					g:Destroy()
					g = root:FindFirstChild(name)
				end
			end
		end)
	end
	return env.EndHub
end

local function reducedMotion()
	local ok, v = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and v == true
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64decode(s)
	local map = {}
	for i = 1, 64 do
		map[B64:byte(i)] = i - 1
	end
	s = s:gsub("[^%w%+/=]", "")
	local out = {}
	for i = 1, #s, 4 do
		local a, b, c, d = map[s:byte(i)], map[s:byte(i + 1)], map[s:byte(i + 2)], map[s:byte(i + 3)]
		if not a or not b then
			break
		end
		local v = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
		local b1, b2, b3 = v // 65536, (v // 256) % 256, v % 256
		if not c then
			out[#out + 1] = string.char(b1)
		elseif not d then
			out[#out + 1] = string.char(b1, b2)
		else
			out[#out + 1] = string.char(b1, b2, b3)
		end
	end
	return table.concat(out)
end

local function resolveLogo(opts)
	local logo = opts.Logo
	if type(logo) == "string" and logo:match("^rbxasset") then
		return logo
	end
	local customAsset = getcustomasset or getsynasset
	if not (writefile and customAsset) then
		return nil
	end
	local ok, asset = pcall(function()
		local bytes
		if opts.LogoBase64 then
			bytes = b64decode(opts.LogoBase64)
		elseif type(logo) == "string" and logo:match("^https?://") then
			bytes = game:HttpGet(logo)
		end
		if not bytes or #bytes < 8 or bytes:sub(2, 4) ~= "PNG" then
			return nil
		end
		local path = "endhub_logo.png"
		writefile(path, bytes)
		return customAsset(path)
	end)
	return ok and asset or nil
end

local function mosaic(parent)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = parent })
	local rng = Random.new(7)
	for y = 0, 7 do
		for x = 0, 7 do
			local c = SAND[rng:NextInteger(1, #SAND)]
			if x == 7 or y == 7 then
				c = c:Lerp(Color3.new(0, 0, 0), 0.22)
			elseif x == 0 or y == 0 then
				c = c:Lerp(Color3.new(1, 1, 1), 0.12)
			end
			new("Frame", {
				BorderSizePixel = 0,
				BackgroundColor3 = c,
				Position = UDim2.fromScale(x / 8, y / 8),
				Size = UDim2.new(1 / 8, 1, 1 / 8, 1),
				Parent = holder,
			})
		end
	end
	return holder
end

local function checkMark(parent)
	local m = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = parent })
	local sc = new("UIScale", { Scale = 0, Parent = m })
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(5.6, 8.6),
		Size = UDim2.fromOffset(2, 5),
		Rotation = -45,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = m,
	}, { round(UDim.new(0, 1)) })
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(9.1, 7.1),
		Size = UDim2.fromOffset(2, 8.5),
		Rotation = 40,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = m,
	}, { round(UDim.new(0, 1)) })
	return sc
end

function Loader.new(opts)
	opts = opts or {}
	local session = cleanupSession()
	local self = setmetatable({}, Loader)
	session.Loader = self
	self.Reduce = opts.ReducedMotion or reducedMotion()
	self.Lite = opts.Lite == true
	self.Tips = opts.Tips or {
		"Tip: press RightShift to hide the hub",
		"Auto Farm picks up again after a rejoin",
		"Settings save per account",
		"Pin your favourite tabs from the sidebar",
	}
	self.Value, self.Target, self.Lit, self.Shown = 1, 1, 0, 0
	self.Conns = {}
	self.Alive = true

	local gui = new("ScreenGui", {
		Name = "EndHubLoader",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 9999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.Gui = gui

	self.Dim = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 3, 14),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	self.ViewScale = new("UIScale", { Parent = holder })
	local openHolder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })
	self.OpenScale = new("UIScale", { Scale = 0.92, Parent = openHolder })

	self.Shadow = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 18),
		Size = UDim2.new(1, 90, 1, 90),
		BackgroundTransparency = 1,
		Image = "rbxassetid://6014261993",
		ImageColor3 = Color3.fromRGB(8, 2, 16),
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		Parent = openHolder,
	})

	local card = new("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = openHolder,
	}, { round(UDim.new(0, 24)) })
	self.Card = card
	new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = card,
	}, {
		round(UDim.new(0, 24)),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Bg, C.Bg2) }),
	})

	self.Border = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Parent = openHolder,
	}, { round(UDim.new(0, 24)) })
	self.Stroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 1, Thickness = 1, Parent = self.Border })

	self.Fx = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Parent = card })

	local stage = new("Frame", {
		Position = UDim2.new(0.5, -60, 0, 22),
		Size = UDim2.fromOffset(120, 124),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = card,
	})
	self.Stage = stage

	self.Glow = {}
	for i, s in ipairs({ { 156, 0.95 }, { 120, 0.92 }, { 88, 0.88 }, { 60, 0.84 } }) do
		self.Glow[i] = {
			Base = s[2],
			Frame = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(CX, 58),
				Size = UDim2.fromOffset(s[1], s[1]),
				BackgroundColor3 = C.Accent,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 1,
				Parent = stage,
			}, { round() }),
		}
	end

	self.Dots = {}
	for i = 1, 30 do
		local a = (i - 1) / 30 * math.pi * 2
		self.Dots[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CX + math.cos(a) * RX, CY + math.sin(a) * RY),
			Size = UDim2.fromOffset(2, 2),
			BackgroundColor3 = C.Accent2,
			BorderSizePixel = 0,
			ZIndex = math.sin(a) > 0 and 5 or 2,
			Parent = stage,
		})
	end

	local cubeW = new("Frame", {
		Position = UDim2.fromOffset(24, 22),
		Size = UDim2.fromOffset(72, 72),
		BackgroundTransparency = 1,
		ZIndex = 4,
		Parent = stage,
	})
	self.CubeW = cubeW
	self.CubeScale = new("UIScale", { Parent = cubeW })
	local logo = resolveLogo(opts)
	if logo then
		new("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = logo,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			ZIndex = 4,
			Parent = cubeW,
		})
	else
		mosaic(cubeW).ZIndex = 4
		cubeW.Size = UDim2.fromOffset(56, 56)
		cubeW.Position = UDim2.fromOffset(32, 30)
	end
	self.CubePos = cubeW.Position

	self.Orbs = {}
	for i = 1, 3 do
		self.Orbs[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Accent2,
			BorderSizePixel = 0,
			Parent = stage,
		}, { round(UDim.new(0, 1)) })
	end

	self.Wave = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CX, 58),
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = stage,
	}, { round() })
	self.WaveStroke = new("UIStroke", { Color = Color3.fromRGB(201, 180, 255), Thickness = 2, Transparency = 1, Parent = self.Wave })

	label({
		Position = UDim2.fromOffset(0, 150),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Text = opts.Title or "End Hub",
		Parent = card,
	})
	label({
		Position = UDim2.fromOffset(0, 170),
		Size = UDim2.new(1, 0, 0, 14),
		TextColor3 = C.Mut,
		Text = opts.Subtitle or "",
		Parent = card,
	})

	self.Pct = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 219),
		Size = UDim2.new(1, 0, 0, 46),
		Font = Enum.Font.GothamBold,
		TextSize = 44,
		RichText = true,
		Text = "",
		Parent = card,
	})
	self.PctScale = new("UIScale", { Parent = self.Pct })

	local segRow = new("Frame", {
		Position = UDim2.fromOffset(PAD, 252),
		Size = UDim2.new(1, -PAD * 2, 0, 8),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = card,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 3),
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	self.Segs = {}
	for i = 1, SEGS do
		local seg = new("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1 / SEGS, -3 * (SEGS - 1) / SEGS, 0, 8),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = segRow,
		}, { round(UDim.new(0, 2)) })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Light, C.Accent), Enabled = false, Parent = seg })
		self.Segs[i] = seg
	end
	local shineClip = new("Frame", {
		Position = segRow.Position,
		Size = segRow.Size,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = card,
	})
	local shine = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = shineClip,
	})
	self.Shine = new("UIGradient", {
		Rotation = 15,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 0.7),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-1, 0),
		Parent = shine,
	})

	local names = opts.Steps or { "Key", "Game", "Interface" }
	self.Steps = {}
	for i, name in ipairs(names) do
		local t = #names > 1 and (i - 1) / (#names - 1) or 0.5
		local item = new("Frame", {
			AnchorPoint = Vector2.new(t, 0),
			Position = UDim2.new(t, PAD - PAD * 2 * t, 0, 276),
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = card,
		}, {
			new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 7),
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local dot = new("Frame", {
			LayoutOrder = 1,
			Size = UDim2.fromOffset(15, 15),
			BackgroundColor3 = C.Accent,
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = item,
		}, { round() })
		local stroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.82, Thickness = 1.5, Parent = dot })
		local spin = new("UIGradient", {
			Enabled = false,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.7, 0),
				NumberSequenceKeypoint.new(0.72, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = stroke,
		})
		local txt = label({
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.GothamMedium,
			TextColor3 = C.Dim,
			Text = name,
			Parent = item,
		})
		self.Steps[i] = { Dot = dot, Stroke = stroke, Spin = spin, Text = txt, Check = checkMark(dot), State = "idle" }
	end

	self.Status = label({
		Position = UDim2.fromOffset(PAD, 304),
		Size = UDim2.new(1, -PAD * 2, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Mut,
		Text = "Starting…",
		Parent = card,
	})
	label({
		Position = UDim2.fromOffset(PAD, 304),
		Size = UDim2.new(1, -PAD * 2, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.Mut,
		Text = opts.Version or "",
		Parent = card,
	})
	new("Frame", {
		Position = UDim2.fromOffset(PAD, 334),
		Size = UDim2.new(1, -PAD * 2, 0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = card,
	})
	self.Tip = label({
		Position = UDim2.fromOffset(PAD, 347),
		Size = UDim2.new(1, -PAD * 2, 0, 16),
		TextColor3 = C.Mut,
		TextTransparency = 0.15,
		Text = self.Tips[1] or "",
		Parent = card,
	})

	gui.Parent = guiParent()
	self:_bind()
	self:_render()

	tween(self.Dim, 0.4, { BackgroundTransparency = 0.45 })
	tween(card, 0.34, { GroupTransparency = 0 })
	tween(self.Stroke, 0.34, { Transparency = 0.9 })
	tween(self.Shadow, 0.34, { ImageTransparency = 0.45 })
	tween(self.OpenScale, 0.34, { Scale = 1 })
	if not self.Reduce then
		self.Float = tween(cubeW, 1.2, { Position = self.CubePos - UDim2.fromOffset(0, 6) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		tween(self.Shine, 1.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
	end
	return self
end

function Loader:_bind()
	local cam = workspace.CurrentCamera
	local function fit()
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		self.ViewScale.Scale = math.clamp(math.min(vp.Y / (H + 80), vp.X / (W + 40)), 0.55, 1)
	end
	fit()
	if cam then
		table.insert(self.Conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	end

	local clock, nextPx, nextTip, tipI = 0, 0, 1.3, 1
	table.insert(self.Conns, RunService.RenderStepped:Connect(function(dt)
		clock += dt
		if self.Creep then
			self.Target += (self.Creep - self.Target) * math.min(1, dt * 1.1)
		end
		self.Value += (self.Target - self.Value) * math.min(1, dt * 7)
		if math.abs(self.Target - self.Value) < 0.05 then
			self.Value = self.Target
		end
		self:_render()

		local a = clock / 0.9
		for i, o in ipairs(self.Orbs) do
			local t = a + (i - 1) * 2.094
			local sn = math.sin(t)
			local sz = 3 + 2.5 * (sn + 1) / 2
			o.Size = UDim2.fromOffset(sz, sz)
			o.Position = UDim2.fromOffset(CX + math.cos(t) * RX, CY + sn * RY)
			o.ZIndex = sn > 0 and 5 or 3
			o.BackgroundTransparency = 0.45 * (1 - (sn + 1) / 2)
		end
		if not self.Lite then
			local ph = clock * 6
			for i, d in ipairs(self.Dots) do
				d.BackgroundTransparency = 0.45 + 0.45 * (0.5 + 0.5 * math.sin(i * 1.6 - ph))
			end
		end
		for _, s in ipairs(self.Steps) do
			if s.State == "active" then
				s.Spin.Rotation = (clock * 520) % 360
			end
		end

		if not self.Reduce and not self.Lite and clock > nextPx then
			nextPx = clock + 0.14
			self:_particle()
		end
		if clock > nextTip and #self.Tips > 1 and not self.Finishing then
			nextTip = clock + 1.3
			tipI = tipI % #self.Tips + 1
			local tip = self.Tip
			tween(tip, 0.22, { TextTransparency = 1, Position = UDim2.fromOffset(PAD, 352) }).Completed:Once(function()
				if not self.Alive then
					return
				end
				tip.Text = self.Tips[tipI]
				tip.Position = UDim2.fromOffset(PAD, 343)
				tween(tip, 0.25, { TextTransparency = 0.15, Position = UDim2.fromOffset(PAD, 347) })
			end)
		end
	end))
end

function Loader:_render()
	local v = self.Value
	local shown = math.clamp(math.floor(v + 0.5), 1, 100)
	if shown ~= self.Shown then
		self.Shown = shown
		self.Pct.Text = string.format('%d<font size="20" color="#B79CFF">%%</font>', shown)
	end
	local p = v / 100
	for _, g in ipairs(self.Glow) do
		g.Frame.BackgroundTransparency = 1 - (1 - g.Base) * (0.3 + 0.7 * p)
	end
	local want = math.floor(p * SEGS + 1e-6)
	while self.Lit < want do
		self.Lit += 1
		local seg = self.Segs[self.Lit]
		seg.BackgroundTransparency = 0
		seg.UIGradient.Enabled = true
		if self.Reduce then
			seg.Size = UDim2.new(seg.Size.X, UDim.new(0, 8))
		else
			seg.Size = UDim2.new(seg.Size.X, UDim.new(0, 2))
			tween(seg, 0.34, { Size = UDim2.new(seg.Size.X, UDim.new(0, 8)) }, Enum.EasingStyle.Back)
		end
	end
end

function Loader:_particle()
	local rng = Random.new()
	local sz = rng:NextNumber(2, 5)
	local x = rng:NextNumber(20, W - 20)
	local p = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, H + 4),
		Size = UDim2.fromOffset(sz, sz),
		BackgroundColor3 = C.Accent2,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = self.Fx,
	}, { round(UDim.new(0, 1)) })
	local tw = tween(p, rng:NextNumber(1.8, 3), {
		Position = UDim2.fromOffset(x + rng:NextNumber(-15, 15), H - rng:NextNumber(140, 300)),
		BackgroundTransparency = 1,
		Rotation = rng:NextNumber(-180, 180),
	}, Enum.EasingStyle.Quad)
	tw.Completed:Once(function()
		p:Destroy()
	end)
end

function Loader:_pop()
	if self.Reduce then
		return
	end
	self.PctScale.Scale = 1.22
	self.Pct.TextColor3 = Color3.fromRGB(217, 204, 255)
	tween(self.PctScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(self.Pct, 0.4, { TextColor3 = C.Text })
end

function Loader:SetStep(i, state)
	local s = self.Steps[i]
	if not s or s.State == state then
		return
	end
	s.State = state
	if state == "active" then
		s.Spin.Enabled = true
		s.Stroke.Color = C.Accent2
		s.Stroke.Transparency = 0
		tween(s.Text, 0.25, { TextColor3 = C.Text })
	elseif state == "done" then
		s.Spin.Enabled = false
		s.Stroke.Color = C.Accent
		tween(s.Dot, 0.25, { BackgroundTransparency = 0 })
		tween(s.Text, 0.25, { TextColor3 = Color3.fromRGB(201, 180, 255) })
		tween(s.Check, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		self:_pop()
	elseif state == "failed" then
		s.Spin.Enabled = false
		s.Stroke.Color = C.Bad
		s.Stroke.Transparency = 0
		tween(s.Text, 0.25, { TextColor3 = C.Bad })
	end
end

function Loader:SetStatus(text, color)
	self.Status.Text = text
	self.Status.TextColor3 = color or C.Mut
end

function Loader:Set(pct, status)
	self.Creep = nil
	self.Target = math.clamp(pct, 1, 100)
	if status then
		self:SetStatus(status)
	end
end

function Loader:WaitFor(pct)
	while self.Alive and self.Value < pct - 0.5 do
		task.wait()
	end
end

function Loader:Run(steps)
	local from = 1
	for i, step in ipairs(steps) do
		local to = step.To or math.floor(i / #steps * 100)
		self:SetStep(i, "active")
		self:SetStatus(step.Status or ("Loading " .. (step.Name or "") .. "…"))
		self.Creep = from + (to - from) * 0.85
		local started = os.clock()
		local ok, err = true, nil
		if step.Task then
			ok, err = pcall(step.Task, function(text)
				self:SetStatus(text)
			end)
		end
		local left = (step.Min or 0.6) - (os.clock() - started)
		if left > 0 and self.Alive then
			task.wait(left)
		end
		if not self.Alive then
			return false, "cancelled"
		end
		if not ok then
			self.Creep = nil
			self.Target = self.Value
			self:SetStep(i, "failed")
			self:SetStatus(tostring(err), C.Bad)
			task.wait(step.FailDelay or 2.5)
			self:Close()
			return false, err
		end
		self:Set(to)
		self:WaitFor(to)
		if not self.Alive then
			return false, "cancelled"
		end
		self:SetStep(i, "done")
		from = to
		task.wait(0.12)
	end
	self:Set(100, "Ready")
	self:WaitFor(100)
	if not self.Alive then
		return false, "cancelled"
	end
	self:Finish()
	if self.Finished then
		return true
	end
	return false, "cancelled"
end

function Loader:Finish()
	if self.Finishing then
		return
	end
	self.Finishing = true
	for i, s in ipairs(self.Steps) do
		if s.State ~= "done" then
			self:SetStep(i, "done")
		end
	end
	self.Creep = nil
	self.Target, self.Value = 100, 100
	self:SetStatus("Ready")
	tween(self.Stroke, 0.4, { Color = C.Accent2, Transparency = 0.4 })
	tween(self.Shadow, 0.4, { ImageColor3 = C.Accent, ImageTransparency = 0.6 })

	if not self.Reduce then
		if self.Float then
			self.Float:Cancel()
		end
		local cw = self.CubeW
		cw.Position = self.CubePos
		tween(cw, 0.7, { Rotation = -360 }, Enum.EasingStyle.Quint)
		tween(self.CubeScale, 0.25, { Scale = 1.12 }, Enum.EasingStyle.Quad).Completed:Once(function()
			tween(self.CubeScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		tween(cw, 0.25, { Position = self.CubePos - UDim2.fromOffset(0, 26) }, Enum.EasingStyle.Quad).Completed:Once(function()
			tween(cw, 0.45, { Position = self.CubePos }, Enum.EasingStyle.Bounce)
		end)

		self.Wave.Size = UDim2.fromOffset(20, 20)
		self.WaveStroke.Transparency = 0.05
		tween(self.Wave, 0.7, { Size = UDim2.fromOffset(180, 180) })
		tween(self.WaveStroke, 0.7, { Transparency = 1 })

		local rng = Random.new()
		for _ = 1, 22 do
			local ang = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(70, 160)
			local sz = rng:NextNumber(3, 7)
			local b = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(CX, 58),
				Size = UDim2.fromOffset(sz, sz),
				BackgroundColor3 = rng:NextNumber() < 0.3 and SAND[1] or C.Accent2,
				BorderSizePixel = 0,
				ZIndex = 7,
				Parent = self.Stage,
			}, { round(UDim.new(0, 1)) })
			tween(b, rng:NextNumber(0.6, 1), {
				Position = UDim2.fromOffset(CX + math.cos(ang) * d, 58 + math.sin(ang) * d),
				BackgroundTransparency = 1,
				Rotation = rng:NextNumber(-360, 360),
			}).Completed:Once(function()
				b:Destroy()
			end)
		end
		task.wait(0.85)
	else
		task.wait(0.25)
	end
	self.Finished = self.Alive
	self:Close()
end

function Loader:Close()
	if not self.Alive then
		return
	end
	local t = 0.28
	tween(self.Card, t, { GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(self.OpenScale, t, { Scale = 0.94 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(self.Stroke, t, { Transparency = 1 })
	tween(self.Shadow, t, { ImageTransparency = 1 })
	tween(self.Dim, t + 0.1, { BackgroundTransparency = 1 })
	task.wait(t + 0.1)
	self:Destroy()
end

function Loader:Destroy()
	self.Alive = false
	local env = sessionEnv()
	if type(env.EndHub) == "table" and env.EndHub.Loader == self then
		env.EndHub.Loader = nil
	end
	for _, c in ipairs(self.Conns) do
		c:Disconnect()
	end
	table.clear(self.Conns)
	if self.Gui then
		self.Gui:Destroy()
		self.Gui = nil
	end
end

return Loader
end)()

return Hub
