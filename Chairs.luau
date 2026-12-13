-- Chair collection: 20 chairs in 4 rarities, built from blocks only (no meshes, no round parts).
-- Run once in Studio's command bar: builds workspace.ChairCollection, a showroom on the lake deck (deck top y = 3).
-- Each chair is built in its own space: x across, y up, front faces +Z, backrest at -Z, seat top near y = 2.4.
-- Display models only: a playable chair still needs a Seat part with a ProximityPrompt (see Match.server.luau).
local V = Vector3.new
local M = Enum.Material
local rad = math.rad

local function R(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(rad(rx or 0), rad(ry or 0), rad(rz or 0))
end

-- b(where, size, colour, material, transparency): where is a Vector3 or a CFrame in the chair's own space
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
	l.Color, l.Range, l.Brightness = Color3.fromHex(hex), range or 10, 1.2
end
local function legs(b, hex, mat, w, h, x, z)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			b(V(sx * x, h / 2, sz * z), V(w, h, w), hex, mat)
		end
	end
end
-- blades fanned around a pivot in the x-y plane: angles in degrees, 0 = straight up
local function fan(b, pivot, angles, len, w, d, colours, mat)
	for i, a in angles do
		b(CFrame.new(pivot) * CFrame.Angles(0, 0, rad(-a)) * CFrame.new(0, len / 2, 0), V(w, len, d), colours[(i - 1) % #colours + 1], mat)
	end
end
local function arc(from, to, step)
	local t = {}
	for a = from, to, step do table.insert(t, a) end
	return t
end

local CHAIRS = {}

-- ================= COMMON =================
CHAIRS[1] = { "Bamboo Chair", function(b)
	local G, G2, ROPE = "8BC34A", "6FA035", "D8B26E"
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			b(V(sx * 1.4, 1, sz * 1.2), V(0.5, 2, 0.5), G)
			b(V(sx * 1.4, 0.4, sz * 1.2), V(0.62, 0.22, 0.62), ROPE, M.Fabric)
			b(V(sx * 1.4, 1.75, sz * 1.2), V(0.62, 0.22, 0.62), ROPE, M.Fabric)
		end
		b(V(sx * 1.4, 0.8, 0), V(0.35, 0.35, 2.4), G2)
		b(V(sx * 1.4, 3.6, -1.2), V(0.5, 3.2, 0.5), G)
		b(V(sx * 1.4, 3.2, -1.2), V(0.62, 0.22, 0.62), ROPE, M.Fabric)
	end
	for i = -2, 2 do
		b(V(0, 2.1, i * 0.6), V(3.3, 0.25, 0.5), i % 2 == 0 and G or G2)
	end
	for _, y in { 2.9, 3.6, 4.3 } do
		b(V(0, y, -1.2), V(2.6, 0.28, 0.3), G2)
	end
	for _, x in { -0.5, 0.5 } do
		b(V(x, 3.6, -1.2), V(0.28, 2, 0.25), G)
	end
	b(V(0, 5.2, -1.2), V(3.6, 0.45, 0.5), G)
	b(R(1.9, 4.9, -1, 0, 0, 30), V(1, 0.1, 0.5), "4CAF50")
	b(R(2.1, 4.6, -0.9, 0, 30, -20), V(0.8, 0.1, 0.4), "5CC25E")
	b(R(-1.95, 0.9, 1.4, 0, 0, -25), V(0.9, 0.1, 0.45), "4CAF50")
end }

CHAIRS[2] = { "Patio Chair", function(b)
	local MT, MT2 = "7EE0B5", "5FC99B"
	legs(b, MT2, M.SmoothPlastic, 0.6, 1.8, 1.4, 1.2)
	b(V(0, 2, 0.1), V(3.4, 0.4, 3), MT)
	b(V(0, 5, -1.35), V(3.4, 0.6, 0.4), MT)
	for _, sx in { -1, 1 } do
		b(V(sx * 1.55, 3.5, -1.35), V(0.35, 2.6, 0.4), MT)
		b(V(sx * 1.75, 3, 0), V(0.45, 0.3, 2.8), MT)
		b(V(sx * 1.75, 2.55, 1.2), V(0.45, 0.9, 0.45), MT)
	end
	for _, x in { -0.9, -0.3, 0.3, 0.9 } do
		b(V(x, 3.45, -1.35), V(0.35, 2.5, 0.3), MT2)
	end
end }

CHAIRS[3] = { "Camping Chair", function(b)
	local RED, METAL = "D7263D", "8C8C94"
	for _, sx in { -1, 1 } do
		b(R(sx * 1.5, 1, 0, 35, 0, 0), V(0.25, 0.25, 3), METAL, M.Metal)
		b(R(sx * 1.5, 1, 0, -35, 0, 0), V(0.25, 0.25, 3), METAL, M.Metal)
		b(R(sx * 1.55, 3.5, -1.45, -8, 0, 0), V(0.25, 3, 0.25), METAL, M.Metal)
		b(V(sx * 1.55, 5, -1.65), V(0.4, 0.4, 0.4), "1A1A1A")
		b(V(sx * 1.75, 2.9, 0), V(0.6, 0.25, 2.4), "222226", M.Fabric)
	end
	b(V(0, 2, 0), V(3, 0.3, 2.6), RED, M.Fabric)
	b(R(0, 3.6, -1.4, -8, 0, 0), V(3, 2.6, 0.2), RED, M.Fabric)
	b(R(0, 3.6, -1.32, -8, 0, 0), V(3.02, 0.25, 0.2), "F2F2F2", M.Fabric)
	b(V(-1.75, 3.1, 0.8), V(0.75, 0.3, 0.75), "111111")
	b(V(-1.75, 3.2, 0.8), V(0.45, 0.1, 0.45), "333333")
end }

CHAIRS[4] = { "Spindle Chair", function(b)
	local CREAM, SEAT = "EEDDB8", "C98A4B"
	legs(b, CREAM, M.Wood, 0.45, 2, 1.3, 1.2)
	for _, sz in { -1, 1 } do b(V(0, 0.7, sz * 1.2), V(2.6, 0.25, 0.25), CREAM, M.Wood) end
	for _, sx in { -1, 1 } do b(V(sx * 1.3, 0.7, 0), V(0.25, 0.25, 2.4), CREAM, M.Wood) end
	b(V(0, 2.15, 0), V(3.2, 0.4, 3), SEAT, M.WoodPlanks)
	for x = -1.2, 1.21, 0.6 do
		b(V(x, 3.65, -1.3), V(0.25, 2.8, 0.25), CREAM, M.Wood)
	end
	b(V(0, 5.15, -1.3), V(2.2, 0.5, 0.4), CREAM, M.Wood)
	for _, sx in { -1, 1 } do b(V(sx * 1.4, 4.95, -1.3), V(0.7, 0.5, 0.4), CREAM, M.Wood) end
	b(V(0, 5.5, -1.3), V(1.2, 0.3, 0.4), CREAM, M.Wood)
end }

CHAIRS[5] = { "School Chair", function(b)
	local ORANGE, GREY = "FF7A1A", "A0A4AA"
	legs(b, GREY, M.Metal, 0.3, 2, 1.3, 1.2)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do b(V(sx * 1.3, 0.1, sz * 1.2), V(0.4, 0.2, 0.4), "222222") end
		b(V(sx * 1.3, 3.4, -1.3), V(0.3, 2.6, 0.3), GREY, M.Metal)
		for _, y in { 3.8, 4.6 } do b(V(sx * 1.1, y, -1.05), V(0.25, 0.25, 0.1), GREY, M.Metal) end
	end
	b(V(0, 2.15, 0.1), V(3.2, 0.45, 3), ORANGE)
	b(V(0, 4.2, -1.25), V(3.2, 1.4, 0.35), ORANGE)
	b(V(0, 4.95, -1.25), V(3.2, 0.12, 0.36), "FF9A4D")
end }

-- ================= RARE =================
CHAIRS[6] = { "Captain's Chair", function(b)
	local NAVY, NAVY2, ROPE, GOLD = "1F3A73", "274A8C", "E3D2A6", "FFC83D"
	legs(b, NAVY, M.WoodPlanks, 0.6, 2, 1.4, 1.2)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do b(V(sx * 1.4, 0.4, sz * 1.2), V(0.75, 0.3, 0.75), ROPE, M.Fabric) end
		b(V(sx * 1.5, 3.7, -1.3), V(0.6, 3.2, 0.6), NAVY, M.WoodPlanks)
		b(V(sx * 1.7, 3.1, 0), V(0.6, 0.5, 2.8), NAVY, M.WoodPlanks)
		for _, z in { -0.6, 0.6 } do b(V(sx * 1.7, 3.1, z), V(0.72, 0.62, 0.3), ROPE, M.Fabric) end
		b(V(sx * 1.7, 2.55, 1.2), V(0.5, 0.9, 0.5), NAVY, M.WoodPlanks)
	end
	for i = 0, 4 do b(V(0, 2.1, -1.1 + i * 0.6), V(3.4, 0.35, 0.5), i % 2 == 0 and NAVY or NAVY2, M.WoodPlanks) end
	b(V(0, 5.3, -1.3), V(3.6, 0.9, 0.5), NAVY, M.WoodPlanks)
	for k = -2, 2 do -- rope net
		b(R(k * 0.55, 3.6, -1.25, 0, 0, 45), V(0.14, 2.3, 0.12), ROPE, M.Fabric)
		b(R(k * 0.55, 3.6, -1.22, 0, 0, -45), V(0.14, 2.3, 0.12), ROPE, M.Fabric)
	end
	b(V(0, 2.55, -1.25), V(2.6, 0.25, 0.3), ROPE, M.Fabric)
	b(V(0, 5.3, -1.02), V(0.15, 0.7, 0.08), GOLD, M.Foil) -- anchor
	b(V(0, 5.55, -1.02), V(0.55, 0.12, 0.08), GOLD, M.Foil)
	b(V(0, 4.98, -1.02), V(0.65, 0.12, 0.08), GOLD, M.Foil)
	b(R(-0.33, 5.07, -1.02, 0, 0, 40), V(0.12, 0.3, 0.08), GOLD, M.Foil)
	b(R(0.33, 5.07, -1.02, 0, 0, -40), V(0.12, 0.3, 0.08), GOLD, M.Foil)
	b(V(0, 5.72, -1.02), V(0.22, 0.22, 0.08), GOLD, M.Foil)
end }

CHAIRS[7] = { "Cookie Chair", function(b)
	local COOKIE, COOKIE2, CHIP, DRIP = "D39A5A", "C0844A", "4A2A12", "5A3418"
	legs(b, DRIP, M.SmoothPlastic, 0.7, 1.8, 1.2, 1.1)
	b(V(0, 1.95, 0), V(3.4, 0.4, 3.2), DRIP)
	for _, p in { V(1.3, 1.65, 1.45), V(-0.6, 1.6, 1.45), V(0.4, 1.7, 1.45), V(-1.55, 1.65, 0.4), V(1.55, 1.6, -0.5) } do
		b(p, V(0.45, 0.6, 0.45), DRIP)
	end
	b(V(0, 2.3, 0), V(3.2, 0.4, 3), COOKIE, M.Sand)
	b(V(0, 4.3, -1.3), V(3.2, 2.4, 0.5), COOKIE, M.Sand)
	b(V(0, 4.3, -1.3), V(2.4, 3.4, 0.5), COOKIE, M.Sand)
	b(V(0, 4.3, -1.3), V(2.85, 3, 0.5), COOKIE2, M.Sand)
	for _, p in { V(-0.8, 4.9), V(0.5, 5.3), V(-0.2, 4.1), V(0.9, 3.7), V(-1, 3.4), V(0.3, 3.1), V(-0.6, 5.6) } do
		b(V(p.X, p.Y, -1.02), V(0.4, 0.4, 0.15), CHIP)
	end
	for _, p in { V(-0.8, 0.6), V(0.7, -0.2), V(0, 1), V(0.9, 0.9), V(-0.9, -0.7) } do
		b(V(p.X, 2.55, p.Y), V(0.4, 0.15, 0.4), CHIP)
	end
end }

CHAIRS[8] = { "Seashell Chair", function(b)
	local PINK, PINK2, CREAM, CORAL = "F49AA6", "E57F8E", "FCEBD7", "FF7F6E"
	legs(b, "E8A6D6", M.SmoothPlastic, 0.5, 1.8, 1.2, 1.1)
	b(V(0, 1.95, 0), V(3.2, 0.4, 3), PINK)
	b(V(0, 2.35, 0.1), V(3, 0.4, 2.8), CREAM, M.Fabric)
	fan(b, V(0, 2.4, -1.3), arc(-60, 60, 20), 3.4, 0.75, 0.4, { PINK, PINK2 })
	b(V(0, 2.6, -1.3), V(1.4, 0.6, 0.5), PINK2)
	local pearl = b(V(0, 2.95, -0.95), V(0.6, 0.6, 0.6), "FFF8EE")
	pearl.Reflectance = 0.35
	for _, sx in { -1, 1 } do
		b(V(sx * 1.9, 2.6, -0.6), V(0.3, 1.2, 0.3), CORAL)
		b(V(sx * 2.15, 3, -0.6), V(0.6, 0.25, 0.25), CORAL)
		b(V(sx * 2.35, 3.3, -0.6), V(0.25, 0.6, 0.25), CORAL)
		b(V(sx * 1.75, 3.25, -0.6), V(0.25, 0.5, 0.25), CORAL)
	end
end }

CHAIRS[9] = { "Arcade Stool", function(b)
	local TEAL, CHROME = "2ED3A0", "C9CED6"
	legs(b, CHROME, M.Metal, 0.3, 1.8, 1.1, 1.1)
	for _, sz in { -1, 1 } do b(V(0, 0.9, sz * 1.1), V(2.5, 0.2, 0.2), CHROME, M.Metal) end
	for _, sx in { -1, 1 } do b(V(sx * 1.1, 0.9, 0), V(0.2, 0.2, 2.5), CHROME, M.Metal) end
	b(V(0, 2.05, 0), V(3, 0.5, 3), "111111")
	for i = 0, 5 do
		local c = i % 2 == 0 and "FFFFFF" or "111111"
		local t = -1.25 + i * 0.5
		b(V(t, 2.05, 1.52), V(0.5, 0.5, 0.06), c)
		b(V(t, 2.05, -1.52), V(0.5, 0.5, 0.06), c)
		b(V(1.52, 2.05, t), V(0.06, 0.5, 0.5), c)
		b(V(-1.52, 2.05, t), V(0.06, 0.5, 0.5), c)
	end
	b(V(0, 2.5, 0), V(3.1, 0.45, 3.1), TEAL, M.Fabric)
	b(V(0, 3.3, -1.3), V(0.4, 1.6, 0.3), CHROME, M.Metal)
	b(V(0, 4.6, -1.3), V(2.8, 1.8, 0.5), TEAL, M.Fabric)
	local INVADER = { "0010100", "0111110", "1101011", "1111111", "1010101" }
	for r, row in INVADER do
		for c = 1, 7 do
			if row:sub(c, c) == "1" then
				b(V((c - 4) * 0.24, 5.1 - (r - 1) * 0.24, -1.03), V(0.24, 0.24, 0.05), "FFFFFF", M.Neon)
			end
		end
	end
end }

CHAIRS[10] = { "Mushroom Chair", function(b)
	local CAP, SPOT, STEM = "D9302C", "FFF1E0", "F2E2C4"
	legs(b, "7A4E2A", M.Wood, 0.6, 1.4, 1.1, 1)
	b(V(0, 1.75, 0), V(3, 0.7, 2.8), STEM, M.Fabric)
	b(V(0, 2.15, 0), V(2.8, 0.2, 2.6), "FAF0DC", M.Fabric)
	b(V(0, 3.2, -1.1), V(1.8, 2.2, 0.6), STEM, M.Fabric)
	b(V(0, 4.0, -1.1), V(4, 0.15, 1.3), "E8D3B0")
	b(V(0, 4.6, -1.1), V(4.4, 1.2, 1.4), CAP)
	b(V(0, 5.4, -1.1), V(3.4, 0.8, 1.3), CAP)
	b(V(0, 5.95, -1.1), V(2.2, 0.4, 1.2), CAP)
	for _, p in { V(-1.3, 4.7), V(0.9, 4.9), V(-0.2, 5.5), V(1.7, 4.4), V(-1.9, 4.3) } do
		b(V(p.X, p.Y, -0.36), V(0.6, 0.5, 0.1), SPOT)
	end
	for _, sx in { -1, 1 } do
		for k = 0, 2 do b(R(sx * (1.7 + k * 0.2), 0.35, 1.2, 0, 0, (k - 1) * 20), V(0.12, 0.7, 0.12), "4CAF50", M.Grass) end
	end
end }

-- ================= EPIC =================
CHAIRS[11] = { "Crystal Throne", function(b)
	local PURPLE, DARK, GLASS, GEM = "7B3FE4", "4B2591", "B784FF", "E04FFF"
	legs(b, DARK, M.SmoothPlastic, 0.7, 1.6, 1.3, 1.1)
	b(V(0, 1.9, 0), V(3.4, 0.6, 3), DARK)
	b(V(0, 2.35, 0.1), V(3, 0.3, 2.7), PURPLE, M.Fabric)
	for _, sx in { -1, 1 } do
		b(V(sx * 1.8, 2.9, 0.1), V(0.7, 1.4, 3), PURPLE)
		b(R(sx * 1.8, 2.9, 1.65, 0, 0, 45), V(0.45, 0.45, 0.1), GEM, M.Neon)
	end
	for _, c in { { 0, 4.6, 0 }, { -0.9, 3.7, 12 }, { 0.9, 3.9, -12 }, { -1.6, 3, 24 }, { 1.6, 3.1, -24 } } do
		local root = CFrame.new(c[1], 2.4, -1.3) * CFrame.Angles(0, 0, rad(c[3]))
		b(root * CFrame.new(0, c[2] / 2, 0), V(0.9, c[2], 0.9), GLASS, M.Glass, 0.15)
		b(root * CFrame.new(0, c[2] / 2, 0), V(0.35, c[2] - 0.4, 0.35), GEM, M.Neon)
		b(root * CFrame.new(0, c[2], 0) * CFrame.Angles(rad(45), 0, rad(45)), V(0.64, 0.64, 0.64), GLASS, M.Glass, 0.15)
	end
	glow(b(V(0, 3, -1), V(0.2, 0.2, 0.2), GEM, M.Neon, 1), "B36BFF", 12)
end }

CHAIRS[12] = { "Ancient Stone Throne", function(b)
	local STONE, STONE2, MOSS, RUNE = "A39E8F", "857F72", "5E9E3A", "3EE6E6" -- warm greys: cool ones read as ice
	b(V(0, 0.6, 0), V(3.8, 1.2, 3.4), STONE2, M.Cobblestone)
	b(V(0, 1.6, 0.1), V(3.4, 0.8, 3), STONE, M.Slate)
	for _, sx in { -1, 1 } do b(V(sx * 1.9, 2.6, 0.1), V(0.9, 1.6, 3.2), STONE2, M.Cobblestone) end
	b(V(0, 4.2, -1.4), V(3.4, 4.4, 0.9), STONE, M.Slate)
	b(V(0, 6.6, -1.4), V(3.8, 0.5, 1.1), STONE2, M.Cobblestone)
	for _, r in { { 0, 5.4, 1.6, 0.25 }, { -0.7, 4.65, 0.25, 1.5 }, { 0, 3.9, 1.6, 0.25 }, { 0.7, 4.25, 0.25, 0.7 }, { 0.35, 4.6, 0.7, 0.25 } } do
		b(V(r[1], r[2], -0.92), V(r[3], r[4], 0.08), RUNE, M.Neon)
	end
	b(V(0, 6.9, -1.3), V(2.4, 0.2, 0.9), MOSS, M.Grass)
	b(V(1.9, 3.45, 0.6), V(0.9, 0.2, 1.5), MOSS, M.Grass)
	b(V(-1.9, 3.45, -0.4), V(0.9, 0.2, 1.1), MOSS, M.Grass)
	b(V(-1.5, 5.2, -0.93), V(0.25, 2, 0.08), MOSS, M.Grass)
	b(V(1.3, 4.6, -0.93), V(0.25, 1.4, 0.08), MOSS, M.Grass)
	b(V(-1.6, 1.25, 1.2), V(0.8, 0.15, 0.8), MOSS, M.Grass)
	glow(b(V(0, 4.6, -0.8), V(0.2, 0.2, 0.2), RUNE, M.Neon, 1), RUNE, 10)
end }

CHAIRS[13] = { "Jellyfish Chair", function(b)
	local BLUE, BLUE2, CYAN, PURPLE = "2453B8", "1A3A8F", "3EC5E8", "9B6BFF"
	legs(b, BLUE2, M.SmoothPlastic, 0.7, 1.6, 1.3, 1.1)
	b(V(0, 1.9, 0), V(3.4, 0.6, 3), BLUE)
	b(V(0, 2.25, 0.1), V(3, 0.15, 2.7), "2E68D6", M.Fabric)
	for _, p in { V(-0.9, 0.7), V(0.4, -0.3), V(1, 0.9), V(-0.3, -0.9), V(0.1, 0.4) } do
		b(V(p.X, 2.34, p.Y), V(0.25, 0.05, 0.25), CYAN, M.Neon)
	end
	for _, sx in { -1, 1 } do
		b(V(sx * 1.8, 2.8, 0.1), V(0.7, 1.2, 3), BLUE)
		b(V(sx * 1.8, 2.9, 1.62), V(0.25, 0.25, 0.05), CYAN, M.Neon)
		b(V(sx * 1.3, 1, 1.47), V(0.25, 0.25, 0.05), CYAN, M.Neon)
		b(V(sx * 2.3, 3.4, -1.2), V(0.3, 1.4, 0.3), PURPLE)
		b(V(sx * 2.55, 3.8, -1.2), V(0.5, 0.25, 0.25), PURPLE)
		b(V(sx * 2.7, 4.1, -1.2), V(0.25, 0.6, 0.25), PURPLE)
	end
	b(V(0, 4.3, -1.35), V(3.4, 4, 0.6), BLUE)
	b(V(0, 6.5, -1.35), V(2.8, 0.4, 0.6), BLUE)
	b(V(0, 6.85, -1.35), V(1.8, 0.3, 0.6), BLUE)
	for _, p in { V(-1.1, 7.3), V(0.9, 7.6), V(0.2, 7.9) } do -- bubbles
		b(V(p.X, p.Y, -1.35), V(0.3, 0.3, 0.3), CYAN, M.Glass, 0.3)
	end
	b(V(0, 5.2, -1.03), V(1.4, 0.8, 0.08), CYAN, M.Neon)
	b(V(0, 5.7, -1.03), V(0.9, 0.3, 0.08), CYAN, M.Neon)
	for i, x in { -0.5, -0.17, 0.17, 0.5 } do
		b(V(x, 4.25 - (i % 2) * 0.2, -1.03), V(0.12, 1.1, 0.06), CYAN, M.Neon)
	end
	glow(b(V(0, 5, -0.9), V(0.2, 0.2, 0.2), CYAN, M.Neon, 1), CYAN, 12)
end }

CHAIRS[14] = { "Gamer Chair", function(b)
	local BLACK, PINK, CYAN = "1B1B22", "FF3EA5", "3EE6E6"
	b(V(0, 1, 0), V(0.6, 1.8, 0.6), BLACK, M.Metal)
	b(V(0, 0.25, 0), V(3, 0.3, 0.45), BLACK, M.Metal)
	b(V(0, 0.25, 0), V(0.45, 0.3, 3), BLACK, M.Metal)
	for _, p in { V(1.4, 0), V(-1.4, 0), V(0, 1.4), V(0, -1.4) } do b(V(p.X, 0.1, p.Y), V(0.45, 0.2, 0.45), "333340") end
	b(V(0, 2.1, 0.1), V(3.2, 0.6, 3), BLACK, M.Fabric)
	for _, sx in { -1, 1 } do
		b(V(sx * 1.45, 2.45, 0.1), V(0.4, 0.5, 3), BLACK, M.Fabric)
		b(V(sx * 1.45, 2.72, 0.1), V(0.42, 0.06, 3), PINK, M.Neon)
		b(V(sx * 1.9, 3.1, 0.1), V(0.45, 0.3, 2.2), BLACK)
		b(V(sx * 1.9, 2.6, 0.1), V(0.3, 0.8, 0.3), BLACK, M.Metal)
		b(V(sx * 1.45, 4.4, -1.15), V(0.5, 3.8, 0.6), BLACK, M.Fabric)
		b(V(sx * 1.45, 4.4, -0.84), V(0.15, 3.6, 0.05), PINK, M.Neon)
		b(V(sx * 0.5, 4.2, -1.04), V(0.12, 2.8, 0.05), CYAN, M.Neon)
	end
	b(V(0, 4.6, -1.35), V(3.2, 4.4, 0.6), BLACK, M.Fabric)
	for r = 0, 1 do
		for c = 0, 3 do
			b(V(-0.525 + c * 0.35, 6.1 - r * 0.35, -1.03), V(0.35, 0.35, 0.05), (r + c) % 2 == 0 and "FFFFFF" or "111111")
		end
	end
	glow(b(V(0, 3, -0.6), V(0.2, 0.2, 0.2), PINK, M.Neon, 1), PINK, 10)
end }

CHAIRS[15] = { "Storm Cloud Chair", function(b)
	local CLOUD, CLOUD2, BOLT = "E3EAF5", "C9D4E6", "FFD23F"
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			b(R(sx * 1.2, 1.3, sz * 1, 0, 0, 20), V(0.4, 1.2, 0.4), BOLT, M.Neon)
			b(R(sx * 1.2 + 0.25, 0.45, sz * 1, 0, 0, -20), V(0.4, 1, 0.4), BOLT, M.Neon)
		end
		b(V(sx * 1.9, 2.9, 0.6), V(1.2, 1.2, 1.4), CLOUD)
		b(V(sx * 1.9, 3, -0.5), V(1.3, 1.3, 1.3), CLOUD2)
		b(V(sx * 1, 2.3, 0.9), V(1.4, 1, 1.4), CLOUD2)
	end
	b(V(0, 2.1, 0), V(3.4, 0.8, 3), CLOUD, M.Fabric)
	b(V(0, 2.2, 1.2), V(1.6, 0.8, 1.2), CLOUD)
	b(V(0, 4.4, -1.4), V(3.4, 2.6, 1), CLOUD)
	b(V(-1.1, 5.6, -1.4), V(1.6, 1.4, 1), CLOUD2)
	b(V(0.9, 5.9, -1.4), V(1.8, 1.6, 1), CLOUD)
	b(V(0, 6.4, -1.5), V(1.2, 1, 0.9), CLOUD2)
	b(R(0.2, 5.3, -0.86, 0, 0, -25), V(0.4, 1.1, 0.1), BOLT, M.Neon)
	b(V(-0.05, 4.75, -0.86), V(0.9, 0.3, 0.1), BOLT, M.Neon)
	b(R(-0.25, 4.2, -0.86, 0, 0, -25), V(0.4, 1.1, 0.1), BOLT, M.Neon)
	glow(b(V(0, 4.8, -0.7), V(0.2, 0.2, 0.2), BOLT, M.Neon, 1), BOLT, 12)
end }

-- ================= LEGENDARY =================
local GOLD, GOLD2 = "FFC83D", "E8A317"
local function throneBase(b, legHex, seatHex, cushionHex, armHex, armMat, gemHex)
	legs(b, legHex, M.Foil, 0.8, 1.6, 1.4, 1.2)
	b(V(0, 1.9, 0), V(3.6, 0.6, 3.2), seatHex, M.Foil)
	b(V(0, 2.35, 0.1), V(3.2, 0.35, 2.9), cushionHex, M.Fabric)
	for _, sx in { -1, 1 } do
		b(V(sx * 2, 2.9, 0.1), V(0.7, 1.4, 3.2), armHex, armMat or M.Foil)
		b(R(sx * 2, 2.9, 1.72, 0, 0, 45), V(0.45, 0.45, 0.1), gemHex, M.Neon)
		b(R(sx * 1.4, 1.1, 1.62, 0, 0, 45), V(0.35, 0.35, 0.08), gemHex, M.Neon)
	end
end

CHAIRS[16] = { "Sun Throne", function(b)
	local CREAM = "FFF4DC"
	throneBase(b, GOLD2, GOLD, CREAM, GOLD, M.Foil, "3EE6E6")
	fan(b, V(0, 5.4, -1.55), arc(-80, 80, 20), 3.4, 0.6, 0.35, { GOLD, GOLD2 }, M.Foil)
	b(V(0, 4.6, -1.4), V(3.4, 4.4, 0.7), GOLD, M.Foil)
	b(V(0, 4.4, -1.04), V(2.4, 3.4, 0.1), CREAM, M.Fabric)
	b(V(0, 4.9, -0.97), V(0.3, 1.3, 0.05), "FFE066", M.Neon)
	b(V(0, 4.9, -0.97), V(1.3, 0.3, 0.05), "FFE066", M.Neon)
	b(R(0, 4.9, -0.96, 0, 0, 45), V(0.22, 0.8, 0.05), "FFE066", M.Neon)
	b(R(0, 4.9, -0.96, 0, 0, -45), V(0.22, 0.8, 0.05), "FFE066", M.Neon)
	glow(b(V(0, 5, -0.8), V(0.2, 0.2, 0.2), GOLD, M.Neon, 1), "FFD36B", 14)
end }

CHAIRS[17] = { "Dragon Throne", function(b)
	local S1, S2, S3, WING, WING2 = "5B4BD6", "3FB8C9", "7A62F0", "4A2A8A", "7F5CE0"
	throneBase(b, "3A2E7A", "3A2E7A", S1, GOLD, M.Foil, "C77DFF")
	for i = 0, 3 do
		for j = 0, 3 do
			b(V(-1.125 + i * 0.75, 2.56, -1.05 + j * 0.7), V(0.72, 0.1, 0.66), ({ S1, S2, S3 })[(i + j) % 3 + 1])
		end
	end
	b(V(0, 4.8, -1.45), V(3.4, 4.8, 0.7), GOLD, M.Foil)
	for r = 0, 5 do
		for c = 0, 3 do
			b(V(-1.05 + c * 0.7 + (r % 2) * 0.12, 3.1 + r * 0.62, -1.08), V(0.66, 0.58, 0.1), ({ S1, S2, S3 })[(r + c) % 3 + 1])
		end
	end
	for _, sx in { -1, 1 } do
		local pivot = CFrame.new(sx * 1.8, 6.1, -1.6)
		b(pivot * CFrame.Angles(0, 0, rad(-sx * 62)) * CFrame.new(0, 1.5, 0.08), V(2.6, 2.8, 0.12), WING) -- membrane
		fan(b, V(sx * 1.8, 6.1, -1.5), { sx * 25, sx * 50, sx * 75, sx * 100 }, 3.4, 0.4, 0.3, { WING2 })
		b(pivot * CFrame.Angles(0, 0, rad(-sx * 25)) * CFrame.new(0, 3.5, 0), V(0.4, 0.6, 0.4), GOLD, M.Foil) -- claw tip
		b(R(sx * 0.9, 7.5, -1.45, 0, 0, -sx * 15), V(0.4, 1.3, 0.4), GOLD, M.Foil)
	end
	b(R(0, 7, -1.08, 0, 0, 45), V(0.6, 0.6, 0.1), "C77DFF", M.Neon)
	glow(b(V(0, 5, -0.8), V(0.2, 0.2, 0.2), "C77DFF", M.Neon, 1), "A67BFF", 14)
end }

CHAIRS[18] = { "Galaxy Throne", function(b)
	local SPACE, SPACE2 = "1A1038", "34206B"
	throneBase(b, SPACE2, SPACE2, "5B3FD1", GOLD, M.Foil, "FF5FD2")
	b(V(0, 4.8, -1.45), V(3.4, 4.6, 0.7), GOLD, M.Foil)
	b(V(0, 4.7, -1.08), V(2.6, 3.8, 0.1), SPACE)
	local colours = { "FF5FD2", "5FA8FF", "FFFFFF", "B57BFF" }
	for i = 1, 14 do
		local a, r = i * 0.85, 0.15 + i * 0.075
		b(V(math.cos(a) * r, 4.7 + math.sin(a) * r * 0.8, -1.02), V(0.22, 0.22, 0.05), colours[i % 4 + 1], M.Neon)
		b(V(-math.cos(a) * r, 4.7 - math.sin(a) * r * 0.8, -1.02), V(0.2, 0.2, 0.05), colours[(i + 2) % 4 + 1], M.Neon)
	end
	b(V(0, 4.7, -1), V(0.5, 0.4, 0.05), "FFFFFF", M.Neon)
	for _, p in { V(-1, 6.2), V(0.9, 6.4), V(-0.8, 3.3), V(1.05, 3.1), V(0.2, 6.0) } do
		b(V(p.X, p.Y, -1.02), V(0.1, 0.1, 0.04), "FFFFFF", M.Neon)
	end
	for k = 0, 19 do -- tilted orbit ring of gold beads
		local t = k / 20 * math.pi * 2
		b(V(math.cos(t) * 2.5, 5.4 + math.sin(t) * 0.55, -1.45 + math.sin(t) * 1.2), V(0.3, 0.3, 0.3), GOLD, M.Foil)
	end
	b(V(-2.3, 6.1, -0.4), V(0.6, 0.6, 0.6), "FF9F43")
	b(V(2.4, 5.2, -0.7), V(0.5, 0.5, 0.5), "B57BFF")
	b(R(0, 7.45, -1.45, 0, 0, 45), V(0.8, 0.8, 0.3), GOLD, M.Foil)
	b(V(0, 7.45, -1.45), V(0.35, 1.4, 0.3), GOLD, M.Foil)
	glow(b(V(0, 4.7, -0.8), V(0.2, 0.2, 0.2), "FF5FD2", M.Neon, 1), "D27BFF", 14)
end }

CHAIRS[19] = { "Phoenix Throne", function(b)
	local RED, ORANGE, YELLOW = "E0301E", "FF7A1A", "FFC83D"
	throneBase(b, "8E1B12", RED, "C21E2E", GOLD, M.Foil, "FF4A3D")
	fan(b, V(0, 3.4, -1.75), arc(-70, 70, 17.5), 4.4, 0.7, 0.3, { RED }, M.SmoothPlastic)
	fan(b, V(0, 3.4, -1.6), arc(-60, 60, 20), 3.5, 0.6, 0.3, { ORANGE })
	fan(b, V(0, 3.4, -1.45), arc(-45, 45, 22.5), 2.6, 0.5, 0.3, { YELLOW })
	b(V(0, 4.3, -1.25), V(2.8, 3.4, 0.4), RED)
	b(V(0, 6.4, -1.2), V(0.7, 1.2, 0.6), ORANGE)
	b(V(0, 7.15, -1), V(0.9, 0.8, 0.9), RED)
	b(V(0, 7.05, -0.45), V(0.3, 0.3, 0.4), YELLOW)
	b(V(0, 7.75, -1.1), V(0.25, 0.6, 0.25), YELLOW, M.Neon)
	for _, sx in { -1, 1 } do
		b(V(sx * 0.3, 7.3, -0.54), V(0.15, 0.15, 0.05), "111111")
		fan(b, V(sx * 2.1, 3.6, -0.9), { sx * 40, sx * 65, sx * 90 }, 2.4, 0.5, 0.3, { ORANGE, RED, YELLOW })
	end
	glow(b(V(0, 4.5, -0.8), V(0.2, 0.2, 0.2), ORANGE, M.Neon, 1), "FF8A3D", 14)
end }

CHAIRS[20] = { "Frost Aurora Throne", function(b)
	local ICE, ICE2, NIGHT = "A8E6FF", "D8F4FF", "14224A"
	throneBase(b, ICE, ICE, "6E7BFF", ICE, M.Ice, "3EE6E6")
	fan(b, V(0, 5.6, -1.6), arc(-60, 60, 20), 2.6, 0.55, 0.4, { ICE2 }, M.Glass)
	b(V(0, 4.8, -1.45), V(3.4, 4.6, 0.7), ICE, M.Ice)
	b(V(0, 4.6, -1.08), V(2.6, 3.6, 0.1), NIGHT)
	local aurora = { "4DFFB0", "3EE6E6", "5FA8FF", "B57BFF" }
	for i = 0, 11 do
		local x = -1.1 + i * 0.2
		local h = 1 + 0.5 * math.sin(i * 0.7)
		b(V(x, 4.7 + 0.35 * math.sin(i * 0.6), -1.02), V(0.2, h, 0.05), aurora[math.floor(i / 3) + 1], M.Neon)
	end
	for _, a in { 0, 60, 120 } do
		b(R(0, 7.6, -1.45, 0, 0, a), V(0.2, 1.3, 0.15), "FFFFFF", M.Neon)
	end
	glow(b(V(0, 4.8, -0.8), V(0.2, 0.2, 0.2), "4DFFB0", M.Neon, 1), "7DFFE0", 14)
end }

-- ================= Showroom on the deck =================
-- Four side-by-side columns, Common to Legendary from north to south, chairs facing west toward the spawn.
-- Each column steps up toward the back so every chair shows over the one in front, and each rarity title
-- floats over its own column, so the titles never cover each other.
local RARITIES = { { "COMMON", "3FA34D" }, { "RARE", "2F6FE0" }, { "EPIC", "8A3FE0" }, { "LEGENDARY", "E0A21F" } }
local SCALE = 1.15 -- the Studio showroom was scaled up by hand: build at 1, then scale
local STEP, RISE, WIDTH, COL_GAP = 14, 2.4, 16, 21 / SCALE
local DECK_TOP = 3
local FACE_WEST = CFrame.Angles(0, math.rad(-90), 0)
local function billboard(part, text, hex, w, h, size, dist)
	local g = Instance.new("BillboardGui", part)
	g.Size, g.MaxDistance = UDim2.fromOffset(w, h), dist
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Text, t.TextSize = UDim2.fromScale(1, 1), 1, text, size
	t.Font, t.TextColor3 = Enum.Font.FredokaOne, Color3.fromHex(hex)
	t.Parent = g
	Instance.new("UIStroke", t).Thickness = 2.5
end
local function title(part, text, hex)
	local colour = Color3.fromHex(hex)
	local g = Instance.new("BillboardGui", part)
	g.Size, g.LightInfluence, g.MaxDistance = UDim2.fromScale(18, 5), 0, 400 -- studs: a real-sized sign
	local t = Instance.new("TextLabel", g)
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.Text, t.Font, t.TextColor3 = text, Enum.Font.FredokaOne, Color3.new(1, 1, 1)
	local grad = Instance.new("UIGradient", t)
	grad.Rotation = 90
	grad.Color = text == "LEGENDARY"
		and ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("FFF4B0")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("FFC83D")), ColorSequenceKeypoint.new(1, Color3.fromHex("C77A00")) })
		or ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.55), colour)
	local stroke = Instance.new("UIStroke", t)
	stroke.Thickness, stroke.Color = 4, colour:Lerp(Color3.new(0, 0, 0), 0.6)
end
local old = workspace:FindFirstChild("ChairCollection")
if old then old:Destroy() end
local samples = workspace:FindFirstChild("ChairSamples")
if samples then samples:Destroy() end
local root = Instance.new("Model")
root.Name = "ChairCollection"
for r, rarity in RARITIES do
	local z = (r - 2.5) * COL_GAP
	local fancy = r >= 3
	local rowModel = Instance.new("Model")
	rowModel.Name = rarity[1]
	rowModel.Parent = root
	local col = builder(rowModel, CFrame.new(0, DECK_TOP, z))
	for c = 1, 5 do
		local info = CHAIRS[(r - 1) * 5 + c]
		local x, top = (c - 1) * STEP, 0.6 + (c - 1) * RISE
		col(V(x, top / 2, 0), V(STEP, top, WIDTH), "5C3A1A", M.WoodPlanks).Name = "Step"
		-- glowing edge 0.01 above the top and in front of the face: flush faces z-fight (flicker)
		col(V(x - STEP / 2 + 0.12, top + 0.06, 0), V(0.25, 0.1, WIDTH), rarity[2], M.Neon).Name = "Edge"
		local chair = Instance.new("Model")
		chair.Name = info[1]
		chair:SetAttribute("Rarity", rarity[1])
		chair.Parent = rowModel
		local stand = builder(chair, CFrame.new(x, DECK_TOP + top, z) * FACE_WEST)
		stand(V(0, 0.2, 0), V(6, 0.4, 6), "3B2414", M.WoodPlanks) -- two-tier stand: dark base, rarity top
		stand(V(0, 0.5, 0), V(5.2, 0.2, 5.2), rarity[2], M.SmoothPlastic)
		if fancy then -- glowing edges on epic and legendary stands
			for _, e in { { V(0, 0.42, 3), V(6, 0.1, 0.12) }, { V(0, 0.42, -3), V(6, 0.1, 0.12) }, { V(3, 0.42, 0), V(0.12, 0.1, 6) }, { V(-3, 0.42, 0), V(0.12, 0.1, 6) } } do
				stand(e[1], e[2], rarity[2], M.Neon)
			end
		end
		local label = stand(V(0, 7.5, 0), V(0.5, 0.5, 0.5), "FFFFFF") -- just over the chair, so a column's names don't pile up
		label.Transparency, label.CanCollide = 1, false
		billboard(label, info[1], "FFFFFF", 200, 30, 20, 45) -- shows as you walk up to a column, not all at once
		info[2](builder(chair, CFrame.new(x, DECK_TOP + top + 0.6, z) * FACE_WEST))
		task.wait()
	end
	local tag = col(V(2 * STEP, 0.6 + 4 * RISE + 14 / SCALE, 0), V(1, 1, 1), "FFFFFF", nil, 1)
	tag.Name, tag.CanCollide, tag.CanQuery = "RarityTitle", false, false
	title(tag, rarity[1], rarity[2])
end
-- Into the deck's south-east corner (350 deck, rail at x 175 / z 239): back edge at x 165, centred on z 183.5,
-- clear of the Play Area (x, z < 130) and the corner lantern at (166, 230).
root:ScaleTo(SCALE)
local function bounds()
	local mn, mx = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then mn, mx = mn:Min(p.Position - p.Size / 2), mx:Max(p.Position + p.Size / 2) end
	end
	return mn, mx
end
local mn, mx = bounds()
root:PivotTo(root:GetPivot() + V(165 - mx.X, DECK_TOP - mn.Y, 183.5 - (mn.Z + mx.Z) / 2))
mn, mx = bounds()
assert(mn.X > 83 and mx.X < 167 and mn.Z > 140 and mx.Z < 228, "showroom is out of its corner")
root.Parent = workspace
return #root:GetDescendants()
