-- Lake world: wooden deck, terrain lake and flat snowy shore with block trees and rocks.
-- Run once in Studio's command bar.
-- Water level is y = 0, the deck top is y = 3, the shore top is y = 4. Runs in phases with waits so Studio stays responsive.
-- The Sphinx Oasis (workspace.RiddlePark), if present, is moved to ServerStorage, not deleted.
local V = Vector3.new
local T = workspace.Terrain
local M = Enum.Material
local rng = Random.new(2026) -- fixed seed: the same world every run

local LAKE_R, SAND_R = 650, 1024 -- support shore trees out to radius 1000
local DECK, DECK_TOP = 400, 3

-- ---------- 0. Clear the middle ----------
local oasis = workspace:FindFirstChild("RiddlePark")
if oasis and oasis:GetAttribute("World") ~= "Lake" then -- the lake's own tables (Tables.luau) stay
	oasis.Name = "SphinxOasis"
	oasis.Parent = game:GetService("ServerStorage")
end
for _, n in { "LakeWorld" } do
	local old = workspace:FindFirstChild(n)
	if old then old:Destroy() end
end
if workspace:FindFirstChild("Baseplate") then
	workspace.Baseplate.Parent = game:GetService("ServerStorage")
end
T:Clear()

local world = Instance.new("Model")
world.Name = "LakeWorld"
local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = world
	return f
end
local function block(parent, name, cf, size, color, shadow)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.Color = name, true, size, typeof(color) == "Color3" and color or Color3.fromHex(color)
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Material, p.CanTouch, p.CastShadow = M.Plastic, false, shadow ~= false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
	p.Parent = parent
	return p
end

-- The flat shore supports the trees and rocks without a grass field or mountain ring.
T:FillCylinder(CFrame.new(0, -10, 0), 28, SAND_R, M.Sand)
T:FillCylinder(CFrame.new(0, -12, 0), 24, LAKE_R, M.Air) -- water won't replace solid cells: carve first
T:FillCylinder(CFrame.new(0, -12, 0), 24, LAKE_R, M.Water)
T:FillCylinder(CFrame.new(0, 3, 0), 6, LAKE_R, M.Air)
T:FillCylinder(CFrame.new(0, -26, 0), 4, LAKE_R + 20, M.Sand) -- lake bed
local snowEdge = SAND_R + 8
T:ReplaceMaterial(Region3.new(V(-snowEdge, -8, -snowEdge), V(snowEdge, 12, snowEdge)), 4, M.Sand, M.Snow)
task.wait()

-- ---------- 3. Deck: planks, pilings, railing ----------
local deck = folder("Deck")
local WOOD = { "A0682F", "8E5A27", "B07438" }
local half_deck = DECK / 2
for i = 0, DECK / 4 - 1 do
	local x = -half_deck + 2 + i * 4
	block(deck, "Plank", V(x, DECK_TOP - 0.5, 0), V(4, 1, DECK), WOOD[i % 3 + 1], false)
end
block(deck, "Frame", V(0, DECK_TOP - 1.5, 0), V(DECK + 2, 1, DECK + 2), "5C3A1A", false)
for _, s in { -1, 1 } do
	for k = -half_deck, half_deck, 50 do
		block(deck, "Piling", V(k, -11, s * half_deck), V(3, 26, 3), "4A2E14")
		block(deck, "Piling", V(s * half_deck, -11, k), V(3, 26, 3), "4A2E14")
	end
end
-- railing all the way round: the deck is an island, nobody walks off into the lake
for _, n in { V(0, 0, -1), V(0, 0, 1), V(-1, 0, 0), V(1, 0, 0) } do
	local along = V(math.abs(n.Z), 0, math.abs(n.X))
	for k = -half_deck, half_deck, 20 do
		block(deck, "RailPost", n * (half_deck - 1) + along * k + V(0, DECK_TOP + 2, 0), V(1.5, 4, 1.5), "6B4220")
	end
	block(deck, "Rail", n * (half_deck - 1) + V(0, DECK_TOP + 3.75, 0), along * DECK + V(1, 0.75, 1) - along, "C98A4B")
end
-- lanterns on the deck corners and the middle of the south edge
local LAMP = half_deck - 10
for _, p in { V(-LAMP, 0, -LAMP), V(LAMP, 0, -LAMP), V(-LAMP, 0, LAMP), V(LAMP, 0, LAMP), V(-12, 0, LAMP), V(12, 0, LAMP) } do
	block(deck, "LanternPost", p + V(0, DECK_TOP + 3, 0), V(1.5, 6, 1.5), "3B2414")
	local lamp = block(deck, "Lantern", p + V(0, DECK_TOP + 6.75, 0), V(2.5, 1.5, 2.5), "FFD36B", false)
	lamp.Material = M.Neon
	local light = Instance.new("PointLight", lamp)
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 200, 120), 18, 0.6
end
task.wait()

-- ---------- 4. Shore decoration: trees, rocks, stones, reeds, lily pads ----------
local deco = folder("Shore")
local function onShore(r0, r1)
	local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(r0, r1)
	return V(math.sin(a) * d, 4, math.cos(a) * d), a
end
local function pine(p, s)
	local trunk = 2 * s
	for j = 0, 2 do
		block(deco, "Trunk", p + V(0, trunk / 2 + j * trunk, 0), V(1.6 * s, trunk, 1.6 * s), "6B4423")
	end
	local greens = { "2E7D32", "388E3C", "43A047", "4CAF50" }
	for j = 0, 3 do
		local w = (12 - j * 3) * s
		block(deco, "PineTier", p + V(0, trunk * 2.5 + j * 3 * s, 0), V(w, 3 * s, w), greens[j + 1])
	end
end
local function oak(p, s)
	local h = 7 * s
	block(deco, "Trunk", p + V(0, h / 2, 0), V(2.2 * s, h, 2.2 * s), "7A4E2A")
	local top = p + V(0, h + 3 * s, 0)
	local leaf = Color3.fromHex(({ "5DBB4A", "4FA83D", "6CC24A" })[rng:NextInteger(1, 3)])
	block(deco, "Canopy", top, V(12 * s, 7 * s, 12 * s), leaf)
	for _, o in { V(5, -1, 0), V(-5, -1, 0), V(0, -1, 5), V(0, -1, -5), V(0, 4, 0) } do
		block(deco, "Canopy", top + o * s, V(6 * s, 5 * s, 6 * s), leaf:Lerp(Color3.new(1, 1, 0.6), 0.08))
	end
end
local function rock(p, s, mossy)
	local greys = { "8D8D8D", "7A7A7A", "A3A3A3", "6E6E6E" }
	for j = 1, rng:NextInteger(2, 4) do
		local size = V(rng:NextNumber(3, 7), rng:NextNumber(2, 5), rng:NextNumber(3, 7)) * s
		local off = V(rng:NextNumber(-3, 3), size.Y / 2 - 0.5, rng:NextNumber(-3, 3)) * s
		local r = block(deco, "Rock", CFrame.new(p + off) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6.28), rng:NextNumber(-0.25, 0.25)), size, greys[rng:NextInteger(1, 4)])
		r.Material = M.Slate
		if mossy and j == 1 then
			block(deco, "Moss", r.CFrame * CFrame.new(0, size.Y / 2 + 0.2, 0), V(size.X * 0.8, 0.4, size.Z * 0.8), "5E9E3A", false)
		end
	end
end
for i = 1, 170 do
	local p = onShore(LAKE_R + 70, 1000)
	if i % 3 == 0 then oak(p, rng:NextNumber(1.4, 2.2)) else pine(p, rng:NextNumber(1.5, 2.6)) end
	if i % 15 == 0 then task.wait() end
end
for i = 1, 70 do
	rock(onShore(LAKE_R + 20, 980), rng:NextNumber(1.2, 3), i % 2 == 0)
end
-- small stones and reeds along the water's edge
for i = 1, 120 do
	local p, a = onShore(LAKE_R + 2, LAKE_R + 40) -- on the sand, not floating over the water
	if i % 3 == 0 then
		for k = 0, 2 do
			block(deco, "Reed", p + V(k * 0.8 - 0.8, 2 + k % 2, 0), V(0.4, 4 + k % 2 * 2, 0.4), "6E9F3A", false)
		end
	else
		local s = rng:NextNumber(1, 2.5)
		local st = block(deco, "Stone", CFrame.new(p + V(0, s / 2 - 0.4, 0)) * CFrame.Angles(0, a, 0), V(s * 1.4, s, s), ({ "B0A89A", "9C9486", "C2B8A6" })[i % 3 + 1], false)
		st.Material = M.Slate
	end
end
-- lily pads on the open water
for i = 1, 40 do
	local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(450, LAKE_R - 20)
	local p = V(math.sin(a) * d, 0.15, math.cos(a) * d)
	if math.abs(p.X) > half_deck + 10 or math.abs(p.Z) > half_deck + 10 then
		block(deco, "LilyPad", CFrame.new(p) * CFrame.Angles(0, a, 0), V(4, 0.2, 4), "3F9B3A", false)
		if i % 4 == 0 then
			block(deco, "Flower", p + V(0.6, 0.5, 0.6), V(1, 0.8, 1), "FF8FC7", false)
		end
	end
end
world.Parent = workspace
task.wait()

-- ---------- 5. Sky and lighting ----------
local L = game:GetService("Lighting")
local function effect(class, name)
	local e = L:FindFirstChild(name) or Instance.new(class)
	e.Name, e.Parent = name, L
	return e
end
L.ClockTime, L.GeographicLatitude = 15.2, 35
L.Brightness, L.ExposureCompensation = 2.6, 0.1
L.Ambient, L.OutdoorAmbient = Color3.fromRGB(110, 115, 130), Color3.fromRGB(150, 155, 170)
L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 0.6, 0.8
L.ShadowSoftness = 0.25
local atmo = effect("Atmosphere", "Atmosphere")
atmo.Density, atmo.Offset, atmo.Haze, atmo.Glare = 0.2, 0.3, 0.4, 0.2
atmo.Color, atmo.Decay = Color3.fromRGB(200, 220, 245), Color3.fromRGB(110, 140, 190)
local sky = effect("Sky", "Sky")
sky.SunAngularSize, sky.MoonAngularSize, sky.CelestialBodiesShown, sky.StarCount = 14, 9, true, 2000
local bloom = effect("BloomEffect", "Bloom")
bloom.Intensity, bloom.Size, bloom.Threshold = 0.6, 28, 1.6
local rays = effect("SunRaysEffect", "SunRays")
rays.Intensity, rays.Spread = 0.08, 0.6
local cc = effect("ColorCorrectionEffect", "ColorCorrection")
cc.Saturation, cc.Contrast, cc.Brightness, cc.TintColor = 0.18, 0.08, 0.02, Color3.fromRGB(255, 250, 242)
local dof = L:FindFirstChild("DepthOfField")
if dof then dof.Enabled = false end -- blurs the deck players stand on
local clouds = T:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", T)
clouds.Cover, clouds.Density, clouds.Color = 0.55, 0.65, Color3.fromRGB(255, 255, 255)
T.WaterColor, T.WaterTransparency, T.WaterReflectance = Color3.fromRGB(25, 110, 150), 0.35, 0.35
T.WaterWaveSize, T.WaterWaveSpeed = 0.25, 8

-- ---------- 6. Spawn on the deck ----------
local spawn = workspace:FindFirstChild("SpawnLocation")
if spawn then
	spawn.CFrame = CFrame.new(0, DECK_TOP + 0.6, 150) -- 50 studs in from the south rail
	spawn.Transparency, spawn.CanCollide, spawn.Duration = 1, false, 0
	if spawn:FindFirstChild("Decal") then spawn.Decal.Transparency = 1 end
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(V(0, 260, 900), V(0, 0, 0))
return #world:GetDescendants()
