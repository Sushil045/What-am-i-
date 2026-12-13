-- Builds the lobby: a sunny park with hedges, trees and flowers, and a group of 4 game tables (2, 3, 4, 4 seats) in each corner.
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Map = {}

-- One group of 4 tables (offset from the group center, seats, color); the park has this group in each corner.
-- Plus-shaped so the diagonal path from the spawn runs between tables, not through one.
local GROUP = {
	{ Vector3.new(-15, 0, 0), 2, Color3.fromRGB(255, 99, 99) }, -- duel, coral
	{ Vector3.new(0, 0, -15), 3, Color3.fromRGB(80, 170, 255) }, -- sky blue
	{ Vector3.new(15, 0, 0), 4, Color3.fromRGB(255, 200, 50) }, -- sunny yellow
	{ Vector3.new(0, 0, 15), 4, Color3.fromRGB(180, 110, 255) }, -- purple
}
local CORNERS = {
	Vector3.new(-40, 0, -40),
	Vector3.new(40, 0, -40),
	Vector3.new(-40, 0, 40),
	Vector3.new(40, 0, 40),
}
local ROOM = 150 -- play area inside the hedges
local GATE = 18 -- width of the entrance gap in the south hedge (+Z side), the arch opening
local YARD_W, YARD_D = 60, 44 -- entrance courtyard outside the gate, where players spawn
local SEAT_DIST = 6

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

local function label(parent, name, text, y, h, size)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Text = text
	l.Size = UDim2.fromScale(1, h)
	l.Position = UDim2.fromScale(0, y)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.fromRGB(40, 30, 60)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = size
	c.Parent = l
	return l
end

-- Tree kinds: two canopy colors and the color of the leaves that fall from it.
local TREE_KINDS = {
	{ Color3.fromRGB(70, 170, 60), Color3.fromRGB(100, 195, 75), Color3.fromRGB(110, 190, 70) }, -- green
	{ Color3.fromRGB(255, 160, 195), Color3.fromRGB(255, 205, 225), Color3.fromRGB(255, 175, 205) }, -- blossom
	{ Color3.fromRGB(235, 130, 40), Color3.fromRGB(250, 190, 60), Color3.fromRGB(240, 150, 45) }, -- autumn
}
local KIND_CYCLE = { 1, 2, 1, 3, 1 }
local treeCount = 0

-- Free Creator Store model (scripts removed), stored in src/scenery and synced to ServerStorage.Scenery:
-- FlowerBush = "Flower Bush" by ShrimplyMaddz (asset 10842648544), pivot at the bottom center.
local function scenery(name)
	local folder = ServerStorage:FindFirstChild("Scenery")
	local model = folder and folder:FindFirstChild(name)
	assert(model, "ServerStorage.Scenery." .. name .. " is missing (it comes from src/scenery)")
	return model:Clone()
end

-- Low Poly Asset Pack (src/scenery/LowPoly.rbxm -> ServerStorage.Scenery.LowPoly): Tree (2 kinds), Rock (3),
-- Bench, Lamp, Fence, Crate, Grass, Red/PurpleMushroom, Yellow/PinkFlower. Their pivots are mid-model, so this
-- stands the model's base on `pos` and moves its pivot there (the tree sway bends around the base).
local function lowPoly(name: string, variant: number, pos: Vector3, scale: number, yaw: number): Model
	local pack = ServerStorage:FindFirstChild("Scenery") and ServerStorage.Scenery:FindFirstChild("LowPoly")
	assert(pack, "ServerStorage.Scenery.LowPoly is missing (it comes from src/scenery/LowPoly.rbxm)")
	local kinds = {}
	for _, m in pack:GetChildren() do
		if m.Name == name then
			table.insert(kinds, m)
		end
	end
	local model = kinds[(variant - 1) % #kinds + 1]:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true -- the pack ships them loose: unanchored pieces fall apart
		end
	end
	model:ScaleTo(model:GetScale() * scale) -- relative: some pack models are saved at odd scales (Lamp is 0.02)
	local box, size = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(box.X, box.Y - size.Y / 2, box.Z)
	model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
	return model
end

-- Deterministic variety from a position, 0..1.
local function vary(pos, salt)
	return ((pos.X * 12.9898 + pos.Z * 78.233 + salt) * 43.758) % 1
end

-- Tagged "SwayTree": the client script sways the tree around its base and drops leaves of LeafColor.
local function tree(pos, parent, scale: number?)
	treeCount += 1
	local kind = TREE_KINDS[KIND_CYCLE[treeCount % #KIND_CYCLE + 1]]
	local model = lowPoly("Tree", treeCount, pos, (scale or 0.6) * (0.85 + vary(pos, 1) * 0.3), vary(pos, 2) * math.pi * 2)
	for _, p in model:GetChildren() do
		if p.Name:find("^Icosphere") then -- the canopy; the other mesh is the trunk
			p.Color = kind[1]
		end
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- client gets the whole tree at once
	model:SetAttribute("LeafColor", kind[3])
	CollectionService:AddTag(model, "SwayTree")
	model.Parent = parent
end

local function bush(pos, parent)
	local model = scenery("FlowerBush")
	model:ScaleTo(model:GetScale() * (0.8 + vary(pos, 3) * 0.5))
	model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, vary(pos, 4) * math.pi * 2, 0))
	model.Parent = parent
end

local function flower(pos, color, parent)
	part({ Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = pos + Vector3.new(0, 0.6, 0),
		Material = Enum.Material.SmoothPlastic, Color = color, CanCollide = false, CanQuery = false, Parent = parent })
end

local function buildTable(id, center, seatCount, color, parent)
	local model = Instance.new("Model")
	model.Name = "Table" .. id
	model:SetAttribute("TableId", id)
	model:SetAttribute("MaxPlayers", seatCount)

	part({ Name = "Top", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 9, 9),
		CFrame = CFrame.new(center + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(230, 190, 140), Parent = model })
	part({ Name = "Leg", Size = Vector3.new(1.5, 3, 1.5), Position = center + Vector3.new(0, 1.5, 0),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(150, 110, 70), Parent = model })
	part({ Name = "Rug", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 18, 18),
		-- 0.1 above the paths (top 0.3), or the two surfaces z-fight and flicker where a path runs under the rug.
		CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.SmoothPlastic, Color = color, CanCollide = false, Parent = model })

	local seats = {}
	for i = 1, seatCount do
		local a = 2 * math.pi * (i - 1) / seatCount
		local pos = center + Vector3.new(math.sin(a) * SEAT_DIST, 1.5, math.cos(a) * SEAT_DIST)
		local seat = Instance.new("Seat")
		seat.Name = "Seat" .. i
		seat.Anchored = true
		seat.Size = Vector3.new(2.5, 1, 2.5)
		-- lookAt the table so seated players face it
		seat.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
		seat.Material = Enum.Material.SmoothPlastic
		seat.Color = Color3.new(1, 1, 1)
		seat.CanTouch = false -- walking into a chair doesn't sit you; only the E prompt (or ▶) does, through seat:Sit
		seat:SetAttribute("SeatIndex", i)
		seat.Parent = model
		-- "E  Sit" prompt; Main seats the player and hides it while the seat is taken or locked.
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SitPrompt"
		prompt.ActionText = "Sit"
		prompt.ObjectText = seatCount == 2 and "Duel" or seatCount .. " players"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = seat
		-- Chair frame: backrest behind the sitter (+Z is local "back") and 4 legs to the ground.
		part({ Name = "ChairBack", Size = Vector3.new(2.5, 3, 0.4), CFrame = seat.CFrame * CFrame.new(0, 2, 1.05),
			Material = Enum.Material.SmoothPlastic, Color = color, Parent = model })
		for _, o in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			part({ Name = "ChairLeg", Size = Vector3.new(0.3, 1, 0.3), CFrame = seat.CFrame * CFrame.new(o[1] * 1.05, -1, o[2] * 1.05),
				Material = Enum.Material.SmoothPlastic, Color = color, Parent = model })
		end
		seats[i] = seat
	end

	-- Billboard instead of a SurfaceGui: readable from every side of the table.
	local anchor = part({ Name = "SignAnchor", Size = Vector3.new(1, 1, 1), Position = center + Vector3.new(0, 11, 0),
		Transparency = 1, CanCollide = false, CanQuery = false, Parent = model })
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(12, 6)
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	gui.Parent = anchor
	local title = label(gui, "Title", seatCount == 2 and "DUEL · 2 PLAYERS" or seatCount .. " PLAYERS", 0, 0.22, 28)
	title.TextColor3 = color
	local letters = label(gui, "Letters", "_", 0.22, 0.5, 80)
	local status = label(gui, "Status", "Sit down to play", 0.74, 0.24, 26)

	model.PrimaryPart = model.Top
	model.Parent = parent
	return { id = id, maxPlayers = seatCount, model = model, seats = seats, title = title, letters = letters, status = status }
end

-- Entrance arch: a blocky ghost of 2-stud blocks (mint in two shades so the grid shows) with a plum outline,
-- two eyes and a name sign, plus ghost banners and G-H-O letter tiles in front.
local MINT = { Color3.fromRGB(165, 245, 205), Color3.fromRGB(148, 232, 190) }
local PLUM = Color3.fromRGB(80, 32, 62)
local CREAM = Color3.fromRGB(255, 238, 210)
local WOOD = Color3.fromRGB(195, 125, 60)
local HEAD = { [7] = 8, [8] = 8, [9] = 8, [10] = 7, [11] = 7, [12] = 6, [13] = 5, [14] = 4 } -- head rows: half width in cells
local TOP = 14
local function ghostArch(z: number, folder: Folder)
	-- Cell (c, r) is a block at x = c * 2, y = r * 2 + 1. Rows 0-6 are the two pillars (cells 5-8 out from the
	-- middle, plus cell 4 on row 6 to round the opening's corners); rows 7-14 are the stepped head.
	for r = 0, TOP do
		local half = HEAD[r] or 8
		local above = HEAD[r + 1] or (r < 6 and 8 or -1)
		for c = -half, half do
			local a = math.abs(c)
			if r >= 7 or a >= 5 or (r == 6 and a == 4) then
				local outline = a == half or a > above or r == TOP -- outer edge and every step's top
				local eye = (r == 10 or r == 11) and a == 2
				part({ Name = "ArchBlock", Size = Vector3.new(2, 2, 3), Position = Vector3.new(c * 2, r * 2 + 1, z),
					Material = Enum.Material.SmoothPlastic, Color = (outline or eye) and PLUM or MINT[(c + r) % 2 + 1], Parent = folder })
			end
		end
	end
	-- Wooden plinths under the pillars.
	for _, x in { -13, 13 } do
		part({ Name = "ArchPlinth", Size = Vector3.new(10, 2, 5), Position = Vector3.new(x, 1, z), Material = Enum.Material.Wood, Color = WOOD, Parent = folder })
	end
	-- Name sign on both faces, just proud of the blocks.
	for _, side in { -1, 1 } do
		local plate = part({ Name = "ArchSign", Size = Vector3.new(28, 5, 0.6), Position = Vector3.new(0, 16.5, z + side * 1.8),
			Material = Enum.Material.Wood, Color = PLUM, Parent = folder })
		local gui = Instance.new("SurfaceGui")
		gui.Face = side == 1 and Enum.NormalId.Back or Enum.NormalId.Front
		gui.PixelsPerStud = 40
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.Parent = plate
		label(gui, "Title", "GHOST / SUPERGHOST", 0.04, 0.5, 200).TextColor3 = CREAM
		label(gui, "Caption", "Don't Spell It! 👻", 0.54, 0.42, 200).TextColor3 = Color3.fromRGB(255, 212, 95)
	end

	local front = z + 1 -- the courtyard side
	-- Ghost banners on wooden posts.
	for _, x in { -22, 22 } do
		local out = math.sign(x)
		part({ Name = "BannerPost", Size = Vector3.new(0.7, 10, 0.7), Position = Vector3.new(x, 5, front + 2), Material = Enum.Material.Wood, Color = WOOD, Parent = folder })
		part({ Name = "BannerArm", Size = Vector3.new(3.4, 0.5, 0.5), Position = Vector3.new(x - out * 1.6, 9.4, front + 2), Material = Enum.Material.Wood, Color = WOOD, Parent = folder })
		local banner = part({ Name = "Banner", Size = Vector3.new(2.8, 4.4, 0.2), Position = Vector3.new(x - out * 1.9, 6.9, front + 2),
			Material = Enum.Material.Fabric, Color = PLUM, CanCollide = false, Parent = folder })
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.PixelsPerStud = 40
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.Parent = banner
			label(gui, "Ghost", "👻", 0.2, 0.5, 120)
		end
	end
	-- G-H-O letter tiles (the three strikes) on a plum stand.
	part({ Name = "TileStand", Size = Vector3.new(9.5, 2, 3.2), Position = Vector3.new(24, 1, front + 10), Material = Enum.Material.SmoothPlastic, Color = PLUM, Parent = folder })
	for i, ch in { "G", "H", "O" } do
		local tile = part({ Name = "LetterTile", Size = Vector3.new(2.6, 2.6, 2.6), Position = Vector3.new(24 + (i - 2) * 3, 3.3, front + 10),
			Material = Enum.Material.SmoothPlastic, Color = CREAM, Parent = folder })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back -- faces the courtyard (+Z)
		gui.PixelsPerStud = 40
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.Parent = tile
		local l = label(gui, "Letter", ch, 0.1, 0.8, 90)
		l.TextColor3, l.TextStrokeTransparency = PLUM, 1
	end
end

-- Courtyard decoration from the Low Poly pack. A fixed seed keeps the layout the same every server.
local rng = Random.new(7)
local FLOWERS = { "PinkFlower", "YellowFlower", "PinkFlower", "Grass" }
-- A border of flowers and grass tufts from `a` to `b`, slightly uneven so it looks planted, not printed.
local function flowerBorder(a: Vector3, b: Vector3, folder: Folder)
	local steps = math.floor((b - a).Magnitude / 1.6)
	for k = 0, steps do
		local p = a:Lerp(b, k / steps) + Vector3.new(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
		local m = lowPoly(FLOWERS[rng:NextInteger(1, #FLOWERS)], 1, p, rng:NextNumber(1.5, 2.1), rng:NextNumber(0, 6.28))
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = false, false, false, false
			end
		end
		m.Parent = folder
	end
end

-- The world around the park, so it never looks empty: a forest that thickens toward the edge, flower,
-- mushroom and rock patches, a pond with a dock and benches, and blocky hills closing the horizon.
-- Small props don't collide, cast shadows or take raycasts, which keeps a few hundred of them cheap.
local function surroundings(folder: Folder, half: number)
	local r = Random.new(11) -- fixed seed: the same world on every server
	local outside = Instance.new("Folder")
	outside.Name = "Surroundings"
	outside.Parent = folder
	local POND, POND_R = Vector3.new(-165, 0, 30), 24
	local EDGE = 262 -- hills sit here; the grass ends at 275

	local function free(p: Vector3, margin: number)
		local inPark = math.abs(p.X) < half + 16 + margin and math.abs(p.Z) < half + 16 + margin
		local inYard = math.abs(p.X) < 80 + margin and p.Z > half and p.Z < half + 85 + margin
		local inPond = (p - POND).Magnitude < POND_R + 8 + margin
		return not (inPark or inYard or inPond) and math.max(math.abs(p.X), math.abs(p.Z)) < EDGE - 20
	end
	local function quiet(model: Model, solid: boolean)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = solid, false, solid, solid
			end
		end
		model.Parent = outside
	end

	-- Forest: thin near the park, dense toward the hills.
	local trees = {}
	for _ = 1, 4000 do
		if #trees >= 170 then
			break
		end
		local p = Vector3.new(r:NextNumber(-EDGE, EDGE), 0, r:NextNumber(-EDGE, EDGE))
		local d = math.max(math.abs(p.X), math.abs(p.Z))
		local ok = free(p, 0) and r:NextNumber() < math.clamp((d - 100) / 120, 0.2, 1)
		for _, q in trees do
			if ok and (q - p).Magnitude < 15 then
				ok = false
			end
		end
		if ok then
			table.insert(trees, p)
			tree(p, outside, 0.8 + (d / EDGE) * 0.5) -- bigger toward the edge, so the forest rises to the hills
		end
	end

	-- Patches of flowers, grass tufts and mushrooms, and lone rocks.
	local SMALL = { "YellowFlower", "PinkFlower", "Grass", "Grass", "RedMushroom", "PurpleMushroom" }
	for _ = 1, 55 do
		local c = Vector3.new(r:NextNumber(-EDGE, EDGE), 0, r:NextNumber(-EDGE, EDGE))
		if free(c, 0) then
			local kind = SMALL[r:NextInteger(1, #SMALL)]
			for _ = 1, r:NextInteger(4, 8) do
				local p = c + Vector3.new(r:NextNumber(-6, 6), 0, r:NextNumber(-6, 6))
				quiet(lowPoly(r:NextNumber() < 0.3 and "Grass" or kind, r:NextInteger(1, 2), p, r:NextNumber(1.6, 2.6), r:NextNumber(0, 6.28)), false)
			end
		end
	end
	for _ = 1, 45 do
		local p = Vector3.new(r:NextNumber(-EDGE, EDGE), 0, r:NextNumber(-EDGE, EDGE))
		if free(p, 0) then
			quiet(lowPoly("Rock", r:NextInteger(1, 3), p - Vector3.new(0, 0.3, 0), r:NextNumber(0.8, 2), r:NextNumber(0, 6.28)), true)
		end
	end

	-- Pond: water, a rock rim, lily pads, a wooden dock, benches facing it and two lamps.
	part({ Name = "PondWater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, POND_R * 2, POND_R * 2),
		CFrame = CFrame.new(POND + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(70, 170, 235), Reflectance = 0.15, CanCollide = false, Parent = outside })
	part({ Name = "PondSand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, POND_R * 2 + 6, POND_R * 2 + 6),
		CFrame = CFrame.new(POND + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Plastic,
		Color = Color3.fromRGB(235, 215, 160), CanCollide = false, Parent = outside })
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		if math.abs(a - math.pi * 0.25) > 0.3 then -- leave room for the dock (toward the park)
			local p = POND + Vector3.new(math.cos(a), 0, math.sin(a)) * (POND_R + 2)
			quiet(lowPoly("Rock", i, p - Vector3.new(0, 0.6, 0), r:NextNumber(0.7, 1.2), r:NextNumber(0, 6.28)), true)
		end
	end
	for _ = 1, 7 do
		local a, d = r:NextNumber(0, 6.28), r:NextNumber(4, POND_R - 4)
		part({ Name = "LilyPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 2.6, 2.6),
			CFrame = CFrame.new(POND + Vector3.new(math.cos(a) * d, 0.4, math.sin(a) * d)) * CFrame.Angles(0, 0, math.rad(90)),
			Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(80, 175, 70), CanCollide = false, Parent = outside })
	end
	local toPark = (Vector3.zero - POND).Unit
	local dockDir = CFrame.lookAt(POND, POND + toPark) * CFrame.Angles(0, math.rad(45), 0) -- dock points out from the shore
	for k = 0, 6 do
		part({ Name = "DockPlank", Size = Vector3.new(6, 0.4, 1.6), CFrame = dockDir * CFrame.new(0, 0.9, -(POND_R + 3) + k * 1.8),
			Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(170, 115, 65), Parent = outside })
	end
	for _, side in { -1, 1 } do
		local spot = POND + toPark * (POND_R + 12) + toPark:Cross(Vector3.yAxis) * side * 8
		local bench = lowPoly("Bench", 1, spot, 1, 0)
		bench:PivotTo(CFrame.lookAt(spot, Vector3.new(POND.X, spot.Y, POND.Z)) * CFrame.Angles(0, math.pi, 0))
		quiet(bench, true)
		quiet(lowPoly("Lamp", 1, spot + toPark:Cross(Vector3.yAxis) * side * 6, 1.1, 0), true)
	end

	-- Hills: stepped green blocks all around the edge, a tree on some tops.
	local GREENS = { Color3.fromRGB(80, 180, 65), Color3.fromRGB(100, 195, 75), Color3.fromRGB(70, 160, 60) }
	for _, ring in { EDGE, EDGE + 70 } do -- two rows: the back row is bigger, so the horizon is all hills
		for t = -ring, ring, 44 do
			for _, base in { Vector3.new(t, 0, -ring), Vector3.new(t, 0, ring), Vector3.new(-ring, 0, t), Vector3.new(ring, 0, t) } do
				local w, y = r:NextNumber(46, 62) * (ring == EDGE and 1 or 1.5), 0
				for layer = 1, r:NextInteger(2, 4) do
					local h = r:NextNumber(8, 14) * (ring == EDGE and 1 or 1.6)
					local off = Vector3.new(r:NextNumber(-4, 4), 0, r:NextNumber(-4, 4))
					part({ Name = "Hill", Size = Vector3.new(w, h, w), CFrame = CFrame.new(base + off + Vector3.new(0, y + h / 2, 0)) * CFrame.Angles(0, math.rad(r:NextNumber(-10, 10)), 0),
						Material = Enum.Material.Plastic, Color = GREENS[(layer + math.floor(t / 44)) % 3 + 1], TopSurface = Enum.SurfaceType.Studs, CastShadow = layer == 1, Parent = outside })
					y += h
					w *= r:NextNumber(0.62, 0.75)
				end
				if ring == EDGE and r:NextNumber() < 0.45 then
					tree(base + Vector3.new(0, y, 0), outside, 0.9)
				end
			end
		end
	end
end

-- Block fountain from art/fountain (FountainBlocks is generated by build_fountain.py), 1 block = 1 stud,
-- with Roblox materials standing in for the Blender textures, splashes under the curtains, and a jet that
-- shoots up from the crown every few seconds.
local BLOCK = {
	StoneBrick = { Enum.Material.Brick, Color3.fromRGB(150, 150, 158) },
	Quartz = { Enum.Material.Brick, Color3.fromRGB(236, 233, 226) },
	Pillar = { Enum.Material.Marble, Color3.fromRGB(240, 240, 244) },
	Water = { Enum.Material.Glass, Color3.fromRGB(70, 160, 255), 0.35 },
	PoolWater = { Enum.Material.Glass, Color3.fromRGB(60, 140, 240), 0.3 },
	Grass = { Enum.Material.Grass, Color3.fromRGB(90, 190, 60) },
	Leaves = { Enum.Material.LeafyGrass, Color3.fromRGB(60, 140, 50) },
}

local function waterEmitter(parent: Instance, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
	e.LightEmission = 0.3
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function fountain(center: Vector3, parent: Instance)
	local data = require(game:GetService("ServerScriptService").Server.FountainBlocks)
	local model = Instance.new("Model")
	model.Name = "Fountain"
	local flowerMesh = ServerStorage.Scenery.Flower
	for _, b in data.blocks do
		local look = BLOCK[b[1]]
		local n = b[5]
		part({ Name = b[1], Size = Vector3.new(n, 1, 1), Position = center + Vector3.new(b[2] + n / 2, b[3] + 0.5, b[4] + 0.5),
			Material = look[1], Color = look[2], Transparency = look[3] or 0, CanCollide = look[3] == nil, Parent = model })
	end
	for _, p in data.plants do
		local at = center + Vector3.new(p[1] + 0.5, p[2], p[3] + 0.5)
		if p[4] == "Lily" then
			part({ Name = "Lily", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1.4, 1.4), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)),
				Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(70, 160, 60), CanCollide = false, Parent = model })
		elseif p[4] == "TallGrass" then
			part({ Name = "TallGrass", Size = Vector3.new(0.15, 0.9, 0.15), Position = at + Vector3.new(0, 0.45, 0), Material = Enum.Material.Grass,
				Color = Color3.fromRGB(70, 170, 50), CanCollide = false, CastShadow = false, Parent = model })
		else -- Creator Store flower mesh (src/scenery/Flower.rbxm), about 1.2 studs tall
			local f = flowerMesh:Clone()
			f.Size *= 0.45
			f.CFrame = CFrame.new(at + Vector3.new(0, f.Size.Y / 2, 0)) * CFrame.Angles(0, (p[1] * 7 + p[3] * 13) % 6.28, 0)
			f.Parent = model
		end
	end
	-- Splash and spray where each curtain lands in the pool.
	for _, o in { Vector3.new(6.5, 0, 0), Vector3.new(-6.5, 0, 0), Vector3.new(0, 0, 6.5), Vector3.new(0, 0, -6.5) } do
		local a = part({ Name = "Splash", Size = Vector3.new(2, 0.2, 2), Position = center + o + Vector3.new(0, 2.2, 0), Transparency = 1, CanCollide = false, Parent = model })
		waterEmitter(a, { Rate = 25, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(4, 7), SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, -25, 0), Size = NumberSequence.new(0.6, 1.4), Transparency = NumberSequence.new(0.3, 1) })
	end
	-- Jet: off, then a burst high into the air that rains back down, on a loop.
	local top = part({ Name = "Jet", Size = Vector3.new(1, 0.2, 1), Position = center + Vector3.new(0, 34, 0), Transparency = 1, CanCollide = false, Parent = model })
	local jet = waterEmitter(top, { Enabled = false, Rate = 70, Lifetime = NumberRange.new(1.4, 1.8), Speed = NumberRange.new(28, 34), SpreadAngle = Vector2.new(6, 6),
		Acceleration = Vector3.new(0, -40, 0), Size = NumberSequence.new(0.5, 1.1), Transparency = NumberSequence.new(0.1, 0.9) })
	task.spawn(function()
		while jet.Parent do
			task.wait(4)
			jet.Enabled = true
			task.wait(1.5)
			jet.Enabled = false
		end
	end)
	model.Parent = parent
end

function Map.build()
	-- An Edit-mode preview (built from the command bar to look at the map) is replaced, never doubled.
	local old = workspace:FindFirstChild("GhostMap")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "GhostMap"
	local half = ROOM / 2

	part({ Name = "Grass", Size = Vector3.new(ROOM + 1000, 1, ROOM + 1000), Position = Vector3.new(0, -0.4, 0),
		Material = Enum.Material.Plastic, Color = Color3.fromRGB(90, 200, 70), TopSurface = Enum.SurfaceType.Studs, Parent = folder }) -- blocky toy-brick look
	-- A default Baseplate (top y=0) only 0.1 under the grass flickers through it at a distance, so sink it 2 studs.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Position = Vector3.new(baseplate.Position.X, -baseplate.Size.Y / 2 - 2, baseplate.Position.Z)
	end
	-- The place's own default SpawnLocation (center, with its decal) would compete with our entrance spawn.
	for _, c in workspace:GetChildren() do
		if c:IsA("SpawnLocation") then
			c:Destroy()
		end
	end
	local yardCenter = Vector3.new(0, 0, half + 1 + YARD_D / 2) -- courtyard starts at the hedge's outer face
	local entrance = Vector3.new(0, 0, half + 26) -- spawn in the courtyard, a short walk from the gate

	-- Paths: entrance to the center, center to each corner group, then group center to each of its tables.
	local function path(a, b)
		part({ Name = "Path", Size = Vector3.new(4, 0.2, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.2, 0), b + Vector3.new(0, 0.2, 0)),
			Material = Enum.Material.Plastic, Color = Color3.fromRGB(225, 225, 230), TopSurface = Enum.SurfaceType.Studs, CanCollide = false, Parent = folder })
	end
	-- Round paved plaza where paths meet; it sits above them so their overlapping ends can't flicker.
	local function plaza(center, size)
		part({ Name = "Plaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, size, size),
			CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Material = Enum.Material.Plastic, Color = Color3.fromRGB(240, 235, 220), CanCollide = false, Parent = folder })
	end
	path(entrance, Vector3.zero)
	plaza(Vector3.zero, 36) -- a walkway around the fountain
	fountain(Vector3.zero, folder)
	for _, corner in CORNERS do
		path(Vector3.zero, corner)
		plaza(corner, 7)
		for _, t in GROUP do
			path(corner, corner + t[1])
		end
	end
	-- Hedges keep players in the play area; the south one has a gap for the gate. Its halves stop at the arch
	-- pillars' outer sides (x = +-17: 2-stud blocks out to cell 8) instead of running through them, where the
	-- grass showed through the pillar faces.
	local pillarOut = 17
	local side = half - pillarOut -- length of each half of the south hedge
	for _, w in { { -(half + pillarOut) / 2, half, side, 2 }, { (half + pillarOut) / 2, half, side, 2 }, { 0, -half, ROOM, 2 }, { half, 0, 2, ROOM }, { -half, 0, 2, ROOM } } do
		part({ Name = "Hedge", Size = Vector3.new(w[3], 5, w[4]), Position = Vector3.new(w[1], 2.5, w[2]),
			Material = Enum.Material.Grass, Color = Color3.fromRGB(50, 130, 50), Parent = folder })
	end
	ghostArch(half, folder)

	-- Entrance courtyard: paved floor with a darker border (two heights, so no flicker), wooden fence on the
	-- three outer sides; the hedge and gate close the fourth.
	part({ Name = "YardBorder", Size = Vector3.new(YARD_W + 4, 0.4, YARD_D + 2), Position = yardCenter + Vector3.new(0, 0.25, 1),
		Material = Enum.Material.Plastic, Color = Color3.fromRGB(175, 175, 190), TopSurface = Enum.SurfaceType.Studs, Parent = folder })
	part({ Name = "YardFloor", Size = Vector3.new(YARD_W, 0.4, YARD_D), Position = yardCenter + Vector3.new(0, 0.3, 0),
		Material = Enum.Material.Plastic, Color = Color3.fromRGB(235, 235, 242), TopSurface = Enum.SurfaceType.Studs, Parent = folder })
	local wood = Color3.fromRGB(130, 85, 50)
	local x0, x1, z0, z1 = -YARD_W / 2 - 1, YARD_W / 2 + 1, half + 1, half + 2 + YARD_D
	local function fence(a, b)
		local len = (b - a).Magnitude
		for i = 0, math.floor(len / 6) do
			local pos = a + (b - a).Unit * math.min(i * 6, len)
			part({ Name = "FencePost", Size = Vector3.new(0.8, 3.4, 0.8), Position = pos + Vector3.new(0, 1.7, 0),
				Material = Enum.Material.Wood, Color = wood, Parent = folder })
		end
		for _, y in { 1.2, 2.6 } do
			part({ Name = "FenceRail", Size = Vector3.new(0.4, 0.4, len), CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0)),
				Material = Enum.Material.Wood, Color = wood, Parent = folder })
		end
	end
	fence(Vector3.new(x0, 0, z0), Vector3.new(x0, 0, z1))
	fence(Vector3.new(x1, 0, z0), Vector3.new(x1, 0, z1))
	fence(Vector3.new(x0, 0, z1), Vector3.new(x1, 0, z1))

	local floorY = Vector3.new(0, 0.5, 0) -- courtyard floor top
	-- Shop stall on the left of the courtyard, counter facing the path. Press E at it to open the shop.
	local stall = Vector3.new(-17, 0, half + 18) + floorY
	local stallWood, stallRoof = Color3.fromRGB(150, 95, 55), Color3.fromRGB(150, 90, 230)
	local counter = part({ Name = "ShopCounter", Size = Vector3.new(3, 3, 9), Position = stall + Vector3.new(2, 1.5, 0),
		Material = Enum.Material.Wood, Color = stallWood, Parent = folder })
	for _, o in { Vector3.new(3.2, 0, -4.2), Vector3.new(3.2, 0, 4.2), Vector3.new(-3.2, 0, -4.2), Vector3.new(-3.2, 0, 4.2) } do
		part({ Name = "ShopPost", Size = Vector3.new(0.7, 8, 0.7), Position = stall + o + Vector3.new(0, 4, 0), Material = Enum.Material.Wood, Color = stallWood, Parent = folder })
	end
	part({ Name = "ShopRoof", Size = Vector3.new(9, 0.8, 11), Position = stall + Vector3.new(0, 8.4, 0), Material = Enum.Material.SmoothPlastic, Color = stallRoof, Parent = folder })
	part({ Name = "ShopRoofTrim", Size = Vector3.new(9.6, 0.4, 11.6), Position = stall + Vector3.new(0, 8, 0), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 238, 210), Parent = folder })
	local shopSign = part({ Name = "ShopSign", Size = Vector3.new(0.5, 2.4, 8), Position = stall + Vector3.new(4.3, 10, 0), Material = Enum.Material.Wood, Color = PLUM, Parent = folder })
	local signGui = Instance.new("SurfaceGui")
	signGui.Face = Enum.NormalId.Right -- +X, toward the path
	signGui.PixelsPerStud = 40
	signGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	signGui.Parent = shopSign
	label(signGui, "Title", "🛒 SHOP", 0.08, 0.84, 200).TextColor3 = Color3.fromRGB(255, 212, 95)
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.Name = "ShopPrompt" -- ShopUI opens the shop when this is triggered
	shopPrompt.ActionText = "Open Shop"
	shopPrompt.ObjectText = "Shop"
	shopPrompt.KeyboardKeyCode = Enum.KeyCode.E
	shopPrompt.HoldDuration = 0
	shopPrompt.MaxActivationDistance = 10
	shopPrompt.RequiresLineOfSight = false
	shopPrompt.Parent = counter

	-- Courtyard: flower borders along the side fences with a lamp at each end, flower bushes in the front
	-- corners and beside the arch, trees in the back corners; trees, rocks and bushes on the grass around it.
	for _, x in { -YARD_W / 2 + 2, YARD_W / 2 - 2 } do
		flowerBorder(Vector3.new(x, 0, half + 12) + floorY, Vector3.new(x, 0, half + 40) + floorY, folder)
		for _, z in { half + 9, half + 43 } do
			local lamp = lowPoly("Lamp", 1, Vector3.new(x, 0, z) + floorY, 1, x < 0 and math.pi / 2 or -math.pi / 2)
			lamp.Parent = folder
		end
		bush(Vector3.new(x * 0.93, 0, half + 4) + floorY, folder)
		tree(Vector3.new(x * 0.85, 0, z1 - 5) + floorY, folder)
	end
	for _, x in { -14, 14 } do
		bush(Vector3.new(x, 0, z1 - 2.5) + floorY, folder)
		flowerBorder(Vector3.new(x - 4, 0, z1 - 2) + floorY, Vector3.new(x + 4, 0, z1 - 2) + floorY, folder)
	end
	for _, p in { Vector3.new(-44, 0, half + 22), Vector3.new(46, 0, half + 26), Vector3.new(-46, 0, half + 44), Vector3.new(40, 0, half + 52),
		Vector3.new(-18, 0, half + 64), Vector3.new(22, 0, half + 68), Vector3.new(-60, 0, half + 30), Vector3.new(62, 0, half + 40) } do
		tree(p, folder)
	end
	for k, p in { Vector3.new(-37, 0, half + 30), Vector3.new(38, 0, half + 8), Vector3.new(-6, 0, half + 58), Vector3.new(34, 0, half + 60),
		Vector3.new(-52, 0, half + 58) } do
		lowPoly("Rock", k, p - Vector3.new(0, 0.3, 0), rng:NextNumber(0.9, 1.4), rng:NextNumber(0, 6.28)).Parent = folder
	end
	for _, p in { Vector3.new(-36, 0, half + 50), Vector3.new(37, 0, half + 34), Vector3.new(8, 0, half + 62) } do
		bush(p, folder)
	end

	treeCount = 0
	-- Trees: a ring outside the hedges, one in each inside corner, and one between each pair of table groups.
	for x = -half - 8, half + 8, 16 do
		tree(Vector3.new(x, 0, -half - 8), folder)
		if math.abs(x) > YARD_W / 2 + 4 then -- keep the courtyard clear
			tree(Vector3.new(x, 0, half + 8), folder)
		end
	end
	for z = -half + 8, half - 8, 16 do
		tree(Vector3.new(-half - 8, 0, z), folder)
		tree(Vector3.new(half + 8, 0, z), folder)
	end
	for _, c in { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) } do
		tree(c * (half - 6), folder)
	end
	for _, p in { Vector3.new(0, 0, -40), Vector3.new(-40, 0, 0), Vector3.new(40, 0, 0) } do -- none at +Z: the entrance path runs there
		tree(p, folder)
	end
	-- Flower bushes: a row inside each hedge (gap at the gate), and three around the center plaza.
	for t = -half + 14, half - 14, 16 do
		bush(Vector3.new(t, 0, -half + 5.5), folder)
		if math.abs(t) > GATE / 2 + 2 then
			bush(Vector3.new(t, 0, half - 5.5), folder)
		end
		bush(Vector3.new(-half + 5.5, 0, t), folder)
		bush(Vector3.new(half - 5.5, 0, t), folder)
	end
	for _, p in { Vector3.new(21, 0, 0), Vector3.new(-21, 0, 0), Vector3.new(0, 0, -21) } do -- just outside the fountain walkway
		bush(p, folder)
	end
	-- Flower beds along the inside of the hedges.
	for i = 0, 29 do
		local t = -half + 4 + i * (ROOM - 8) / 29
		local color = GROUP[i % 4 + 1][3]
		flower(Vector3.new(t, 0, -half + 2.5), color, folder)
		if math.abs(t) > GATE / 2 then
			flower(Vector3.new(t, 0, half - 2.5), color, folder)
		end
		flower(Vector3.new(-half + 2.5, 0, t), color, folder)
		flower(Vector3.new(half - 2.5, 0, t), color, folder)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = entrance + Vector3.new(0, 0.1, 0) -- default orientation faces -Z: into the park
	spawn.Material = Enum.Material.Plastic
	spawn.Color = Color3.fromRGB(170, 120, 240) -- purple like the arch, so it stands out on the pale floor
	spawn.Duration = 0
	spawn.Parent = folder

	surroundings(folder, half)

	local tables = {}
	for _, corner in CORNERS do
		for _, t in GROUP do
			local id = #tables + 1
			tables[id] = buildTable(id, corner + t[1], t[2], t[3], folder)
		end
	end

	Lighting.ClockTime = 14
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(120, 120, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = 0.3
	atmo.Haze = 1 -- soft blue distance, so the far hills fade instead of ending sharply
	atmo.Color = Color3.fromRGB(200, 225, 255)
	atmo.Decay = Color3.fromRGB(120, 160, 210)
	atmo.Parent = Lighting

	-- Nothing in the game listens for touches, so only seats (sitting) and the spawn keep them; small props cast no
	-- shadow. Together that saves physics and shadow work on a few thousand parts, which phones feel most.
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and not d:IsA("Seat") and not d:IsA("SpawnLocation") then
			d.CanTouch = false
			if d.Size.X < 2.5 and d.Size.Y < 2.5 and d.Size.Z < 2.5 then
				d.CastShadow = false
			end
		end
	end
	folder.Parent = workspace
	return tables
end

return Map
