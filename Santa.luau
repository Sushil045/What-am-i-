-- Santa deck: Christmas decorations around the 350x350 lake deck (x -175..175, z -111..239), and the Daily / Weekly
-- Top boards left of the spawn (0, 190), facing it; the chair showroom has the south-east corner (x 84..166,
-- z 142..225). Run once in Studio's command bar; it rebuilds workspace.SantaDeck. Leaderboard.luau fills the boards'
-- rows every minute. Space used: the side strips |x| 100..175, the far end z -111..-70, the south-west corner and
-- the railing. Nothing goes on the Play Area floor (x -100..100, z -70..130) or the showroom (checked at the end).
local V = Vector3.new
local M = Enum.Material
local rad = math.rad
local DECK_TOP = 3
local CENTRE = V(0, DECK_TOP, 30) -- the Play Area's middle
local rng = Random.new(1225) -- fixed seed: the same deck every run

local old = workspace:FindFirstChild("SantaDeck")
if old then old:Destroy() end
local root = Instance.new("Model")
root.Name = "SantaDeck"
root:SetAttribute("World", "Lake")

local Ball, Cyl = Enum.PartType.Ball, Enum.PartType.Cylinder
local RED, WHITE, GREEN, GREEN2, GOLD, BLUE = "C3272B", "F4F1EA", "1F6B3A", "24784A", "D9A93A", "2E5FB8"
local BULBS = { "8C1C1C", "1C3F8C", "8C6A12", "1C7A3A" } -- neon: dark values keep their colour under bloom

local function part(parent, cf, size, hex, mat, shape)
	local p = Instance.new("Part")
	p.Anchored, p.CanTouch, p.CanCollide = true, false, size.Magnitude >= 3 -- small trim never snags a player
	p.Size, p.CFrame, p.Color = size, cf, Color3.fromHex(hex)
	p.Material = mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	if p.Material == M.Neon then p.CastShadow = false end
	p.Parent = parent
	return p
end
local function model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or root
	return m
end
local function light(p, hex, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex(hex), range, brightness, false
	l.Parent = p
end
-- On the deck at p, front (-Z) toward `look`.
local function on(p, look)
	return CFrame.lookAt(V(p.X, DECK_TOP, p.Z), V(look.X, DECK_TOP, look.Z))
end

-- ---------- Pieces ----------
local ORNAMENTS = { RED, GOLD, BLUE, "C9CED6" }
local function tree(cf, h, lit, parent)
	local m = model("ChristmasTree", parent)
	local trunkH, th = h * 0.12, h * 0.17
	part(m, cf * CFrame.new(0, trunkH / 2, 0), V(h * 0.1, trunkH, h * 0.1), "5A3A1E", M.Wood)
	for i = 0, 4 do
		local w = h * 0.62 * (1 - i * 0.16)
		local tier = cf * CFrame.new(0, trunkH + i * h * 0.15 + th / 2, 0) * CFrame.Angles(0, rad(i % 2 * 45), 0)
		part(m, tier, V(w, th, w), i % 2 == 0 and GREEN or GREEN2, M.Grass)
		part(m, tier * CFrame.new(0, th / 2 + 0.1, 0), V(w * 0.96, 0.2, w * 0.96), WHITE, M.Snow) -- snow on each tier
		for f = 0, 3 do -- each side: a bauble, and three bulbs along the bottom edge
			local side = tier * CFrame.Angles(0, rad(f * 90), 0)
			for b = -1, 1 do
				part(m, side * CFrame.new(b * w * 0.3, -th / 2 + 0.5, -w / 2 - 0.2), V(0.5, 0.5, 0.5), BULBS[(i + f + b) % 4 + 1], M.Neon, Ball)
			end
			local s = math.max(h * 0.05, 0.8)
			part(m, side * CFrame.new(w * 0.15 * (f % 2 == 0 and 1 or -1), 0, -w / 2 - s * 0.3), V(s, s, s), ORNAMENTS[(i + f) % 4 + 1], M.SmoothPlastic, Ball)
		end
	end
	-- star: two squares turned 45 degrees make an 8-point star; a second pair faces the sides
	local s = math.max(h * 0.1, 1.6)
	local top = cf * CFrame.new(0, trunkH + 4 * h * 0.15 + th + s * 0.55, 0)
	local star
	for k, turn in { 0, 45 } do
		for _, yaw in { 0, 90 } do
			star = part(m, top * CFrame.Angles(0, rad(yaw), rad(turn)), V(s, s, 0.6 - k * 0.02), "C9A227", M.Neon)
		end
	end
	if lit then light(star, "FFD58A", math.min(h, 40), 1) end
	return m
end

local function candyCane(cf, h, parent)
	local m = model("CandyCane", parent)
	local seg = h / 8
	for i = 0, 7 do
		part(m, cf * CFrame.new(0, seg * (i + 0.5), 0), V(0.9, seg, 0.9), i % 2 == 0 and RED or WHITE)
	end
	local r = 1.6 -- the hook: a half circle of short pieces from the top of the shaft over to x = 2r
	for i, deg in { 162, 126, 90, 54, 18 } do
		local a = rad(deg)
		part(m, cf * CFrame.new(r + r * math.cos(a), h + r * math.sin(a), 0) * CFrame.Angles(0, 0, a), V(0.9, 1.25, 0.9), i % 2 == 0 and RED or WHITE)
	end
	part(m, cf * CFrame.new(2 * r, h - 0.5, 0), V(0.9, 1, 0.9), RED)
	return m
end

local function gift(m, cf, s, hex, rib)
	local c = cf * CFrame.new(0, s.Y / 2, 0)
	part(m, c, s, hex)
	part(m, c, V(s.X + 0.02, s.Y + 0.02, 0.5), rib)
	part(m, c, V(0.5, s.Y + 0.04, s.Z + 0.02), rib) -- 0.01 higher than the other ribbon where they cross: no flicker
	for k = -1, 1, 2 do
		part(m, c * CFrame.new(k * 0.45, s.Y / 2 + 0.3, 0) * CFrame.Angles(0, 0, rad(k * -35)), V(0.9, 0.6, 0.3), rib)
	end
	return s.Y
end
local WRAPS = { { RED, GOLD }, { GREEN, RED }, { BLUE, WHITE }, { GOLD, RED }, { WHITE, GREEN }, { "7A3FB0", GOLD } }
local function giftPile(centre, r0, r1, n, parent)
	local m = model("Presents", parent)
	for _ = 1, n do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(r0, r1)
		local cf = CFrame.new(V(centre.X + math.cos(a) * d, DECK_TOP, centre.Z + math.sin(a) * d)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
		local s = V(rng:NextNumber(1.6, 3.6), rng:NextNumber(1.4, 3), rng:NextNumber(1.6, 3.6))
		local w = WRAPS[rng:NextInteger(1, #WRAPS)]
		local height = gift(m, cf, s, w[1], w[2])
		if rng:NextNumber() < 0.35 then -- a smaller one on top
			local w2 = WRAPS[rng:NextInteger(1, #WRAPS)]
			gift(m, cf * CFrame.new(0, height + 0.03, 0) * CFrame.Angles(0, rad(30), 0), s * 0.6, w2[1], w2[2])
		end
	end
	return m
end

local function snowman(cf, scale, parent)
	local m = model("Snowman", parent)
	local k = scale or 1
	local function at(x, y, z) return cf * CFrame.new(x * k, y * k, z * k) end
	part(m, at(0, 2.7, 0), V(6, 6, 6) * k, WHITE, M.Snow, Ball)
	part(m, at(0, 6.6, 0), V(4.4, 4.4, 4.4) * k, WHITE, M.Snow, Ball)
	part(m, at(0, 9.6, 0), V(3.2, 3.2, 3.2) * k, WHITE, M.Snow, Ball)
	for x = -1, 1, 2 do
		part(m, at(x * 0.55, 9.95, -1.4), V(0.4, 0.4, 0.4) * k, "1A1A1A", nil, Ball) -- coal eyes
		part(m, at(x * 2.9, 7.4, 0) * CFrame.Angles(0, 0, rad(x * -55)), V(0.3, 3.6, 0.3) * k, "4A2E14", M.Wood) -- stick arms
	end
	part(m, at(0, 9.55, -1.9) * CFrame.Angles(0, rad(90), 0), V(1.4, 0.4, 0.4) * k, "E8731C", nil, Cyl) -- carrot nose
	for _, dy in { 1.0, 0.1, -0.8 } do -- coal buttons on the middle ball's front
		part(m, at(0, 6.6 + dy, -math.sqrt(2.2 ^ 2 - dy ^ 2)), V(0.45, 0.45, 0.45) * k, "1A1A1A", nil, Ball)
	end
	local up = CFrame.Angles(0, 0, rad(90)) -- turns a cylinder's axis upright
	part(m, at(0, 8.2, 0) * up, V(0.8, 3.6, 3.6) * k, RED, M.Fabric, Cyl) -- scarf
	part(m, at(0.9, 7.3, -1.75) * CFrame.Angles(0, 0, rad(8)), V(0.8, 2, 0.3) * k, RED, M.Fabric)
	part(m, at(0, 11.05, 0) * up, V(0.25, 3.4, 3.4) * k, "1A1A1A", nil, Cyl) -- top hat
	part(m, at(0, 12.3, 0) * up, V(2.3, 2.3, 2.3) * k, "1A1A1A", nil, Cyl)
	part(m, at(0, 11.5, 0) * up, V(0.5, 2.36, 2.36) * k, RED, nil, Cyl)
	return m
end

local function reindeer(m, cf, glowing)
	local function at(x, y, z) return cf * CFrame.new(x, y, z) end
	local BROWN, DARK, TAN = "8A5A32", "3B2414", "C9A578"
	part(m, at(0, 4.2, 0), V(2, 2, 4.4), BROWN)
	part(m, at(0, 4.7, 2.35), V(0.9, 0.9, 0.5), WHITE) -- tail
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			part(m, at(x * 0.65, 1.6, z * 1.6), V(0.6, 3.2, 0.6), BROWN)
			part(m, at(x * 0.65, 0.2, z * 1.6), V(0.7, 0.4, 0.7), DARK)
		end
		part(m, at(x * 0.7, 7.25, -3.3), V(0.1, 0.25, 0.25), "1A1A1A") -- eyes
		part(m, at(x * 0.75, 7.6, -2.5), V(0.3, 0.6, 0.2), BROWN) -- ears
		local antler = at(x * 0.45, 8.4, -2.7) * CFrame.Angles(0, 0, rad(x * -25))
		part(m, antler, V(0.25, 2, 0.25), TAN)
		part(m, antler * CFrame.new(0, 0.5, -0.35) * CFrame.Angles(rad(-45), 0, 0), V(0.2, 0.9, 0.2), TAN)
	end
	part(m, at(0, 5.6, -2.1) * CFrame.Angles(rad(-30), 0, 0), V(1, 2.6, 1), BROWN) -- neck
	part(m, at(0, 7, -3), V(1.3, 1.3, 2), BROWN) -- head
	part(m, at(0, 5.2, -2.6), V(0.5, 0.5, 0.5), GOLD, M.Metal, Ball) -- bell
	local nose = part(m, at(0, 6.85, -4.05), V(0.55, 0.55, 0.55), glowing and "8C1010" or "1A1A1A", glowing and M.Neon or nil, Ball)
	if glowing then light(nose, "FF4040", 10, 1) end
end

local function sleigh(cf, parent)
	local m = model("SantasSleigh", parent)
	local function at(x, y, z) return cf * CFrame.new(x, y, z) end
	for x = -1, 1, 2 do
		part(m, at(x * 2.8, 0.3, 0), V(0.5, 0.6, 12), GOLD, M.Metal) -- runners
		part(m, at(x * 2.8, 1.25, -6.6) * CFrame.Angles(rad(-50), 0, 0), V(0.5, 0.5, 2.8), GOLD, M.Metal)
		for _, z in { -3, 3 } do part(m, at(x * 2.8, 1.1, z), V(0.4, 1.4, 0.4), GOLD, M.Metal) end
		part(m, at(x * 2.2, 3.6, -11), V(0.25, 0.25, 14), GOLD) -- reins to the reindeer
	end
	part(m, at(0, 2.6, 0.5), V(6.2, 1.8, 9), RED) -- body
	part(m, at(0, 3.55, 0.5), V(6.3, 0.3, 9.1), GOLD) -- gold rim
	part(m, at(0, 5, 4.2), V(6.2, 3, 1.6), RED) -- seat back
	part(m, at(0, 6.6, 4.2), V(6.3, 0.3, 1.7), GOLD)
	part(m, at(0, 3.8, -3.7) * CFrame.Angles(rad(25), 0, 0), V(6.2, 2.6, 1), RED) -- curled front
	part(m, at(0, 3.95, 0.8), V(5.6, 0.6, 3), "7A1E1E", M.Fabric) -- seat cushion
	part(m, at(0, 5.6, 2.2), V(4.2, 4.2, 4.2), "7A4A26", M.Fabric, Ball) -- the sack, presents poking out
	gift(m, at(-0.8, 7.1, 2.4) * CFrame.Angles(rad(15), rad(20), 0), V(1.6, 1.6, 1.6), RED, GOLD)
	gift(m, at(1, 7.2, 2) * CFrame.Angles(0, rad(-25), rad(-12)), V(1.4, 1.8, 1.4), BLUE, WHITE)
	local team = model("Reindeer", m)
	for row = 1, 2 do
		for x = -1, 1, 2 do
			reindeer(team, at(x * 2.6, 0, -9 - row * 7), row == 2 and x == -1) -- the front left one has a glowing nose
		end
	end
	return m
end

local function santa(cf, parent)
	local m = model("Santa", parent)
	local S = 1.6
	local function at(x, y, z) return cf * CFrame.new(x * S, y * S, z * S) end
	local function bit(where, size, hex, mat, shape) return part(m, where, size * S, hex, mat, shape) end
	for x = -1, 1, 2 do
		bit(at(x * 0.8, 0.6, -0.2), V(1.3, 1.2, 2), "1A1A1A") -- boots
		bit(at(x * 0.8, 2.2, 0), V(1.2, 2.2, 1.3), RED) -- legs
		bit(at(x * 2.7, 5.6, 0) * CFrame.Angles(0, 0, rad(x * 15)), V(1.2, 3.4, 1.2), RED) -- arms
		bit(at(x * 3.15, 3.75, 0), V(1.1, 1, 1.1), "1A1A1A") -- gloves
		bit(at(x * 0.5, 8.8, -1.25), V(0.3, 0.3, 0.1), "1A1A1A") -- eyes
	end
	bit(at(0, 5.2, 0), V(4.2, 4, 2.8), RED) -- coat
	bit(at(0, 3.3, 0), V(4.3, 0.6, 2.9), WHITE) -- fur hem
	bit(at(0, 4.4, 0), V(4.32, 0.7, 2.92), "1A1A1A") -- belt
	bit(at(0, 4.4, -1.5), V(1.1, 0.9, 0.2), GOLD, M.Metal) -- buckle
	bit(at(0, 8.4, 0), V(2.4, 2.4, 2.4), "F2C29B") -- head
	bit(at(0, 7.5, -1.05), V(2.6, 2, 0.8), WHITE) -- beard
	bit(at(0, 8.15, -1.4), V(1.6, 0.4, 0.3), WHITE) -- moustache
	bit(at(0, 8.5, -1.3), V(0.5, 0.5, 0.5), "E89A8A", nil, Ball) -- nose
	bit(at(0, 9.75, 0), V(2.7, 0.6, 2.7), WHITE) -- hat: fur band, three red steps, pompom
	bit(at(0, 10.4, 0), V(2.3, 0.9, 2.3), RED)
	bit(at(0.2, 11.2, 0), V(1.7, 0.9, 1.7), RED)
	bit(at(0.6, 11.9, 0), V(1.1, 0.8, 1.1), RED)
	bit(at(1.1, 12.2, 0), V(0.9, 0.9, 0.9), WHITE, nil, Ball)
	return m
end

local function wreath(m, cf)
	for i = 0, 9 do
		local a = i * math.pi / 5
		part(m, cf * CFrame.new(math.cos(a) * 1.2, math.sin(a) * 1.2, 0), V(0.9, 0.9, 0.9), i % 2 == 0 and GREEN or GREEN2, M.Grass, Ball)
	end
	part(m, cf * CFrame.new(0, -1.25, -0.45), V(0.9, 0.6, 0.3), RED) -- bow
	for k = -1, 1, 2 do
		part(m, cf * CFrame.new(k * 0.5, -1.2, -0.45) * CFrame.Angles(0, 0, rad(k * 30)), V(0.8, 0.5, 0.25), RED)
	end
end

-- ---------- Leaderboards: Daily Top and Weekly Top under one snowy roof, Santa in front ----------
local boards = model("Leaderboards")
local B = CFrame.new(-55, DECK_TOP, 185) * CFrame.Angles(0, rad(-90), 0) -- front (-Z) faces +X: the spawn
local function textLabel(parent, name, pos, size, text, hex, align)
	local t = Instance.new("TextLabel")
	t.Name, t.Position, t.Size, t.BackgroundTransparency = name, pos, size, 1
	t.Text, t.TextColor3, t.TextScaled, t.Font = text, Color3.fromHex(hex), true, Enum.Font.FredokaOne
	t.TextXAlignment = align or Enum.TextXAlignment.Center
	t.Parent = parent
	return t
end
local function scoreboard(x, name, title)
	local cf = B * CFrame.new(x, 14, 0)
	local panel = part(boards, cf, V(24, 20, 1), "143A24")
	panel.Name = name
	part(boards, cf * CFrame.new(0, 0, 0.2), V(25.2, 21.2, 0.8), GOLD, M.Metal) -- gold frame behind
	for _, side in { -1, 1 } do -- candy-striped posts
		for i = 0, 9 do
			part(boards, B * CFrame.new(x + side * 13.2, 1.325 + i * 2.65, 0), V(1.2, 2.65, 1.2), i % 2 == 0 and RED or WHITE)
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	gui.LightInfluence, gui.MaxDistance = 0, 250
	gui.Parent = panel
	local head = textLabel(gui, "Title", UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.15), title, "FFD45C")
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = Color3.fromHex("5A1010"), 4
	stroke.Parent = head
	textLabel(gui, "Reset", UDim2.fromScale(0.1, 0.17), UDim2.fromScale(0.8, 0.06), "Resets in —", "F4F1EA")
	-- Scrolling list: 10 rows on show, scroll (wheel or drag) for the rest of the Top 100. Must match Leaderboard.TOP.
	local rows = Instance.new("ScrollingFrame")
	rows.Name, rows.Position, rows.Size, rows.BackgroundTransparency = "Rows", UDim2.fromScale(0.04, 0.25), UDim2.fromScale(0.92, 0.72), 1
	rows.BorderSizePixel, rows.ScrollingDirection, rows.ScrollBarThickness = 0, Enum.ScrollingDirection.Y, 14
	rows.ScrollBarImageColor3, rows.CanvasSize, rows.AutomaticCanvasSize = Color3.fromHex("FFD45C"), UDim2.new(), Enum.AutomaticSize.Y
	rows.Parent = gui
	local list = Instance.new("UIListLayout")
	list.SortOrder, list.Padding = Enum.SortOrder.LayoutOrder, UDim.new(0, 5)
	list.Parent = rows
	local MEDAL = { "🥇", "🥈", "🥉" }
	for i = 1, 100 do
		local row = Instance.new("Frame")
		row.Name, row.LayoutOrder, row.Size = "Row" .. i, i, UDim2.new(1, -18, 0, 52) -- 10 x 57 px fills the 576 px list
		row.BackgroundColor3 = Color3.fromHex(i % 2 == 0 and "1C4A2E" or "8C1C1C")
		row.BackgroundTransparency, row.BorderSizePixel = 0.35, 0
		row.Visible = i <= 10 -- Leaderboard.luau shows rows past 10 once someone holds that rank
		row.Parent = rows
		Instance.new("UICorner", row).CornerRadius = UDim.new(0.3, 0)
		textLabel(row, "Rank", UDim2.fromScale(0.02, 0.1), UDim2.fromScale(0.12, 0.8), MEDAL[i] or "#" .. i, "FFD45C")
		textLabel(row, "Player", UDim2.fromScale(0.16, 0.1), UDim2.fromScale(0.56, 0.8), "—", "FFFFFF", Enum.TextXAlignment.Left)
		textLabel(row, "Score", UDim2.fromScale(0.72, 0.1), UDim2.fromScale(0.25, 0.8), "", "FFD45C", Enum.TextXAlignment.Right)
	end
end
-- local +X is world +Z here: from the spawn, Daily is on the left
scoreboard(16, "DailyBoard", "🎄 DAILY TOP 🎄")
scoreboard(-16, "WeeklyBoard", "🎁 WEEKLY TOP 🎁")
part(boards, B * CFrame.new(0, 27, 0.5), V(61, 1, 5), RED) -- roof
part(boards, B * CFrame.new(0, 27.8, 0.5), V(61.6, 0.6, 5.6), WHITE, M.Snow)
for i = 0, 29 do -- string lights along the roof's front edge
	part(boards, B * CFrame.new(-29 + i * 2, 26.2, -2.2), V(0.5, 0.5, 0.5), BULBS[i % 4 + 1], M.Neon, Ball)
end
local sign = part(boards, B * CFrame.new(0, 30.6, 0), V(36, 5, 0.6), RED)
part(boards, B * CFrame.new(0, 30.6, 0.3), V(36.6, 5.6, 0.4), GOLD, M.Metal)
local sg = Instance.new("SurfaceGui")
sg.Face, sg.SizingMode, sg.PixelsPerStud, sg.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0
sg.Parent = sign
textLabel(sg, "Text", UDim2.fromScale(0.02, 0.08), UDim2.fromScale(0.96, 0.84), "🎅 SANTA'S TOP RIDDLERS 🎅", "FFFFFF")
santa(B * CFrame.new(0, 0, -4.5), boards)
giftPile(B * CFrame.new(0, 0, -11).Position, 1, 4, 6, boards) -- in front of Santa's boots
for _, x in { -37, 37 } do
	tree(B * CFrame.new(x, 0, 0), 18, false, boards)
end
task.wait()

-- ---------- West side: Santa's sleigh and team, a big tree, snowmen ----------
local west = model("WestSide")
sleigh(on(V(-140, 0, 20), V(-140, 0, -100)), west) -- heading north
tree(on(V(-140, 0, 90), CENTRE), 34, true, west)
giftPile(V(-140, DECK_TOP, 90), 11, 17, 14, west)
snowman(on(V(-130, 0, -60), CENTRE), 1, west)
snowman(on(V(-150, 0, 160), CENTRE), 1.2, west)
tree(on(V(-150, 0, -92), CENTRE), 16, false, west)
tree(on(V(-125, 0, 205), CENTRE), 14, false, west)

-- ---------- East side: a big tree, a snowman family, presents ----------
local east = model("EastSide")
tree(on(V(140, 0, -50), CENTRE), 34, true, east)
giftPile(V(140, DECK_TOP, -50), 11, 17, 14, east)
snowman(on(V(142, 0, 62), CENTRE), 1.3, east)
snowman(on(V(152, 0, 72), CENTRE), 0.9, east)
snowman(on(V(160, 0, 60), CENTRE), 0.6, east)
giftPile(V(150, DECK_TOP, 15), 0, 7, 10, east)
tree(on(V(150, 0, -92), CENTRE), 16, false, east)
tree(on(V(150, 0, 115), CENTRE), 14, false, east)
task.wait()

-- ---------- Far end: the giant tree on a mountain of presents ----------
local north = model("FarEnd")
tree(on(V(0, 0, -90), CENTRE), 40, true, north) -- 41 studs between the rail and the Play Area
giftPile(V(0, DECK_TOP, -90), 6, 14, 18, north)
for _, x in { -60, 60 } do snowman(on(V(x, 0, -92), CENTRE), 1.1, north) end
for _, x in { -95, 95 } do tree(on(V(x, 0, -95), CENTRE), 18, false, north) end

-- ---------- Candy canes lining both sides and the far end ----------
local canes = model("CandyCanes")
for z = -68, 130, 33 do -- along both sides of the Play Area
	for _, x in { -108, 108 } do candyCane(on(V(x, 0, z), V(0, 0, z)), 9, canes) end
end
for _, x in { -100, -60, 60, 100 } do candyCane(on(V(x, 0, -76), V(x, 0, 0)), 9, canes) end

-- ---------- Wreaths on the railing, facing in ----------
local wreaths = model("Wreaths")
local MID = V(0, 0, 64) -- the deck's middle; the rail is 175 out on every side
for _, n in { V(0, 0, -1), V(0, 0, 1), V(-1, 0, 0), V(1, 0, 0) } do
	local along = V(math.abs(n.Z), 0, math.abs(n.X))
	for k = -160, 160, 40 do
		local p = MID + n * 172.8 + along * k + V(0, DECK_TOP + 2.6, 0)
		wreath(wreaths, CFrame.lookAt(p, p - n))
	end
end
task.wait()

-- ---------- Snow lying on the deck ----------
local snow = model("Snow")
local ZONES = { { -168, -112, -100, 230 }, { 112, 168, -100, 130 }, { -95, 95, -106, -78 }, { -30, 75, 205, 232 } }
for i = 1, 60 do
	local z = ZONES[(i - 1) % #ZONES + 1]
	local s = rng:NextNumber(6, 14)
	-- each patch a hair higher than the last: overlapping patches never share a top face
	part(snow, CFrame.new(rng:NextNumber(z[1], z[2]), DECK_TOP + 0.15 + (i % 12) * 0.01, rng:NextNumber(z[3], z[4])) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
		V(s, 0.3, s * rng:NextNumber(0.5, 1)), WHITE, M.Snow).CanCollide = false
end
-- falling snow is client-side: src/client/Snow.client.luau follows each player's camera

root.Parent = workspace

-- ---------- Self-check: everything on the deck and clear of the riddle park ----------
local count, bad = 0, {}
for _, p in root:GetDescendants() do
	if p:IsA("BasePart") and p.Name ~= "Snowfall" then
		count += 1
		local q = p.Position
		local onFloor = math.abs(q.X) < 101 and q.Z > -71 and q.Z < 131
		local inShowroom = q.X > 83 and q.X < 167 and q.Z > 141 and q.Z < 226
		if math.abs(q.X) > 174 or q.Z < -110 or q.Z > 238 or onFloor or inShowroom then
			table.insert(bad, p:GetFullName() .. " at " .. tostring(q))
		end
	end
end
assert(#bad == 0, "off the deck, on the Play Area or in the showroom:\n" .. table.concat(bad, "\n", 1, math.min(#bad, 10)))
for _, n in { "DailyBoard", "WeeklyBoard" } do
	local b = boards:FindFirstChild(n)
	assert(b and #b.SurfaceGui.Rows:GetChildren() == 10, n .. " needs 10 rows")
end
print("SantaDeck built: " .. count .. " parts")
