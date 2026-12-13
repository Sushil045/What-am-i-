-- Client-only scenery motion: trees sway in the wind and drop falling leaves near the camera.
-- Runs locally so no movement is sent over the network. Kept cheap for low-end phones:
-- only trees near the camera move, sway updates 20 times a second, and low graphics quality
-- turns sway off and drops fewer leaves.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local ok, reduced = pcall(function()
	return GuiService.ReducedMotionEnabled
end)
if ok and reduced then
	return -- respect the player's Reduced Motion setting: keep trees still, no falling leaves
end

-- Graphics quality 1-3 (set by the player) counts as a low-end device. "Automatic" counts as normal.
local quality = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
local lowEnd = quality >= 1 and quality <= 3

-- Leaves are pooled, anchored, non-colliding and moved in one BulkMoveTo, so even 80 cost very little.
local MAX_LEAVES = lowEnd and 24 or 80
local SPAWN_EVERY = lowEnd and 0.15 or 0.04
local SWAY = not lowEnd
local SWAY_EVERY = 1 / 20 -- the sway is slow, so 20 updates a second look smooth
local NEAR_RANGE = 110 -- only trees this close to the camera sway and drop leaves
local NEAR_EVERY = 0.5 -- how often the near-tree list is rebuilt

local trees = {} -- [model] = { pivot, canopy, phase, color, leaves = { {part, offset} } }

-- The whole tree leans a little around its base (the model pivot is at the bottom center).
local function addTree(model)
	local pivot = model:GetPivot()
	local _, size = model:GetBoundingBox()
	local leaves = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(leaves, { p, pivot:ToObjectSpace(p.CFrame) })
		end
	end
	trees[model] = {
		pivot = pivot,
		canopy = pivot.Position + Vector3.new(0, size.Y * 0.65, 0),
		phase = pivot.X * 0.37 + pivot.Z * 0.11,
		color = model:GetAttribute("LeafColor") or Color3.fromRGB(110, 190, 70),
		leaves = leaves,
	}
end

CollectionService:GetInstanceAddedSignal("SwayTree"):Connect(addTree)
CollectionService:GetInstanceRemovedSignal("SwayTree"):Connect(function(model)
	trees[model] = nil
end)
for _, model in CollectionService:GetTagged("SwayTree") do
	task.spawn(addTree, model)
end

-- Falling leaf pool: small thin parts reused forever.
local folder = Instance.new("Folder")
folder.Name = "FallingLeaves"
folder.Parent = workspace
local pool = {}
for i = 1, MAX_LEAVES do
	local p = Instance.new("Part")
	p.Name = "FallingLeaf"
	p.Size = Vector3.new(0.8, 0.05, 0.5)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 1
	p.Parent = folder
	pool[i] = { part = p, active = false }
end
local free = table.clone(pool) -- leaves not falling right now; spawning pops one, landing pushes it back

local near = {}
local function refreshNear()
	table.clear(near)
	local camPos = workspace.CurrentCamera.CFrame.Position
	for _, t in trees do
		if (t.pivot.Position - camPos).Magnitude < NEAR_RANGE then
			table.insert(near, t)
		end
	end
end

local player = game:GetService("Players").LocalPlayer
local function spawnLeaf()
	if player:GetAttribute("NoLeaves") then
		return -- turned off in Settings; leaves already falling land as usual
	end
	local leaf = #near > 0 and table.remove(free)
	if not leaf then
		return -- no trees nearby, or every leaf is already falling
	end
	local t = near[math.random(#near)]
	local a = math.random() * math.pi * 2
	local r = math.random() * 6
	leaf.active = true
	leaf.start = t.canopy + Vector3.new(math.cos(a) * r, math.random() * 2, math.sin(a) * r)
	leaf.age = 0
	leaf.seed = math.random() * 10
	leaf.part.Color = t.color
	leaf.part.Transparency = 0
end

local parts, cframes = {}, {}
local sinceSpawn, sinceSway, sinceNear = 0, SWAY_EVERY, NEAR_EVERY

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	table.clear(parts)
	table.clear(cframes)

	sinceNear += dt
	if sinceNear >= NEAR_EVERY then
		sinceNear = 0
		refreshNear()
	end

	-- Sway: lean each nearby tree about 1 degree around its base.
	sinceSway += dt
	if SWAY and sinceSway >= SWAY_EVERY then
		sinceSway = 0
		for _, t in near do
			local rot = t.pivot * CFrame.Angles(math.sin(now * 1.3 + t.phase) * 0.02, 0, math.cos(now * 0.9 + t.phase) * 0.015)
			for _, l in t.leaves do
				table.insert(parts, l[1])
				table.insert(cframes, rot * l[2])
			end
		end
	end

	-- Falling leaves: drift down in a gentle zig-zag while spinning, then go back to the pool.
	sinceSpawn += dt
	while sinceSpawn >= SPAWN_EVERY do -- catch up after a slow frame
		sinceSpawn -= SPAWN_EVERY
		spawnLeaf()
	end
	for _, leaf in pool do
		if leaf.active then
			leaf.age += dt
			local s, age = leaf.seed, leaf.age
			local pos = leaf.start + Vector3.new(math.sin(age * 2 + s) * 1.5 + age * 0.8, -age * 2.2, math.cos(age * 1.5 + s) * 1.5)
			if pos.Y < 0.3 then
				leaf.active = false
				leaf.part.Transparency = 1
				table.insert(free, leaf)
			else
				table.insert(parts, leaf.part)
				table.insert(cframes, CFrame.new(pos) * CFrame.Angles(age * 3 + s, age * 2, math.sin(age * 4 + s)))
			end
		end
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
