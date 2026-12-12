-- Every player's pet (bought in the shop, the "Pet" attribute) trots after them: it waits until they walk off, turns,
-- then walks (or hops, waddles, scoots, flies) and runs to catch up; while they stand still it potters about nearby,
-- watches them, blinks, looks around, waves and does its own special move. It cheers when its player wins and naps
-- when they stay put. Built and moved on this client only, so nothing goes over the network. The moves are the
-- ones in art/pets/moves.json (same curves as the Blender film), the models come from Pets.server.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local MOVES = PetData.moves
local models = ReplicatedStorage:WaitForChild("Pets", math.huge) -- the server takes a few seconds to load all 20

local HIDE = 0.16 -- how far the unused eyes (open or shut) sit inside the head: art/pets/kit.py
local CLOSED = { fox = true } -- eyes shut by default; a blink opens them
local FADE = 0.2 -- seconds to blend one move into the next
local NEAR = 120 -- pets farther than this from the camera still follow but stop moving their bones
local NAP = 30 -- seconds of the player standing still before their pet lies down
local FLY_BASE = { look = true, wave = true, happy = true } -- shared gestures a flyer does while hovering
local GESTURES = { "look", "look", "wave", "special", "special" }

local folder = Instance.new("Folder")
folder.Name = "Pets"
folder.Parent = workspace
local pets = {} -- [Player] = pet state
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude

local function track(keys, t)
	if t <= keys[1] then
		return keys[2]
	end
	for i = 3, #keys, 2 do
		if t < keys[i] then
			local a, b = keys[i - 2], keys[i]
			local k = (1 - math.cos(math.pi * (t - a) / (b - a))) / 2
			return keys[i - 1] + (keys[i + 1] - keys[i - 1]) * k
		end
	end
	return keys[#keys]
end

-- Adds w times a clip's channels at t seconds into out. "ear*" moves both sides, mirrored.
local function add(name, t, out, w)
	local clip = MOVES.clips[name]
	t = if clip.loop then t % clip.len else math.min(t, clip.len)
	for key, keys in clip.tracks do
		local v = track(keys, t) * w
		if string.find(key, "*", 1, true) then
			local channel = string.match(key, "%.(%a+)$")
			local flip = if channel == "x" or channel == "ry" or channel == "rz" then -1 else 1
			local l, r = (string.gsub(key, "%*", "L")), (string.gsub(key, "%*", "R"))
			out[l] = (out[l] or 0) + v
			out[r] = (out[r] or 0) + v * flip
		else
			out[key] = (out[key] or 0) + v
		end
	end
end

local function addMove(pet, name, t, out, w)
	if pet.flyer and FLY_BASE[name] then
		add("hover", pet.clock, out, w)
	end
	add(if name == "special" then pet.special else name, t, out, w)
end

local function apply(pet, p)
	if not pet.bones.head then -- head and body are one block
		for _, c in { "rx", "ry", "rz" } do
			p["body." .. c] = (p["body." .. c] or 0) + 0.6 * (p["head." .. c] or 0)
		end
	end
	local shut = (p["shut.v"] or 0) * (if pet.closed then -HIDE else HIDE)
	for name, bone in pet.bones do
		local x, y, z = p[name .. ".x"] or 0, p[name .. ".y"] or 0, p[name .. ".z"] or 0
		local kind = string.sub(name, 1, 3)
		if kind == "eye" then
			x, y, z = x + (p["look.x"] or 0), y + (p["look.y"] or 0), z - shut
		elseif kind == "shu" then
			z += shut
		end
		bone.Transform = CFrame.new(x, y, z)
			* CFrame.fromOrientation(math.rad(p[name .. ".rx"] or 0), math.rad(p[name .. ".ry"] or 0), math.rad(p[name .. ".rz"] or 0))
	end
end

local function play(pet, name)
	if pet.clip ~= name then
		pet.prev, pet.prevT, pet.fade = pet.clip, pet.t, 0
		pet.clip, pet.t = name, 0
	end
end

local function remove(player)
	local pet = pets[player]
	if pet then
		pet.model:Destroy()
		pets[player] = nil
	end
end

local newPet
local function make(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local kind = player:GetAttribute("Pet") -- set by the server when they buy or put one on
	if not root or not MOVES.pets[kind] then
		remove(player) -- no pet, or took it off
		return
	end
	local template = models:WaitForChild(kind, 30)
	if not template or player.Character ~= char or player:GetAttribute("Pet") ~= kind then
		return
	end
	remove(player) -- after the wait, so two overlapping calls still leave one pet
	local look = root.CFrame.LookVector
	local pet = newPet(kind, template, (root.CFrame * CFrame.new(2.5, -2.5, 3)).Position, math.atan2(-look.X, -look.Z))
	if not pet then return end
 pet.side = if player.UserId % 2 == 0 then 1 else -1 -- which side of the player it likes
	pet.wins = player:GetAttribute("Wins")
	pets[player] = pet
end

-- A pet model of `kind` standing at pos facing yaw, with its move state.
function newPet(kind, template, pos, yaw)
	local untilTime=os.clock()+8
 while not (template:FindFirstChild("root",true) and template:FindFirstChild("eyeL",true) and template:FindFirstChild("eyeR",true)) and os.clock()<untilTime do task.wait(.1) end
 local model = template:Clone()
	model.Parent = folder
	local bones = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	-- The importer turns the model any which way: find its front from the eyes, so the pet can be placed by its feet.
	if not (bones.root and bones.eyeL and bones.eyeR) then model:Destroy() return nil end
 local feet = bones.root.WorldPosition
	local front = (bones.eyeL.WorldPosition:Lerp(bones.eyeR.WorldPosition, 0.5) - feet) * Vector3.new(1, 0, 1)
	local style, special = MOVES.pets[kind][1], MOVES.pets[kind][2]
	return {
		model = model,
		bones = bones,
		offset = CFrame.lookAt(feet, feet + front):Inverse() * model:GetPivot(),
		rest = MOVES.styles[style][1],
		move = MOVES.styles[style][2],
		runs = style == "walk", -- four-legged walkers break into a run; the others just hop or flap faster
		flyer = style == "fly",
		special = special,
		closed = CLOSED[kind],
		side = 1,
		pos = pos,
		yaw = yaw,
		speed = 0,
		headYaw = 0,
		clip = MOVES.styles[style][1],
		t = 0,
		clock = 0,
		fade = 1,
		still = 0,
		nextGesture = math.random(4, 9),
		nextWander = math.random(6, 12),
		nextBlink = math.random() * 4,
	}
end

local FLAT = Vector3.new(1, 0, 1)
local TROT, RUN = 11, 22 -- studs a second; the player walks at 16
local LEASH = 7 -- the player can get this far from the pet's spot before it gets up and follows

-- The angle from the pet's facing to `dir`, -pi..pi, positive to its left.
local function angleTo(pet, dir)
	return (math.atan2(-dir.X, -dir.Z) - pet.yaw + math.pi) % (2 * math.pi) - math.pi
end

local step
local function update(player, pet, dt, cam)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	local still = root.AssemblyLinearVelocity.Magnitude < 1
	pet.still = if still then pet.still + dt else 0
	local toPlayer = (root.Position - pet.pos) * FLAT
	if toPlayer.Magnitude > 60 then -- teleported or respawned: appear beside them
		pet.pos, pet.goal, pet.speed = root.Position + root.CFrame.RightVector * 2.5 * pet.side, nil, 0
		toPlayer = (root.Position - pet.pos) * FLAT
	end

	-- Where to go: a spot near the player, behind them on its favourite side. It keeps that spot until the player
	-- walks off (so it doesn't copy every step), and while they stand around it now and then trots somewhere nearby.
	local leashed = pet.goal and ((pet.goal - root.Position) * FLAT).Magnitude > (if still then 5 else LEASH) -- once they stop, close up
	if not pet.goal or leashed or (still and pet.clock > pet.nextWander and pet.clip == pet.rest) then
		local back = -root.CFrame.LookVector * FLAT
		back = if back.Magnitude > 0.1 then back.Unit else Vector3.zAxis
		local turn = math.rad(35 * pet.side + math.random(-55, 55))
		pet.goal = root.Position + CFrame.Angles(0, turn, 0):VectorToWorldSpace(back) * (2.8 + math.random() * 2)
		pet.nextWander = pet.clock + 7 + math.random() * 9
	end
	local wins = player:GetAttribute("Wins")
	if pet.wins and wins and wins > pet.wins then
		pet.cheer = true
	end
	pet.wins = wins
	step(pet, dt, cam, root.Position)
end

-- Walks a pet toward pet.goal and animates it. focus: where it keeps an eye while resting (its player), or nil.
function step(pet, dt, cam, focus)
	-- Walk there: turn first, speed up and slow down gently, run when it has fallen far behind.
	local to = (pet.goal - pet.pos) * FLAT
	local far = to.Magnitude
	local want = if far < 0.3 then 0 else math.min(if far > 12 then RUN else TROT, far * 2.5)
	if far > 0.05 then
		local a = angleTo(pet, to)
		pet.yaw += math.clamp(a, -7 * dt, 7 * dt)
		want *= math.max(0, math.cos(a)) -- facing away: turn on the spot before setting off
	end
	pet.speed += math.clamp(want - pet.speed, -30 * dt, 20 * dt)
	if pet.speed > 0.05 and far > 0.05 then
		pet.pos += to.Unit * math.min(pet.speed * dt, far)
	end
	local moving = pet.speed > 1
	local toPlayer = if focus then (focus - pet.pos) * FLAT else Vector3.zero
	if not moving and toPlayer.Magnitude > 0.5 then -- resting: turn to the player only when they're well off to one side
		local a = angleTo(pet, toPlayer)
		if math.abs(a) > math.rad(70) or pet.facingPlayer then
			pet.facingPlayer = math.abs(a) > math.rad(8)
			pet.yaw += math.clamp(a, -3 * dt, 3 * dt)
		end
	end
	local hit = workspace:Raycast(pet.pos + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), ray)
	pet.pos = Vector3.new(pet.pos.X, if hit then hit.Position.Y else pet.pos.Y, pet.pos.Z)
	pet.model:PivotTo(CFrame.new(pet.pos) * CFrame.Angles(0, pet.yaw, 0) * pet.offset)

	-- Pick the move.
	local clip = MOVES.clips[pet.clip] or MOVES.clips[pet.special]
	local busy = not clip.loop and pet.t < clip.len
	if moving then
		play(pet, if pet.runs and pet.speed > 15 then "run" else pet.move)
		pet.nextGesture = math.max(pet.nextGesture, pet.clock + 2) -- settle a moment before showing off
	elseif pet.cheer then
		pet.cheer = false
		play(pet, "happy")
	elseif not busy then
		if pet.still > NAP and not pet.flyer then
			play(pet, "sleep")
		elseif pet.clock > pet.nextGesture then
			pet.nextGesture = pet.clock + math.random(6, 12)
			play(pet, GESTURES[math.random(#GESTURES)])
		else
			play(pet, pet.rest)
		end
	end
	local rate = if not moving then 1 elseif pet.clip == "run" then math.clamp(pet.speed / 20, 0.8, 1.3) else math.clamp(pet.speed / 8, 0.6, 1.6)
	pet.t += dt * rate
	pet.prevT = (pet.prevT or 0) + dt
	pet.clock += dt
	pet.fade = math.min(1, pet.fade + dt / FADE)
	-- While resting it keeps an eye on its player by turning its head (up to 40 degrees).
	local headWant = if focus and pet.clip == pet.rest and not moving then math.clamp(angleTo(pet, toPlayer), -0.7, 0.7) else 0
	pet.headYaw += (headWant - pet.headYaw) * (1 - math.exp(-dt * 4))

	-- Bones: only for pets the camera is near.
	if (pet.pos - cam).Magnitude > (pet.near or NEAR) then
		return
	end
	local p = {}
	addMove(pet, pet.clip, pet.t, p, pet.fade)
	if pet.fade < 1 and pet.prev then
		addMove(pet, pet.prev, pet.prevT, p, 1 - pet.fade)
	end
	p["head.ry"] = (p["head.ry"] or 0) + math.deg(pet.headYaw)
	if p["shut.v"] == nil and pet.clock > pet.nextBlink then -- blink, unless the move is using the eyes
		p["shut.v"] = 1
		if pet.clock > pet.nextBlink + 0.13 then
			pet.nextBlink = pet.clock + 2.5 + math.random() * 3.5
		end
	end
	apply(pet, p)
end

-- ---------- Wild pets: 2-3 of every kind roam the park and the grass around it, belonging to nobody ----------
-- Each client places its own, so they cost no network. They wander between nearby open spots on the grass and paths.
local wild = {}
local PARK = 100 -- the park is 150 across (hedges at 75); wild pets also roam the grass outside, up to here
local GROUND = { Grass = true, Path = true, Plaza = true } -- bare floor; anything else (tables, trees, fountain) is in the way
local spotRay = RaycastParams.new()
spotRay.FilterType = Enum.RaycastFilterType.Exclude
spotRay.FilterDescendantsInstances = { folder }

-- A random open spot on the floor: anywhere within PARK, or within `radius` of `from` with nothing in the way
-- (so a pet never walks through a hedge: ones outside stay outside).
local function openSpot(from: Vector3?, radius: number?): Vector3?
	for _ = 1, 8 do
		local p = if from then from + Vector3.new(math.random() * 2 - 1, 0, math.random() * 2 - 1) * radius
			else Vector3.new(math.random(-PARK, PARK), 0, math.random(-PARK, PARK))
		if math.abs(p.X) < PARK and math.abs(p.Z) < PARK and (p * FLAT).Magnitude > 20 then -- clear of the fountain
			local hit = workspace:Raycast(Vector3.new(p.X, 40, p.Z), Vector3.new(0, -60, 0), spotRay)
			local blocked = from and workspace:Raycast(from + Vector3.new(0, 1.5, 0), (hit and hit.Position or p) - from, spotRay)
			if hit and GROUND[hit.Instance.Name] and not blocked then
				return hit.Position
			end
		end
	end
	return nil
end

task.spawn(function()
	workspace:WaitForChild("RiddlePark", math.huge) -- the server builds the park
	while not openSpot() do -- the folder arrives before its ground parts do
		task.wait(1)
	end
	for kind in MOVES.pets do
		local template = models:WaitForChild(kind, 60)
		for _ = 1, if template then (table.find(PetData.order,kind)<=4 and 1 or 0) else 0 do
			-- Spread out: of a few open spots, take the one farthest from the pets already placed.
			local at, room = nil, -1
			for _ = 1, 8 do
				local spot = openSpot()
				local nearest = math.huge
				for _, other in wild do
					nearest = math.min(nearest, ((other.pos - (spot or other.pos)) * FLAT).Magnitude)
				end
				if spot and nearest > room then
					at, room = spot, nearest
				end
			end
			if at then
				local pet = newPet(kind, template, at, math.random() * 2 * math.pi)
				if not pet then continue end
                pet.goal = at
				pet.near = 60 -- about 50 of them: only the ones close by move their bones
				table.insert(wild, pet)
			end
		end
	end
end)

RunService.PreRender:Connect(function(dt)
	local skip = { folder }
	for player in pets do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	ray.FilterDescendantsInstances = skip
	local cam = workspace.CurrentCamera.CFrame.Position
	for player, pet in pets do
		if pet.model.Parent then
			update(player, pet, math.min(dt, 0.1), cam)
		end
	end
	for _, pet in wild do
		pet.still = if pet.speed > 1 then 0 else pet.still + dt
		if pet.clock > pet.nextWander and pet.speed < 1 then
			pet.goal = openSpot(pet.pos, 16) or pet.goal
			pet.nextWander = pet.clock + 4 + math.random() * 8
		end
		step(pet, math.min(dt, 0.1), cam, nil)
	end
end)

local function watch(player)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 10)
		make(player)
	end)
	player.CharacterRemoving:Connect(function()
		remove(player)
	end)
	player:GetAttributeChangedSignal("Pet"):Connect(function()
		make(player)
	end)
	if player.Character then
		make(player)
	end
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(remove)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end

