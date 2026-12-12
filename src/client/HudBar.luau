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
		TextScaled = false, AutoButtonColor = true,
	}, parent)
	HudBar.paint(b, color, math.min(14, h / 2), 3)
	HudBar.outline(b, 2)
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
	HudBar.paint(frame, Color3.new(1, 1, 1), 26, 5, HudBar.SUNNY)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, frame)
	-- On short screens (phones) the window stops shrinking at MIN_SCALE and its content scrolls instead.
	local body = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 8, ScrollBarImageColor3 = HudBar.RIM,
	}, frame)
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, body)
	local sheet = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
	new("UICorner", { CornerRadius = UDim.new(0, 20) }, sheet)
	new("UIStroke", { Color = HudBar.RIM, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sheet)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, sheet)
	new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, sheet)
	local title = HudBar.text(sheet, titleText, 40)
	title.LayoutOrder, title.TextXAlignment = 1, Enum.TextXAlignment.Left
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 60) }, title)
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(52, 52), Text = "X", TextSize = 30,
		Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1), ZIndex = 2,
	}, frame)
	HudBar.paint(close, HudBar.RED, 26, 4)
	HudBar.outline(close, 2)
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

-- A chunky 3D button: a coloured face on a darker lip, a glossy shine, an icon (image id or emoji) and a label.
-- It sinks onto its lip when pressed and grows a little on hover. Returns the button and a
-- function to show its red "!" badge.
local LIP = 6
function HudBar.tile(icon: string, text: string, order: number, color: Color3): (TextButton, (boolean) -> ())
	local h, s, v = color:ToHSV()
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(84, 84 + LIP)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Parent = bar
	HudBar.rays(b, UDim2.fromOffset(42, 42), 150)

	local lip = Instance.new("Frame")
	lip.Position = UDim2.fromOffset(0, LIP)
	lip.Size = UDim2.fromOffset(84, 84)
	lip.BackgroundColor3 = Color3.fromHSV(h, math.min(1, s * 1.1), v * 0.55)
	lip.Parent = b
	local face = Instance.new("Frame")
	face.Size = UDim2.fromOffset(84, 84)
	face.BackgroundColor3 = color
	face.Parent = b
	for _, f in { lip, face } do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 18)
		c.Parent = f
		local edge = Instance.new("UIStroke")
		edge.Color = HudBar.INK
		edge.Thickness = 3
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Parent = f
	end
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)) -- light top, darker bottom
	grad.Parent = face
	local hoverScale = Instance.new("UIScale")
	hoverScale.Parent = face

	-- Glossy shine across the top of the face.
	local shine = Instance.new("Frame")
	shine.Position = UDim2.fromOffset(7, 5)
	shine.Size = UDim2.new(1, -14, 0, 30)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.55
	shine.Parent = face
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 13)
	sc.Parent = shine
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	sg.Transparency = NumberSequence.new(0, 1)
	sg.Parent = shine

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
	l.Position = UDim2.new(0.5, 0, 1, -5)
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
		TweenService:Create(face, quick, { Position = UDim2.fromOffset(0, on and LIP - 1 or 0) }):Play()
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
