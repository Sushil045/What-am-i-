-- Sphinx Oasis, blocky toy-brick style. Run once in Studio's command bar on an empty Baseplate (replaces Park.luau).
-- Builds workspace.RiddlePark in the shape Match.server.luau expects: tables with Capacity, BillboardGui.Status and Seats.
-- Cubes only: no cylinders or balls. Studded tops give the toy look.
local old = workspace:FindFirstChild("RiddlePark")
if old then old:Destroy() end
local park = Instance.new("Model")
park.Name = "RiddlePark"
local V = Vector3.new
local function block(name, pos, size, color, shadow)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.Position, p.Color = name, true, size, pos, Color3.fromHex(color)
	p.Material, p.CanTouch, p.CastShadow = Enum.Material.Plastic, false, shadow == true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
	p.Parent = park
	return p
end
local function sign(p, title, offset)
	local b = Instance.new("BillboardGui", p)
	b.Size, b.StudsOffset, b.MaxDistance = UDim2.fromOffset(152, 46), V(0, offset, 0), 60
	local l = Instance.new("TextLabel", b)
	l.Name, l.Size, l.Text = "Status", UDim2.fromScale(1, 1), title
	l.BackgroundColor3, l.TextColor3, l.TextSize, l.Font = Color3.fromHex("3B2414"), Color3.new(1, 1, 1), 18, Enum.Font.FredokaOne
	Instance.new("UICorner", l)
	local s = Instance.new("UIStroke", l)
	s.Color, s.Thickness, s.ApplyStrokeMode = Color3.new(0, 0, 0), 3, Enum.ApplyStrokeMode.Border
	return l
end

local SAND, SAND2, STONE, STONE2, DARK = "F5C66B", "E9B655", "E0A458", "C98C42", "5B3A1E"
block("Sand", V(0, -0.5, -15), V(200, 1, 230), SAND)
-- checker patches break up the big floor
for x = -80, 80, 40 do
	for z = -100, 80, 40 do
		if (x + z) % 80 == 0 then block("SandPatch", V(x, 0.05, z), V(20, 0.1, 20), SAND2) end
	end
end

-- Terraces with block stairs facing spawn: {top height, centre z, depth}. Each step rises 0.75.
for i, t in { { 1.5, -32, 34 }, { 3, -72, 46 } } do
	local h, z, d = t[1], t[2], t[3]
	block("Terrace" .. i, V(0, h / 2, z), V(120, h, d), i == 1 and STONE or STONE2, true)
	for s = 1, 2 do
		local top = h - 1.5 + s * 0.75
		block("Step", V(0, top / 2, z + d / 2 + (3 - s) * 2 - 1), V(24, top, 2), i == 1 and STONE2 or STONE)
	end
end

-- Square oasis pool with a stone rim and palms made of stacked cubes
block("PoolRim", V(0, 0.2, 0), V(32, 0.4, 32), STONE)
local water = block("Water", V(0, 0.25, 0), V(26, 0.4, 26), "3EC5E8")
water.TopSurface, water.Transparency = Enum.SurfaceType.Smooth, 0.15
for k = 1, 8 do
	local a = k * math.pi * 2 / 8 + math.pi / 8
	local base = V(math.round(math.sin(a) * 19), 0, math.round(math.cos(a) * 19))
	local lean = V(math.sin(a), 0, math.cos(a)) * 0.35
	for j = 0, 5 do
		block("PalmTrunk", base + lean * j + V(0, 1 + j * 2, 0), V(1.6, 2, 1.6), j % 2 == 0 and "9C6B3A" or "7E5329", true)
	end
	local top = base + lean * 6 + V(0, 12.5, 0)
	block("PalmTop", top, V(3, 2, 3), "2F9E44", true)
	block("PalmLeaf", top + V(0, -0.5, 0), V(11, 1, 3), "42B858", true)
	block("PalmLeaf", top + V(0, -0.5, 0), V(3, 1, 11), "42B858", true)
	block("Coconut", top + V(1.2, -1.6, 1.2), V(1, 1, 1), "6B4220")
end

-- Ruined columns of stacked cubes on terrace 1, with fallen blocks
for _, x in { -52, -38, 38, 52 } do
	for _, z in { -20, -44 } do
		local n = 3 + (x * z) % 3
		for j = 0, n do
			block("Column", V(x, 1.5 + 1.25 + j * 2.5, z), V(j % 2 == 0 and 4 or 3.5, 2.5, j % 2 == 0 and 4 or 3.5), j % 2 == 0 and "EDB866" or "D9A04F", true)
		end
		block("Fallen", V(x + 3, 2.25, z + 3), V(3, 1.5, 3), "D9A04F", true)
	end
end

-- The Sphinx: a giant stepped statue facing the oasis
local sz = -112
local S, S2, BLUE, GOLD = "E3A85A", "CF9446", "2A5DB0", "FFD23F"
block("SphinxBase", V(0, 2, sz), V(52, 4, 60), STONE2, true)
block("SphinxBody", V(0, 12, sz - 8), V(36, 16, 40), S, true)
block("SphinxHaunch", V(0, 22, sz - 18), V(30, 4, 18), S2, true)
block("SphinxChest", V(0, 19, sz + 12), V(24, 30, 12), S, true)
block("SphinxNeck", V(0, 35, sz + 12), V(14, 4, 10), S2, true)
block("SphinxHead", V(0, 43, sz + 14), V(16, 14, 14), S, true)
for i, w in { 26, 24, 22 } do -- headdress side flaps, striped
	block("Headdress", V(0, 47 - i * 4, sz + 10), V(w, 4, 6), i % 2 == 1 and BLUE or GOLD, true)
end
block("HeaddressTop", V(0, 51, sz + 13), V(18, 2, 16), BLUE, true)
block("HeaddressBand", V(0, 49, sz + 21.1), V(16, 1.5, 0.4), GOLD)
for _, x in { -4, 4 } do
	block("SphinxEyeWhite", V(x, 45, sz + 21.2), V(3.5, 2, 0.4), "FFFFFF")
	block("SphinxEye", V(x, 45, sz + 21.5), V(1.5, 2, 0.4), "111111")
end
block("SphinxNose", V(0, 42, sz + 21.5), V(2, 3, 1.5), S2)
block("SphinxMouth", V(0, 39, sz + 21.2), V(5, 1, 0.4), DARK)
block("SphinxBeard", V(0, 34, sz + 20), V(3, 6, 3), BLUE, true)
for _, x in { -11, 11 } do
	block("SphinxPaw", V(x, 7, sz + 28), V(9, 6, 28), S, true)
	for t = -1, 1 do
		block("SphinxToe", V(x + t * 3, 5, sz + 42.6), V(2.5, 2, 1.2), S2)
	end
end
sign(block("SphinxSign", V(0, 56, sz + 14), V(1, 1, 1), SAND), "ANSWER THE SPHINX", 0)

-- Tables: {capacity, colour, x, ground y, z}. Square tops, block legs, block seats.
local TABLES = {
	{ 2, "1FC7B0", -22, 0, 36 }, { 2, "1FC7B0", 22, 0, 36 },
	{ 3, "FF7A45", -34, 0, 4 }, { 3, "FF7A45", 34, 0, 4 },
	{ 4, "8A5CF6", -22, 1.5, -32 }, { 4, "8A5CF6", 22, 1.5, -32 },
	{ 8, "FF4F9A", -24, 3, -70 }, { 8, "FF4F9A", 24, 3, -70 },
}
for i, t in TABLES do
	local n, c, center = t[1], t[2], V(t[3], t[4], t[5])
	local w = n == 8 and 11 or 8
	block("Rug", center + V(0, 0.05, 0), V(w + 11, 0.1, w + 11), "FFF1D0")
	block("Leg", center + V(0, 1.4, 0), V(3, 2.7, 3), DARK)
	local top = block("Desk" .. i, center + V(0, 3, 0), V(w, 0.65, w), c, true)
	top:SetAttribute("Capacity", n)
	block("DeskTrim", center + V(0, 2.6, 0), V(w + 0.6, 0.3, w + 0.6), DARK)
	sign(top, n .. " PLAYERS\n0 / " .. n, 4)
	for k = 1, n do
		local pos = center + V(math.sin(k * math.pi * 2 / n), 0, math.cos(k * math.pi * 2 / n)) * (n == 8 and 7.6 or 6)
		local s = Instance.new("Seat")
		s.Name, s.Anchored, s.Size, s.Color = "Chair", true, V(3, 0.6, 3), top.Color
		s.Material, s.TopSurface = Enum.Material.Plastic, Enum.SurfaceType.Studs
		s.CFrame = CFrame.lookAt(pos, center) + V(0, 1.7, 0)
		s.Parent = top
		block("Base", pos + V(0, 0.7, 0), V(2, 1.4, 2), DARK)
		local q = Instance.new("ProximityPrompt", s)
		q.ActionText, q.ObjectText, q.MaxActivationDistance, q.RequiresLineOfSight = "Sit", n .. " players", 6, false
	end
end

-- Shop stall with a striped block awning; Riddle Book wall of stone tablets
local sx, bx, fz = -44, 44, 58
block("ShopCounter", V(sx, 2, fz), V(14, 4, 4), "C0392B", true)
block("ShopCounterTop", V(sx, 4.25, fz), V(15, 0.5, 5), "F7E1B5")
for _, x in { -7, 7 } do
	block("ShopPost", V(sx + x, 5, fz + 3), V(1, 10, 1), DARK, true)
end
for k = -4, 4 do
	block("Awning", V(sx + k * 2, 10.5, fz + 3), V(2, 1, 7), k % 2 == 0 and "FFFFFF" or "E74C3C", true)
end
sign(block("ShopSign", V(sx, 14, fz), V(1, 1, 1), SAND), "SHOP", 0)
block("BookWall", V(bx, 6, fz), V(22, 12, 3), STONE2, true)
block("BookWallCap", V(bx, 12.5, fz), V(24, 1, 4), STONE)
for k = 0, 4 do
	block("Tablet", V(bx - 8 + k * 4, 6, fz + 1.6), V(3, 5, 0.4), ({ "5DD39E", "4AA8FF", "FF9F43", "B57BFF", "FFD23F" })[k + 1])
end
sign(block("BookSign", V(bx, 16, fz), V(1, 1, 1), SAND), "RIDDLE BOOK", 0)
for _, name in { "ShopSign", "BookSign", "SphinxSign" } do
	park[name].Transparency, park[name].CanCollide = 1, false
end

-- Invisible edge walls so nobody walks off the sand
for _, w in { { V(0, 10, 100), V(200, 20, 1) }, { V(0, 10, -130), V(200, 20, 1) }, { V(100, 10, -15), V(1, 20, 230) }, { V(-100, 10, -15), V(1, 20, 230) } } do
	local e = block("Edge", w[1], w[2], SAND)
	e.Transparency = 1
end

park.Parent = workspace
workspace.SpawnLocation.CFrame = CFrame.new(0, 0.6, 75)
workspace.SpawnLocation.Transparency, workspace.SpawnLocation.Duration = 1, 0
workspace.SpawnLocation.Decal.Transparency = 1
workspace.Baseplate.Color = Color3.fromHex(SAND)
workspace.Baseplate.Texture.Transparency = 1

-- Bright toy lighting: high sun, soft shadows, light haze
local L = game:GetService("Lighting")
L.ClockTime, L.GeographicLatitude = 14, 25
L.Ambient, L.OutdoorAmbient = Color3.fromRGB(140, 125, 110), Color3.fromRGB(170, 155, 135)
L.Brightness, L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 2.2, 0.5, 0.2
local atmo = L:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", L)
atmo.Density, atmo.Color, atmo.Decay, atmo.Haze = 0.25, Color3.fromRGB(255, 230, 190), Color3.fromRGB(255, 200, 130), 0.8

workspace.CurrentCamera.CFrame = CFrame.lookAt(V(0, 70, 120), V(0, 0, -30))
return #park:GetDescendants()
