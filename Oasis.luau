-- Sphinx Oasis graybox. Run once in Studio's command bar on an empty Baseplate (replaces Park.luau).
-- Builds workspace.RiddlePark in the shape Match.server.luau expects: tables with Capacity, BillboardGui.Status and Seats.
local old = workspace:FindFirstChild("RiddlePark")
if old then old:Destroy() end
local park = Instance.new("Model")
park.Name = "RiddlePark"
local V = Vector3.new
local function part(name, pos, size, color, shape, shadow)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	p.Name, p.Anchored, p.Size, p.Position, p.Color = name, true, size, pos, Color3.fromHex(color)
	p.Material, p.CanTouch, p.CastShadow = Enum.Material.SmoothPlastic, false, shadow == true
	if shape and shape ~= "Wedge" then p.Shape = Enum.PartType[shape] end
	p.Parent = park
	return p
end
local function disc(pos, d, h, c, shadow)
	local p = part("Ring", pos, V(h, d, d), c, "Cylinder", shadow)
	p.Orientation = V(0, 0, 90)
	return p
end
local function sign(p, title, offset)
	local b = Instance.new("BillboardGui", p)
	b.Size, b.StudsOffset, b.MaxDistance = UDim2.fromOffset(152, 46), V(0, offset, 0), 60
	local l = Instance.new("TextLabel", b)
	l.Name, l.Size, l.Text = "Status", UDim2.fromScale(1, 1), title
	l.BackgroundColor3, l.TextColor3, l.TextSize, l.Font = Color3.fromHex("5A3A1E"), Color3.new(1, 1, 1), 16, Enum.Font.GothamBold
	Instance.new("UICorner", l)
	return l
end

local SAND, STONE, DARK = "E8C98A", "D9B377", "6B4A2B"
part("Sand", V(0, -0.55, -15), V(200, 1, 230), SAND)

-- Terraces with full-width ramps facing spawn: {top height, centre z, depth}
for i, t in { { 1.5, -32, 34 }, { 3, -72, 46 } } do
	local h, z, d = t[1], t[2], t[3]
	part("Terrace" .. i, V(0, h / 2 - 0.05, z), V(120, h, d), STONE, nil, true)
	local ramp = part("Ramp" .. i, V(0, h / 2 - 0.05, z + d / 2 + 4), V(40, h, 8), STONE, "Wedge")
	ramp.Orientation = V(0, 180, 0)
end

-- Oasis pool and palms
disc(V(0, 0.05, 0), 32, 0.3, STONE)
part("Water", V(0, 0.15, 0), V(0.2, 28, 28), "3FB6C8", "Cylinder").Orientation = V(0, 0, 90)
for k = 1, 7 do
	local a = k * math.pi * 2 / 7 + 0.3
	local base = V(math.sin(a) * 19, 0, math.cos(a) * 19)
	local trunk = part("PalmTrunk", base + V(0, 6, 0), V(1.6, 12, 1.6), "8A6239", nil, true)
	trunk.Orientation = V(math.cos(a) * 8, 0, -math.sin(a) * 8)
	part("PalmCrown", base + V(0, 12.5, 0), V(9, 3, 9), "3E8E4A", "Ball", true)
end

-- Broken columns along terrace 1, giant sphinx blockout behind terrace 2
for _, x in { -52, -38, 38, 52 } do
	for _, z in { -20, -44 } do
		local h = 12 - (x * z % 5) -- uneven heights read as ruins
		disc(V(x, 1.5 + h / 2, z), 4, h, "CFA56A", true)
	end
end
local sz = -112
part("SphinxBody", V(0, 10, sz - 6), V(36, 20, 44), "C99A5B", nil, true)
part("SphinxChest", V(0, 18, sz + 12), V(26, 24, 12), "C99A5B", nil, true)
part("SphinxHead", V(0, 36, sz + 12), V(16, 16, 14), "D4A766", nil, true)
part("SphinxHeaddress", V(0, 36, sz + 8), V(24, 22, 6), "2F5D8A", nil, true)
for _, x in { -11, 11 } do
	part("SphinxPaw", V(x, 3, sz + 26), V(9, 6, 26), "C99A5B", nil, true)
end
for _, x in { -4, 4 } do
	part("SphinxEye", V(x, 38, sz + 19.1), V(2.5, 1.5, 0.2), "1C1C1C")
end

-- Tables: {capacity, colour, x, ground y, z}
local TABLES = {
	{ 2, "34AFA2", -22, 0, 36 }, { 2, "34AFA2", 22, 0, 36 },
	{ 3, "EE775A", -34, 0, 4 }, { 3, "EE775A", 34, 0, 4 },
	{ 4, "7860D7", -22, 1.5, -32 }, { 4, "7860D7", 22, 1.5, -32 },
	{ 8, "DB548D", -24, 3, -70 }, { 8, "DB548D", 24, 3, -70 },
}
for i, t in TABLES do
	local n, c, center = t[1], t[2], V(t[3], t[4], t[5])
	disc(center + V(0, 0.08, 0), n == 8 and 24 or 19, 0.2, "F3DDAE")
	disc(center + V(0, 1.45, 0), 3, 2.7, DARK)
	local top = disc(center + V(0, 3, 0), n == 8 and 11 or 8, 0.65, c, true)
	top.Name = "Desk" .. i
	top:SetAttribute("Capacity", n)
	sign(top, n .. " PLAYERS\n0 / " .. n, 4)
	for k = 1, n do
		local pos = center + V(math.sin(k * math.pi * 2 / n), 0, math.cos(k * math.pi * 2 / n)) * (n == 8 and 7.6 or 6)
		local s = Instance.new("Seat")
		s.Name, s.Anchored, s.Size, s.Color = "Chair", true, V(3, 0.6, 3), top.Color
		s.CFrame = CFrame.lookAt(pos, center) + V(0, 1.7, 0)
		s.Parent = top
		part("Base", pos + V(0, 0.85, 0), V(2, 1.4, 2), DARK)
		local q = Instance.new("ProximityPrompt", s)
		q.ActionText, q.ObjectText, q.MaxActivationDistance, q.RequiresLineOfSight = "Sit", n .. " players", 6, false
	end
end

-- Placeholders for the shop stall and the Riddle Book wall (art pass later)
part("ShopStall", V(-44, 4, 58), V(16, 8, 8), "B5562E", nil, true)
part("ShopAwning", V(-44, 8.6, 61), V(18, 1, 6), "F2E3C0", nil, true)
part("BookWall", V(44, 6, 58), V(18, 12, 3), STONE, nil, true)
sign(part("ShopSign", V(-44, 12, 58), V(1, 1, 1), SAND), "SHOP", 0)
sign(part("BookSign", V(44, 14, 58), V(1, 1, 1), SAND), "RIDDLE BOOK", 0)
park:FindFirstChild("ShopSign").Transparency, park:FindFirstChild("BookSign").Transparency = 1, 1

-- Invisible edge walls so nobody walks off the sand
for _, w in { { V(0, 10, 100), V(200, 20, 1) }, { V(0, 10, -130), V(200, 20, 1) }, { V(100, 10, -15), V(1, 20, 230) }, { V(-100, 10, -15), V(1, 20, 230) } } do
	part("Edge", w[1], w[2], SAND).Transparency = 1
end

park.Parent = workspace
workspace.SpawnLocation.CFrame = CFrame.new(0, 0.6, 75)
workspace.SpawnLocation.Transparency, workspace.SpawnLocation.Duration = 1, 0
workspace.SpawnLocation.Decal.Transparency = 1
workspace.Baseplate.Color, workspace.Baseplate.Material = Color3.fromHex(SAND), Enum.Material.SmoothPlastic
workspace.Baseplate.Texture.Transparency = 1

local L = game:GetService("Lighting")
L.ClockTime, L.GeographicLatitude = 15.5, 25
L.Ambient, L.OutdoorAmbient = Color3.fromRGB(120, 100, 80), Color3.fromRGB(150, 130, 105)
L.Brightness, L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 2.5, 0.4, 0.3
local atmo = L:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", L)
atmo.Density, atmo.Color, atmo.Decay, atmo.Haze = 0.3, Color3.fromRGB(240, 215, 170), Color3.fromRGB(210, 160, 100), 1.2

workspace.CurrentCamera.CFrame = CFrame.lookAt(V(0, 70, 120), V(0, 0, -30))
return #park:GetDescendants()
