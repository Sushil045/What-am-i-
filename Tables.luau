-- Riddle tables for the lake deck (top y = 3): builds workspace.RiddlePark in the shape Match.server.luau expects.
-- A ring of 12 tables (four each of 2, 3 and 4 players) around one 8-player Grand Table on a raised, glowing stage.
-- Each playable table is a direct child of RiddlePark: an invisible "TableN" part with a Capacity attribute,
-- BillboardGui.Status, and Seat children (the cushions of the plain wooden chairs), each with a "Sit" ProximityPrompt.
-- The visible table and chair parts live in sibling "Decor" models, which Match.server.luau skips (no Capacity).
local V = Vector3.new
local M = Enum.Material
local rad = math.rad
local DECK_TOP = 3
local CENTRE = V(0, DECK_TOP, 10) -- the stage; the spawn is at z = 150 looking toward it
local RING_R = 72
local STAGE_A, STAGE_H = 22, 4 -- stage half-width (octagon apothem) and height above the deck
local TABLE_TOP = 4 -- above the floor the table stands on: seated avatars sit at ~2.4

for _, n in { "TableSamples", "RiddlePark" } do
	local old = workspace:FindFirstChild(n)
	if old then old:Destroy() end
end
local park = Instance.new("Folder")
park.Name = "RiddlePark"
park:SetAttribute("World", "Lake") -- Lake.luau leaves this park alone (it only stores the old Sphinx Oasis one)

local function builder(model, base)
	return function(where, size, hex, mat, tr)
		local p = Instance.new("Part")
		p.Anchored, p.CanTouch, p.Size, p.Color = true, false, size, Color3.fromHex(hex)
		p.CFrame = base * (typeof(where) == "CFrame" and where or CFrame.new(where))
		p.Material = mat or M.SmoothPlastic
		p.Transparency = tr or 0
		if p.Material == M.Plastic then
			p.TopSurface = Enum.SurfaceType.Studs
		else
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		end
		p.Parent = model
		return p
	end
end
local function glow(part, hex, range)
	local l = Instance.new("PointLight", part)
	l.Color, l.Range, l.Brightness = Color3.fromHex(hex), range or 12, 1.2
end
local Q = { ".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.." }
local function question(b, centre, px, hex)
	for r, row in Q do
		for c = 1, 5 do
			if row:sub(c, c) == "#" then
				b(centre + V((c - 3) * px, (4 - r) * px, 0), V(px, px, px), hex, M.Neon)
			end
		end
	end
end
local function octagon(b, y, size, h, hex, mat)
	for k = 0, 1 do
		b(CFrame.new(0, y + k * 0.01, 0) * CFrame.Angles(0, rad(k * 45), 0), V(size, h, size), hex, mat) -- +0.01: equal tops flicker
	end
end

-- the plain wooden chair at cf (front +Z); its cushion is the real Seat, parented to the table's key part
local WOOD, WOOD2 = "C98A4B", "8E5A27"
local function chair(b, cf, cushion, key, cap)
	for _, o in { V(-1.1, 0, -1.1), V(1.1, 0, -1.1), V(-1.1, 0, 1.1), V(1.1, 0, 1.1) } do
		b(cf * CFrame.new(o + V(0, 0.75, 0)), V(0.6, 1.5, 0.6), WOOD2, M.Wood)
	end
	b(cf * CFrame.new(0, 1.75, 0), V(3, 0.5, 3), WOOD, M.WoodPlanks)
	b(cf * CFrame.new(0, 3.6, -1.25), V(3, 2.6, 0.5), WOOD, M.WoodPlanks)
	b(cf * CFrame.new(0, 5.05, -1.25), V(3.4, 0.4, 0.8), WOOD2, M.Wood)
	local s = Instance.new("Seat")
	s.Name, s.Anchored, s.CanTouch, s.Size, s.Color = "Chair", true, false, V(2.6, 0.4, 2.6), Color3.fromHex(cushion)
	s.Material, s.TopSurface, s.BottomSurface = M.Fabric, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	s.CFrame = cf * CFrame.new(0, 2.2, 0.1) * CFrame.Angles(0, math.pi, 0) -- a Seat faces its -Z: turn it to the table
	s.Parent = key
	local q = Instance.new("ProximityPrompt", s)
	q.ActionText, q.ObjectText, q.MaxActivationDistance, q.RequiresLineOfSight = "Sit", cap .. " players", 6, false
end
-- n chairs on a circle of radius d around the table centre, each facing in
local function chairs(b, n, d, start, cushions, key)
	for i = 0, n - 1 do
		local a = rad(start + i * 360 / n)
		local p = V(math.sin(a) * d, 0, math.cos(a) * d)
		chair(b, CFrame.lookAt(p, p * 2), cushions[i % #cushions + 1], key, n)
	end
end
-- the playable key part: invisible, carries Capacity and the status sign
local count = 0
local function keyPart(base, cap)
	count += 1
	local k = Instance.new("Part")
	k.Name, k.Anchored, k.CanCollide, k.CanTouch, k.CanQuery = "Table" .. count, true, false, false, false
	k.Transparency, k.Size, k.CFrame = 1, V(1, 1, 1), base * CFrame.new(0, TABLE_TOP + 0.5, 0)
	k:SetAttribute("Capacity", cap)
	local g = Instance.new("BillboardGui", k)
	g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromOffset(152, 46), V(0, 4, 0), 80
	local l = Instance.new("TextLabel", g)
	l.Name, l.Size, l.Text = "Status", UDim2.fromScale(1, 1), cap .. " PLAYERS\n0 / " .. cap
	l.BackgroundColor3, l.TextColor3, l.TextSize, l.Font = Color3.fromHex("3B2414"), Color3.new(1, 1, 1), 18, Enum.Font.FredokaOne
	Instance.new("UICorner", l)
	local s = Instance.new("UIStroke", l)
	s.Color, s.Thickness, s.ApplyStrokeMode = Color3.new(0, 0, 0), 3, Enum.ApplyStrokeMode.Border
	k.Parent = park
	return k
end

-- {capacity, pad colour, pad size, build(b, key)}
local DESIGNS = {
	[2] = { "8BC34A", 22, function(b, key) -- Picnic Duel
		local W1, W2 = "C98A4B", "A0682F"
		for i = -3, 3 do b(V(i * 1.2, TABLE_TOP - 0.25, 0), V(1.15, 0.5, 5), i % 2 == 0 and W1 or W2, M.WoodPlanks) end
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				b(CFrame.new(sx * 3, (TABLE_TOP - 0.5) / 2, sz * 1.2) * CFrame.Angles(rad(sz * 12), 0, 0), V(0.6, TABLE_TOP - 0.3, 0.6), W2, M.Wood)
			end
			b(V(sx * 3, 1.2, 0), V(0.5, 0.4, 2.6), W2, M.Wood)
		end
		b(V(0, TABLE_TOP + 0.03, 0), V(8.4, 0.06, 1.4), "D7263D", M.Fabric) -- checked runner
		for k = -3, 3 do b(V(k * 1.2, TABLE_TOP + 0.05, 0), V(0.6, 0.06, 1.4), "FFFFFF", M.Fabric) end
		b(V(0, TABLE_TOP + 0.5, 0), V(0.9, 0.9, 0.9), "FFD36B", M.Neon)
		glow(b(V(0, TABLE_TOP + 1.05, 0), V(1.2, 0.2, 1.2), "3B2414"), "FFD36B", 14)
		chairs(b, 2, 4.4, 0, { "2E8B57" }, key)
		question(b, V(0, 12, 0), 0.4, "FFD36B")
	end },
	[3] = { "2F6FE0", 22, function(b, key) -- Tree Stump
		local BARK, RING, RING2 = "6B4220", "E3B878", "C9965A"
		for k = 0, 2 do b(CFrame.new(0, TABLE_TOP / 2 + k * 0.01, 0) * CFrame.Angles(0, rad(k * 30), 0), V(7, TABLE_TOP, 7), BARK, M.Wood) end
		for k = 0, 2 do b(CFrame.new(0, TABLE_TOP + 0.03 + k * 0.01, 0) * CFrame.Angles(0, rad(k * 30), 0), V(6.4, 0.06, 6.4), RING, M.Wood) end
		for k = 0, 2 do b(CFrame.new(0, TABLE_TOP + 0.06 + k * 0.01, 0) * CFrame.Angles(0, rad(k * 30), 0), V(4, 0.06, 4), RING2, M.Wood) end
		b(V(0, TABLE_TOP + 0.09, 0), V(1.6, 0.06, 1.6), RING, M.Wood)
		for k = 0, 3 do b(CFrame.Angles(0, rad(k * 90 + 20), 0) * CFrame.new(0, 0.5, 3.9), V(1.4, 1, 2), BARK, M.Wood) end
		b(V(2, TABLE_TOP + 0.6, -1.4), V(0.9, 0.7, 0.9), "D9302C") -- little mushroom
		b(V(2, TABLE_TOP + 0.2, -1.4), V(0.35, 0.4, 0.35), "FFF1E0")
		glow(b(V(0, TABLE_TOP + 0.5, 0), V(0.7, 0.7, 0.7), "7DFFB0", M.Neon), "7DFFB0", 12)
		chairs(b, 3, 6, 0, { "3EA8E0" }, key)
		question(b, V(0, 12, 0), 0.4, "7DFFB0")
	end },
	[4] = { "8A3FE0", 24, function(b, key) -- Lantern Round
		local TOP, TOP2, LEG = "2B4C8C", "3A64B0", "1F2F55"
		octagon(b, TABLE_TOP - 0.3, 8.4, 0.6, TOP)
		octagon(b, TABLE_TOP + 0.02, 8.6, 0.06, "FFC83D", M.Foil)
		octagon(b, TABLE_TOP + 0.05, 7.8, 0.06, TOP2)
		b(V(0, TABLE_TOP / 2 - 0.3, 0), V(1.4, TABLE_TOP - 0.6, 1.4), LEG)
		b(V(0, 0.2, 0), V(4, 0.4, 4), LEG)
		b(V(0, TABLE_TOP + 0.7, 0), V(1.1, 1.3, 1.1), "B784FF", M.Glass, 0.2) -- crystal centrepiece
		b(CFrame.new(0, TABLE_TOP + 1.6, 0) * CFrame.Angles(rad(45), 0, rad(45)), V(0.8, 0.8, 0.8), "B784FF", M.Glass, 0.2)
		glow(b(V(0, TABLE_TOP + 0.7, 0), V(0.45, 1, 0.45), "E04FFF", M.Neon), "C77DFF", 14)
		chairs(b, 4, 6.3, 45, { "8A3FE0" }, key)
		question(b, V(0, 12, 0), 0.45, "C77DFF")
	end },
	[8] = { nil, 0, function(b, key) -- Grand Riddle Table
		local GOLD, DARK, CLOTH = "FFC83D", "5C3A1A", "8E1B2A"
		octagon(b, TABLE_TOP - 0.35, 15, 0.7, DARK, M.WoodPlanks)
		octagon(b, TABLE_TOP + 0.03, 13, 0.06, CLOTH, M.Fabric)
		octagon(b, TABLE_TOP + 0.06, 5, 0.06, GOLD, M.Foil)
		for k = 0, 3 do b(CFrame.Angles(0, rad(k * 90 + 45), 0) * CFrame.new(0, (TABLE_TOP - 0.7) / 2, 5), V(1.4, TABLE_TOP - 0.7, 1.4), DARK, M.Wood) end
		b(V(0, TABLE_TOP + 0.7, 0), V(2, 1.3, 2), GOLD, M.Foil) -- pedestal
		b(V(0, TABLE_TOP + 1.5, 0), V(1.2, 0.3, 1.2), GOLD, M.Foil)
		glow(b(V(0, TABLE_TOP + 2.1, 0), V(0.9, 0.9, 0.9), "FFE066", M.Neon), "FFD36B", 18)
		chairs(b, 8, 10, 22.5, { "D7263D", "2F6FE0", "3FA34D", "8A3FE0" }, key)
		question(b, V(0, 17, 0), 1.1, GOLD) -- the big landmark "?"
	end },
}
local function build(name, cap, base)
	local d = DESIGNS[cap]
	local decor = Instance.new("Model")
	decor.Name = name .. " Decor"
	decor.Parent = park
	if d[1] then
		builder(decor, base)(V(0, 0.15, 0), V(d[2], 0.3, d[2]), d[1], M.SmoothPlastic, 0.55) -- tinted rug
	end
	d[3](builder(decor, base), keyPart(base, cap))
end

-- a true regular octagon (apothem size/2): four strips at 0/45/90/135 degrees. Two squares would make a star.
local function trueOctagon(b, y, size, h, hex, mat)
	for k = 0, 3 do
		b(CFrame.new(0, y + k * 0.01, 0) * CFrame.Angles(0, rad(k * 45), 0), V(size, h, size * math.tan(rad(22.5))), hex, mat)
	end
end

-- ---------- the stage: raised octagon, gold trim, glowing edges, stairs on four sides, lantern pillars ----------
local stage = Instance.new("Model")
stage.Name = "Grand Stage"
stage.Parent = park
local s = builder(stage, CFrame.new(CENTRE))
local GOLD, PLANK, PLANK2 = "FFC83D", "7A4A22", "8E5A27"
trueOctagon(s, STAGE_H / 2, STAGE_A * 2, STAGE_H, PLANK, M.WoodPlanks)
trueOctagon(s, STAGE_H + 0.03, STAGE_A * 2 - 2, 0.06, PLANK2, M.WoodPlanks)
trueOctagon(s, STAGE_H + 0.06, STAGE_A * 2 - 6, 0.06, "8E1B2A", M.Fabric) -- red carpet circle
local EDGE = STAGE_A * 2 * math.tan(rad(22.5))
for k = 0, 7 do
	local face = CFrame.Angles(0, rad(k * 45), 0)
	s(face * CFrame.new(0, STAGE_H - 0.3, STAGE_A + 0.1), V(EDGE + 0.2, 0.4, 0.2), GOLD, M.Neon) -- glowing top edge
	s(face * CFrame.new(0, 0.4, STAGE_A + 0.1), V(EDGE + 0.2, 0.4, 0.2), "E0A21F", M.Foil) -- gold kick plate
end
for k = 0, 3 do -- stairs: three 1-stud steps up to the stage top
	local face = CFrame.Angles(0, rad(k * 90), 0)
	for j = 1, STAGE_H - 1 do
		local h = STAGE_H - j
		s(face * CFrame.new(0, h / 2, STAGE_A + (j - 0.5) * 1.6), V(12, h, 1.6), j % 2 == 0 and PLANK2 or PLANK, M.WoodPlanks)
	end
end
for k = 0, 3 do -- lantern pillars on the diagonal faces
	local p = CFrame.Angles(0, rad(k * 90 + 45), 0) * CFrame.new(0, 0, STAGE_A - 2)
	s(p * CFrame.new(0, STAGE_H + 3, 0), V(1.6, 6, 1.6), "3B2414", M.Wood)
	s(p * CFrame.new(0, STAGE_H + 6.2, 0), V(2.4, 0.4, 2.4), GOLD, M.Foil)
	glow(s(p * CFrame.new(0, STAGE_H + 7.1, 0), V(1.6, 1.4, 1.6), "FFD36B", M.Neon), "FFD36B", 20)
	local beam = s(p * CFrame.new(0, STAGE_H + 7.8 + 30, 0), V(0.9, 60, 0.9), "FFE9A6", M.Neon, 0.55) -- light pillar, seen from the spawn
	beam.CanCollide, beam.CastShadow = false, false
end
local banner = s(V(0, STAGE_H + 31, 0), V(0.5, 0.5, 0.5), "FFFFFF", M.SmoothPlastic, 1)
banner.CanCollide, banner.CanQuery = false, false
local g = Instance.new("BillboardGui", banner)
g.Size, g.MaxDistance = UDim2.fromOffset(360, 60), 400
local t = Instance.new("TextLabel", g)
t.Size, t.BackgroundTransparency, t.Text, t.TextSize = UDim2.fromScale(1, 1), 1, "GRAND TABLE", 40
t.Font, t.TextColor3 = Enum.Font.FredokaOne, Color3.fromHex(GOLD)
Instance.new("UIStroke", t).Thickness = 3
task.wait()

build("Grand Table", 8, CFrame.new(CENTRE + V(0, STAGE_H, 0)))

-- ---------- the ring: 2, 3, 4, 2, 3, 4 ... facing the stage ----------
for i = 0, 11 do
	local a = rad(15 + i * 30) -- leaves the 0 degree line (toward the spawn) open as a walkway
	local p = CENTRE + V(math.sin(a), 0, math.cos(a)) * RING_R
	local cap = ({ 2, 3, 4 })[i % 3 + 1]
	build(cap .. "-Player Table " .. (i // 3 + 1), cap, CFrame.lookAt(p, CENTRE))
	task.wait()
end

park.Parent = workspace
-- self-check: every table has as many seats as its capacity
for _, k in park:GetChildren() do
	local cap = k:GetAttribute("Capacity")
	if cap then
		local n = 0
		for _, c in k:GetChildren() do
			if c:IsA("Seat") then n += 1 end
		end
		assert(n == cap, k.Name .. " has " .. n .. " seats for " .. cap .. " players")
		assert(k:FindFirstChild("BillboardGui") and k.BillboardGui:FindFirstChild("Status"), k.Name .. " has no status sign")
	end
end
return count .. " tables, " .. #park:GetDescendants() .. " instances"
