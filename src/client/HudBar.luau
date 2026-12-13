-- The lobby HUD shared by the client scripts: a row of big icon buttons along the bottom (hidden while
-- seated, when the table panel uses that space) and the house fonts. Each script adds its own tile.
local Players = game:GetService("Players")

local HudBar = {}

HudBar.TITLE = Enum.Font.FredokaOne -- headings, buttons, numbers: round and chunky
HudBar.BODY = Enum.Font.BuilderSansMedium -- sentences: plain and easy to read
HudBar.BODY_BOLD = Enum.Font.BuilderSansBold
HudBar.INK = Color3.fromRGB(25, 20, 40)

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global -- each tile's rays (ZIndex 0) stay behind every tile
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -10)
bar.Size = UDim2.fromOffset(0, 92 + 6)
bar.AutomaticSize = Enum.AutomaticSize.X
bar.BackgroundTransparency = 1
bar.Parent = gui
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.Padding = UDim.new(0, 14)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = bar
local barScale = Instance.new("UIScale")
barScale.Parent = bar
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	barScale.Scale = math.clamp(vp.Y / 720, 0.7, 1) -- smaller on phones, never tiny
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

-- Dark outline that keeps white text readable over the bright 3D world.
function HudBar.outline(label: GuiObject, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = HudBar.INK
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = label
	return s
end

-- ---------- house style (the Figma "Don't Spell It! – UI Redesign" style kit) ----------
HudBar.GOLD = Color3.fromRGB(255, 210, 63)
HudBar.RIM = Color3.fromRGB(224, 122, 16)
HudBar.PURPLE = Color3.fromRGB(155, 44, 240)
HudBar.GREEN = Color3.fromRGB(46, 220, 42)
HudBar.RED = Color3.fromRGB(236, 52, 66)
HudBar.BLUE = Color3.fromRGB(47, 140, 255)
HudBar.GREY = Color3.fromRGB(138, 147, 174)
HudBar.CREAM = Color3.fromRGB(255, 246, 220)
HudBar.SUNNY = ColorSequence.new(Color3.fromRGB(255, 240, 31), Color3.fromRGB(255, 150, 26)) -- window yellow to orange

-- Textured art: 9-slice images designed in Figma ("What Am I? - Match UI") and drawn by tools/render_ui.py.
-- id, slice centre (image pixels), corner scale, and for buttons the colour that picks them.
local BTN = Rect.new(34, 30, 246, 64)
HudBar.ART = {
	panelSun = { 130062257820266, Rect.new(50, 50, 590, 370), 0.5 },
	pill = { 126984243727707, Rect.new(44, 41, 156, 43), 0.45 },
	green = { 127391446666194, BTN, 0.45, HudBar.GREEN },
	gold = { 76298388458846, BTN, 0.45, Color3.fromRGB(255, 184, 31) },
	grey = { 76123943970394, BTN, 0.45, HudBar.GREY },
	red = { 119299745909636, BTN, 0.45, HudBar.RED },
	purple = { 112703075743801, BTN, 0.45, HudBar.PURPLE },
	blue = { 94049008403035, BTN, 0.45, HudBar.BLUE },
	pink = { 106147966393048, BTN, 0.45, Color3.fromRGB(240, 90, 150) },
	orange = { 71459735170238, BTN, 0.45, Color3.fromRGB(230, 150, 40) },
}
HudBar.TROPHY_IMAGE = "rbxassetid://138074776873949"
HudBar.CASH_IMAGE = "rbxassetid://92677444610326"

-- Puts art `key` on an ImageLabel (or makes one filling `parent`).
function HudBar.art(key: string, image: ImageLabel?): ImageLabel
	local a = HudBar.ART[key]
	local i = image or Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	if not image then
		i.Size = UDim2.fromScale(1, 1)
	end
	i.Image = "rbxassetid://" .. a[1]
	i.ScaleType = Enum.ScaleType.Slice
	i.SliceCenter = a[2]
	i.SliceScale = a[3]
	return i
end

-- The button art closest to a colour, so callers keep passing colours (HudBar.GREEN, tier colours...).
function HudBar.artFor(color: Color3): string
	local best, bestD = "green", math.huge
	for key, a in HudBar.ART do
		local c = a[4]
		if c then
			local d = (c.R - color.R) ^ 2 + (c.G - color.G) ^ 2 + (c.B - color.B) ^ 2
			if d < bestD then
				best, bestD = key, d
			end
		end
	end
	return best
end

-- Dresses a TextButton in button art. The button goes see-through; its BackgroundColor3 picks the art and its
-- Text, TextSize and TextColor3 are mirrored onto an outlined label on top, so callers change them as before.
function HudBar.dress(b: TextButton): ImageLabel
	b.BackgroundTransparency = 1
	b.TextTransparency = 1
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = b.ZIndex
	face.Parent = b
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(6, 1)
	label.Size = UDim2.new(1, -12, 0.86, -2)
	label.Font = HudBar.TITLE
	label.TextWrapped = true
	label.ZIndex = b.ZIndex
	label.Parent = face
	HudBar.outline(label, 2)
	local function sync()
		HudBar.art(HudBar.artFor(b.BackgroundColor3), face)
		label.Text, label.TextSize, label.TextColor3 = b.Text, b.TextSize, b.TextColor3
		face.ZIndex, label.ZIndex = b.ZIndex, b.ZIndex
	end
	for _, prop in { "BackgroundColor3", "Text", "TextSize", "TextColor3", "ZIndex" } do
		b:GetPropertyChangedSignal(prop):Connect(sync)
	end
	sync()
	b.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 3)
	end)
	for _, ev in { b.MouseButton1Up, b.MouseLeave } do
		ev:Connect(function()
			face.Position = UDim2.new()
		end)
	end
	return face
end

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local okMotion, reducedMotion = pcall(function()
	return GuiService.ReducedMotionEnabled
end)
HudBar.reducedMotion = okMotion and reducedMotion

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

-- The cartoon look: a colour shaded darker toward the bottom (or the `shade` gradient), round corners, a thick
-- ink edge. Returns the edge stroke.
function HudBar.paint(obj: GuiObject, color: Color3, radius: number, edge: number, shade: ColorSequence?): UIStroke
	obj.BackgroundColor3 = shade and Color3.new(1, 1, 1) or color
	obj.BackgroundTransparency = 0
	obj.BorderSizePixel = 0
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
	new("UIGradient", { Rotation = 90, Color = shade or ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(195, 195, 205)) }, obj)
	return new("UIStroke", { Color = HudBar.INK, Thickness = edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end

-- White outlined text, the style of every title and number.
function HudBar.text(parent: Instance?, text: string, size: number, color: Color3?): TextLabel
	local t = new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size, Font = HudBar.TITLE, TextColor3 = color or Color3.new(1, 1, 1),
		Size = UDim2.new(1, 0, 0, size + 6),
	}, parent)
	HudBar.outline(t, math.max(1.5, size / 12))
	return t
end

-- A chunky coloured button with white outlined text.
function HudBar.button(parent: Instance?, text: string, color: Color3, w: number, h: number): TextButton
	local b = new("TextButton", {
		Size = UDim2.fromOffset(w, h), Text = text, TextSize = math.floor(h * 0.45), Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1),
		TextScaled = false, AutoButtonColor = false, BackgroundColor3 = color,
	}, parent)
	HudBar.dress(b)
	return b
end

-- Light rays turning slowly behind a button, with a few twinkling stars: the "look here" glow. Parent it first
-- under the button's holder so it draws behind (or give it a low ZIndex).
local spinning = {} -- [rays frame] = its stars (not weak: Luau would drop the Instance keys)
function HudBar.rays(parent: Instance, center: UDim2, size: number, color: Color3?): Frame
	local rays = new("Frame", {
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 0,
	}, parent)
	for i = 0, 5 do
		local beam = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, math.max(8, size * 0.1)),
			Rotation = i * 30, BackgroundColor3 = color or Color3.fromRGB(255, 180, 30), BorderSizePixel = 0, ZIndex = 0,
		}, rays)
		new("UIGradient", { Transparency = NumberSequence.new({
			-- brightest just outside the button's edge, fading to nothing at the tips
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(0.8, 0.15), NumberSequenceKeypoint.new(1, 1),
		}) }, beam)
	end
	local stars = {}
	for i = 1, 4 do
		local a = math.rad(i * 90 + 45)
		stars[i] = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(center.X.Scale, center.X.Offset + math.cos(a) * size * 0.42, center.Y.Scale, center.Y.Offset + math.sin(a) * size * 0.42),
			Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "✦", TextSize = 18, Font = HudBar.TITLE,
			TextColor3 = Color3.fromRGB(255, 250, 210), ZIndex = 0,
		}, parent)
	end
	spinning[rays] = stars
	return rays
end
local function windowOpen(rays: GuiObject): boolean -- rays in a closed window needn't spin
	local gui = rays:FindFirstAncestorWhichIsA("LayerCollector")
	return gui == nil or gui.Enabled
end
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for rays, stars in spinning do
		if not rays.Parent then
			spinning[rays] = nil
		elseif rays.Visible and windowOpen(rays) then
			if not HudBar.reducedMotion then
				rays.Rotation = (t * 20) % 360
			end
			for i, s in stars do
				local k = (math.sin(t * 2.4 + i * 1.7) + 1) / 2 -- each star on its own beat
				s.TextTransparency = HudBar.reducedMotion and 0.3 or 1 - k
				s.Rotation = HudBar.reducedMotion and 0 or k * 45
			end
		end
	end
end)

-- A modal window: yellow-to-orange with an ink edge and an orange inner rim, a white outlined title at the top
-- left and a red round close button. Returns the sheet (add children with LayoutOrder 2..), show(on) and the
-- title. One window is open at a time, it pops in, and it closes when you sit down at a table.
local windows = {}
HudBar.MIN_SCALE = 0.7 -- smaller than this and text and buttons get hard to read and tap on a phone

function HudBar.window(name: string, titleText: string, w: number, fitHeight: number?): (Frame, (boolean) -> (), TextLabel)
	local wgui = new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, Enabled = false }, player:WaitForChild("PlayerGui"))
	new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Active = true }, wgui)
	local frame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true,
	}, wgui)
	frame.BackgroundTransparency = 1
	HudBar.art("panelSun").Parent = frame -- under the content: children added later draw on top
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, frame)
	-- On short screens (phones) the window stops shrinking at MIN_SCALE and its content scrolls instead.
	local body = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 8, ScrollBarImageColor3 = HudBar.RIM,
	}, frame)
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, body)
	local sheet = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, sheet)
	new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, sheet)
	local title = HudBar.text(sheet, titleText, 40)
	title.LayoutOrder, title.TextXAlignment = 1, Enum.TextXAlignment.Left
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 60) }, title)
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(52, 52), Text = "X", TextSize = 30,
		Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1), ZIndex = 2, BackgroundColor3 = HudBar.RED, AutoButtonColor = false,
	}, frame)
	HudBar.dress(close)
	local scale = new("UIScale", {}, frame)
	local fitScale = 1
	local function fitBody() -- as tall as the content, but no taller than the screen
		local vp = workspace.CurrentCamera.ViewportSize
		local content = sheet.AbsoluteSize.Y / math.max(scale.Scale, 0.01) + 8
		body.Size = UDim2.new(1, 0, 0, math.min(content, (vp.Y - 24) / fitScale - 12))
	end
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		fitScale = math.min(1, (vp.X - 24) / (w + 12), math.max(HudBar.MIN_SCALE, (vp.Y - 24) / (fitHeight or 420)))
		scale.Scale = fitScale
		fitBody()
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	sheet:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBody)
	fit()
	local function show(on: boolean)
		if on then
			for _, other in windows do
				if other ~= show then
					other(false)
				end
			end
			if not wgui.Enabled then
				body.CanvasPosition = Vector2.zero -- open at the top
			end
			if not wgui.Enabled and not HudBar.reducedMotion then
				scale.Scale = fitScale * 0.85
				TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fitScale }):Play()
			end
		end
		wgui.Enabled = on
		if on and UserInputService.GamepadEnabled then
			GuiService.SelectedObject = close
		elseif not on and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(wgui) then
			GuiService.SelectedObject = nil
		end
	end
	close.Activated:Connect(function()
		show(false)
	end)
	table.insert(windows, show)
	return sheet, show, title
end

-- Coin art (gold coin and coin pile from the Currency Icons pack, uploaded to Roblox).
HudBar.COIN_IMAGE = "rbxassetid://104633540388539"
HudBar.PILE_IMAGE = "rbxassetid://85191000209047"
-- Tile icons drawn by art/ui/draw_icons.py (512 px) and uploaded to Roblox.
HudBar.ICONS = {
	Shop = "rbxassetid://110765399766175",
	Gift = "rbxassetid://78683744262722",
	Book = "rbxassetid://74734477549926",
	Stats = "rbxassetid://92304032996243",
	Invite = "rbxassetid://100663572378070",
	Settings = "rbxassetid://99602578955361",
}

-- A coin icon. `image` picks another picture (e.g. HudBar.PILE_IMAGE). Position it like any GuiObject.
function HudBar.coin(size: number, image: string?): ImageLabel
	local c = Instance.new("ImageLabel")
	c.Size = UDim2.fromOffset(size, size)
	c.BackgroundTransparency = 1
	c.Image = image or HudBar.COIN_IMAGE
	c.ScaleType = Enum.ScaleType.Fit
	return c
end

-- A chunky 3D button: textured art in the nearest colour, an icon (image id or emoji) and a label.
-- It sinks onto its lip when pressed and grows a little on hover. Returns the button and a
-- function to show its red "!" badge.
local LIP = 6
function HudBar.tile(icon: string, text: string, order: number, color: Color3): (TextButton, (boolean) -> ())
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(84, 84 + LIP)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Parent = bar
	HudBar.rays(b, UDim2.fromOffset(42, 42), 150)

	-- the face is the button art (its darker lip is part of the image); the colour picks the art
	local face = HudBar.art(HudBar.artFor(color))
	face.Size = UDim2.fromOffset(84, 84 + LIP)
	face.Parent = b
	local hoverScale = Instance.new("UIScale")
	hoverScale.Parent = face

	if icon:match("^rbxassetid://") then
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.AnchorPoint = Vector2.new(0.5, 0)
		i.Position = UDim2.new(0.5, 0, 0, 3)
		i.Size = UDim2.fromOffset(54, 54)
		i.Image = icon
		i.ScaleType = Enum.ScaleType.Fit
		i.Parent = face
	else -- emoji fallback
		local i = Instance.new("TextLabel")
		i.BackgroundTransparency = 1
		i.Position = UDim2.fromOffset(0, 4)
		i.Size = UDim2.new(1, 0, 0, 50)
		i.Text = icon
		i.TextSize = 42
		i.Font = HudBar.TITLE
		i.Parent = face
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.Position = UDim2.new(0.5, 0, 1, -5 - LIP)
	l.Size = UDim2.new(1, -8, 0, 22)
	l.Text = text
	l.TextSize = 19
	l.TextScaled = true
	l.Font = HudBar.TITLE
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = face
	HudBar.outline(l, 2.5)

	local badge = Instance.new("TextLabel")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -6, 0, 6)
	badge.Size = UDim2.fromOffset(26, 26)
	badge.BackgroundColor3 = Color3.fromRGB(235, 50, 50)
	badge.Text = "!"
	badge.TextSize = 20
	badge.Font = HudBar.TITLE
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Visible = false
	badge.ZIndex = 2
	badge.Parent = face
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = badge
	local bs = Instance.new("UIStroke")
	bs.Color = Color3.new(1, 1, 1)
	bs.Thickness = 2
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = badge

	-- Press: the face sinks onto the lip. Hover: it grows a little.
	local quick = TweenInfo.new(0.08)
	local function sink(on)
		TweenService:Create(face, quick, { Position = UDim2.fromOffset(0, on and 3 or 0) }):Play()
	end
	local function grow(on)
		TweenService:Create(hoverScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = on and 1.06 or 1 }):Play()
	end
	b.MouseButton1Down:Connect(function() sink(true) end)
	b.MouseButton1Up:Connect(function() sink(false) end)
	b.MouseEnter:Connect(function() grow(true) end)
	b.MouseLeave:Connect(function()
		grow(false)
		sink(false)
	end)
	b.SelectionGained:Connect(function() grow(true) end)
	b.SelectionLost:Connect(function() grow(false) end)
	return b, function(on)
		badge.Visible = on
	end
end

-- Hide the bar while seated: the table panel takes the bottom of the screen.
local function watch(char)
	local hum = char:WaitForChild("Humanoid")
	local function update()
		bar.Visible = hum.SeatPart == nil
		if hum.SeatPart then
			for _, show in windows do
				show(false)
			end
		end
	end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(update)
	update()
end
player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end

return HudBar
