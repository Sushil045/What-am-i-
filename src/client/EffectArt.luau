-- Draws profile effects (shared/Effects): a name plate (a name in the effect's frame) for the overhead billboard, the
-- shop and the stats card, and particle VFX around the player. One RenderStepped twinkles every plate's stars.
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")
local Effects = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Effects"))

local okMotion, reducedMotion = pcall(function()
	return GuiService.ReducedMotionEnabled
end)
reducedMotion = okMotion and reducedMotion

local EffectArt = {}
local live = {} -- [plate] = its stars

local function make(class, props)
	local i = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			i[k] = v
		end
	end
	i.Parent = props.Parent
	return i
end

local function sequence(colors)
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(keys)
end

local STARS = { common = 2, uncommon = 2, rare = 3, epic = 4, legendary = 5, mythic = 6, divine = 7, celestial = 8 }
local FONT = Enum.Font.FredokaOne

-- The frame picture (1024 x 502 px) is cut into corner, filler, centre, filler, corner. Only the fillers change width, so a
-- plate fits any name without squashing its ornaments. CUTS are in px; widths below are in the picture's own units,
-- 2.5 to its height (VIEW, CENTRE and CORNER in art/effects/kit.py).
local CUTS = { 0, 199, 392, 632, 825, 1024 }
local LINE, PAD, MIN_FILL = 0.8, 0.45, 0.05 -- the name's height, the space beside it, the shortest filler

-- `name` in effect `id`'s frame, `height` px tall, and its width divided by its height. Nil for none/unknown.
function EffectArt.plate(id: string?, name: string, height: number): (Frame?, number)
	local e = id and Effects.byId[id]
	if not e then
		return nil, 1
	end
	local nameWidth = TextService:GetTextSize(name, 100, FONT, Vector2.new(1e5, 1e5)).X / 100 * LINE
	local fill = math.max(MIN_FILL, nameWidth / 2 + PAD - 1.2)
	local widths = { 0.99, fill, 1.2, fill, 0.99 }
	local total = 3.18 + fill * 2
	local root = make("Frame", { Size = UDim2.fromOffset(height * total / 2.5, height), BackgroundTransparency = 1, Name = "EffectPlate" })
	local x = 0
	for k, w in widths do
		local px = math.min(CUTS[k + 1] - CUTS[k], math.round(w * 502 / 2.5)) -- a short filler is cropped: squashing it draws lines
		make("ImageLabel", {
			Position = UDim2.fromScale(x / total, 0), Size = UDim2.fromScale(w / total, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			Image = e.frame, ImageRectOffset = Vector2.new(CUTS[k], 0), ImageRectSize = Vector2.new(px, 502), Parent = root,
		})
		x += w
	end
	make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale((nameWidth + 0.15) / total, LINE / 2.5),
		BackgroundTransparency = 1, Text = name, TextScaled = true, TextWrapped = false, Font = FONT, TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = Color3.fromRGB(25, 20, 40), TextStrokeTransparency = 0, ZIndex = 2, Parent = root,
	})
	local stars = {}
	for k = 1, STARS[e.tier] do
		stars[k] = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.26, 0.26), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1,
			Text = "✦", TextScaled = true, Font = FONT, TextColor3 = e.colors[1]:Lerp(Color3.new(1, 1, 1), 0.7), ZIndex = 3, Parent = root,
		})
	end
	EffectArt._twinkle(stars, 0)
	live[root] = stars
	root.Destroying:Connect(function()
		live[root] = nil
	end)
	return root, total / 2.5
end

-- Particle textures from the CC0 Brackeys VFX bundle (art/vfx/textures). Until one is uploaded its id is "" and one of
-- Roblox's own textures stands in (BUILT_IN, else a star), stretched into a sliver where SLIVER says so.
local TEX = {
	glow = "", ring = "", lightRing = "", rays = "", sigil = "", pentagram = "", flame = "", smoke = "", crackle = "",
	bolt = "", star = "", bigStar = "", glint = "", heart = "", pointy = "", streak = "", swirl = "",
}
local GLOW, RING, CIRCLE = "explosion01_implosion_main", "explosion01_shockwave_main", "forcefield_vortex_main"
local BUILT_IN = {
	glow = GLOW, flame = GLOW, bolt = GLOW, crackle = GLOW, streak = GLOW, ring = RING, lightRing = RING,
	sigil = CIRCLE, pentagram = CIRCLE, swirl = CIRCLE, smoke = "smoke_main",
}
local SLIVER = { bolt = 3, crackle = 3, streak = 2.5 }
local LIGHT = { epic = 0.5, legendary = 0.6, mythic = 0.7, divine = 0.8, celestial = 0.9 } -- PointLight brightness

local function nums(...)
	local p, keys = { ... }, {}
	for i = 1, #p, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(p[i], p[i + 1]))
	end
	return NumberSequence.new(keys)
end
local FADE = nums(0, 1, 0.2, 0.15, 0.7, 0.3, 1, 1) -- fade in, hold, fade out
local STEADY = nums(0, 1, 0.5, 0, 1, 1) -- with 2+ overlapping particles, one fades in as another fades out: no flicker
local UP = Vector3.new(0, 1, 0)

-- VFX layers. `at`: body (inside the torso, spreading out), feet (a point on the ground), above (over the head),
-- head (behind it). `flat` lays the texture on the ground/halo plane. Everything else is ParticleEmitter properties.
EffectArt.LAYERS = {
	ground = { at = "feet", flat = true, t = "glow", Size = NumberSequence.new(10), Transparency = STEADY, LockedToPart = true,
		Lifetime = NumberRange.new(2), Rate = 1 },
	aura = { at = "body", t = "glow", Size = NumberSequence.new(10), Transparency = nums(0, 1, 0.5, 0.3, 1, 1), LockedToPart = true,
		Lifetime = NumberRange.new(2), Rate = 1, Speed = NumberRange.new(0), ZOffset = -1.5 },
	petals = { at = "above", t = "glow", Size = nums(0, 0, 0.15, 0.75, 0.8, 0.75, 1, 0), Squash = NumberSequence.new(0.8), LightEmission = 0,
		Transparency = nums(0, 0, 0.8, 0, 1, 1), Lifetime = NumberRange.new(2, 3), Rate = 12, Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(80, 80), Drag = 1.5, Acceleration = UP * -2.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120) },
	snow = { at = "above", t = "glow", Size = nums(0, 0, 0.15, 0.45, 0.8, 0.45, 1, 0), Transparency = nums(0, 0, 0.8, 0, 1, 1),
		Lifetime = NumberRange.new(2, 3), Rate = 20, Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(85, 85), Drag = 1.5, Acceleration = UP * -2 },
	bubbles = { at = "body", t = "ring", Size = nums(0, 0, 0.2, 1, 0.9, 1.5, 1, 0), Transparency = nums(0, 0.1, 0.9, 0.1, 1, 1),
		Lifetime = NumberRange.new(1.5, 2.2), Rate = 8, Speed = NumberRange.new(0.8, 1.6), Acceleration = UP * 1.5, Drag = 1 },
	specks = { at = "body", t = "glow", Size = nums(0, 0, 0.3, 0.35, 1, 0), Transparency = nums(0, 0, 1, 0.3),
		Lifetime = NumberRange.new(1, 1.6), Rate = 22, Speed = NumberRange.new(1, 2.5), Acceleration = UP, Drag = 1 },
	orbs = { at = "body", t = "glow", Size = nums(0, 0, 0.5, 0.9, 1, 0), Lifetime = NumberRange.new(1.6, 2.4), Rate = 8,
		Speed = NumberRange.new(0.5, 1.2), Acceleration = UP * 1.2, Drag = 1 },
	stars = { at = "body", t = "star", Size = nums(0, 0, 0.5, 1.3, 1, 0), Lifetime = NumberRange.new(0.8, 1.2), Rate = 9,
		Speed = NumberRange.new(0.2, 0.6), Rotation = NumberRange.new(0, 45) },
	glints = { at = "body", t = "glint", Size = nums(0, 0, 0.5, 1.6, 1, 0), Lifetime = NumberRange.new(0.5, 0.7), Rate = 6,
		Speed = NumberRange.new(0, 0.3), RotSpeed = NumberRange.new(60, 120), LightEmission = 0.5 },
	embers = { at = "body", t = "glow", Size = nums(0, 0.5, 1, 0), Lifetime = NumberRange.new(1, 1.8), Rate = 14,
		Speed = NumberRange.new(1.5, 3), Acceleration = UP * 2, Drag = 1.5 },
	hearts = { at = "body", t = "heart", Size = nums(0, 0, 0.3, 1, 1, 0.5), Lifetime = NumberRange.new(1.4, 1.8), Rate = 6,
		Speed = NumberRange.new(1, 1.5), Acceleration = UP * 0.5, Drag = 1, Rotation = NumberRange.new(-20, 20) },
	starbits = { at = "body", t = "pointy", Size = nums(0, 1, 1, 0), Lifetime = NumberRange.new(1.2, 1.6), Rate = 7,
		Speed = NumberRange.new(1, 2), Drag = 1, RotSpeed = NumberRange.new(-120, 120) },
	smoke = { at = "body", t = "smoke", Size = nums(0, 1.5, 1, 4), Transparency = nums(0, 1, 0.3, 0.35, 1, 1),
		Lifetime = NumberRange.new(1.6, 2.2), Rate = 5, Speed = NumberRange.new(0.4, 1), Acceleration = UP * 0.6,
		RotSpeed = NumberRange.new(-30, 30) },
	bolts = { at = "body", t = "bolt", Size = NumberSequence.new(1.8), Transparency = nums(0, 0, 1, 0.6), Brightness = 2, LightEmission = 0.5,
		Lifetime = NumberRange.new(0.1, 0.18), Rate = 10, Speed = NumberRange.new(0), Rotation = NumberRange.new(-40, 40) },
	crackle = { at = "body", t = "crackle", Size = NumberSequence.new(2.6), Transparency = nums(0, 0.1, 1, 0.8), Brightness = 2, LightEmission = 0.5,
		Lifetime = NumberRange.new(0.15, 0.25), Rate = 7, Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360) },
	swirl = { at = "body", t = "swirl", Size = NumberSequence.new(7), Transparency = STEADY, LockedToPart = true,
		Lifetime = NumberRange.new(1.2), Rate = 3, Speed = NumberRange.new(0), RotSpeed = NumberRange.new(180), ZOffset = -1 },
	streaks = { at = "body", t = "streak", Size = nums(0, 1.2, 1, 0.5), Lifetime = NumberRange.new(0.4, 0.6), Rate = 12, LightEmission = 0.5,
		Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityParallel },
	fire = { at = "feet", t = "flame", Size = nums(0, 1.8, 0.4, 2.6, 1, 0), Lifetime = NumberRange.new(0.7, 1.1), Rate = 30, LightEmission = 0.5,
		Speed = NumberRange.new(4, 7), SpreadAngle = Vector2.new(35, 35), Acceleration = UP * 3 },
	ring = { at = "feet", flat = true, t = "lightRing", Size = nums(0, 2, 1, 12), Transparency = nums(0, 0, 1, 1),
		Lifetime = NumberRange.new(1.4), Rate = 2 },
	sigil = { at = "feet", flat = true, t = "sigil", Size = NumberSequence.new(10), Transparency = STEADY, LockedToPart = true,
		Lifetime = NumberRange.new(2), Rate = 3, RotSpeed = NumberRange.new(30) },
	pentagram = { at = "feet", flat = true, t = "pentagram", Size = NumberSequence.new(8), Transparency = STEADY, LockedToPart = true,
		Lifetime = NumberRange.new(2), Rate = 3, RotSpeed = NumberRange.new(-25) },
	halo = { at = "above", flat = true, t = "ring", Size = NumberSequence.new(3.5), Transparency = STEADY, LockedToPart = true,
		Lifetime = NumberRange.new(1), Rate = 8, LightEmission = 0.3 },
	rays = { at = "head", t = "rays", Size = NumberSequence.new(9), Transparency = nums(0, 1, 0.5, 0.1, 1, 1), LockedToPart = true,
		Lifetime = NumberRange.new(2), Rate = 1, RotSpeed = NumberRange.new(15), Speed = NumberRange.new(0), ZOffset = -2, LightEmission = 0.5 },
}

-- Builds effect `id`'s VFX on `char` (every instance is named "EffectVFX", to find and remove them later).
function EffectArt.vfx(id: string?, char: Model)
	local e = id and Effects.byId[id]
	local root, head = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Head")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (e and e.vfx and root and head) then
		return
	end
	local mounts = {}
	local function mount(at)
		if at == "body" then
			return root
		end
		if not mounts[at] then
			local a = Instance.new("Attachment")
			a.Name = "EffectVFX"
			if at == "feet" then
				a.Position = Vector3.new(0, -(root.Size.Y / 2 + (hum and hum.HipHeight or 2)) + 0.15, 0)
			elseif at == "above" then
				a.Position = Vector3.new(0, head.Size.Y / 2 + 0.6, 0)
			end
			a.Parent = at == "feet" and root or head
			mounts[at] = a
		end
		return mounts[at]
	end
	local color = sequence(e.colors)
	for _, name in e.vfx do
		local L = EffectArt.LAYERS[name]
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "EffectVFX"
		if TEX[L.t] ~= "" then
			pe.Texture = TEX[L.t]
		else
			pe.Texture = "rbxasset://textures/particles/" .. (BUILT_IN[L.t] or "sparkles_main") .. ".dds"
			pe.Squash = NumberSequence.new(SLIVER[L.t] or 0)
		end
		pe.Color = color
		pe.LightEmission = 0.15 -- mostly solid colour: pure light vanishes on the park's white floor
		pe.Transparency = FADE
		pe.SpreadAngle = Vector2.new(180, 180)
		if L.at == "body" then -- from inside the torso outwards
			pe.Shape = Enum.ParticleEmitterShape.Cylinder
			pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		end
		if L.flat then -- lies in the ground plane: moving straight up, drawn across its velocity
			pe.EmissionDirection = Enum.NormalId.Top
			pe.SpreadAngle = Vector2.zero
			pe.Speed = NumberRange.new(0.01)
			pe.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		end
		for k, v in L do
			if k ~= "at" and k ~= "t" and k ~= "flat" then
				pe[k] = v
			end
		end
		if reducedMotion then
			pe.RotSpeed = NumberRange.new(0)
		end
		pe.Parent = mount(L.at)
	end
	if LIGHT[e.tier] then
		make("PointLight", { Name = "EffectVFX", Color = e.colors[math.ceil((#e.colors + 1) / 2)], Brightness = LIGHT[e.tier], Range = 10, Parent = root })
	end
end

-- Stars pop in along the frame's top and bottom edges, fade out and reappear somewhere new.
function EffectArt._twinkle(stars, t)
	for k, st in stars do
		local ph = reducedMotion and k + 0.5 or (t * 0.7 + k / #stars)
		local cycle, f = math.floor(ph), ph % 1
		st.Position = UDim2.fromScale(0.08 + 0.84 * ((cycle * 0.618 + k * 0.37) % 1), (cycle + k) % 2 == 0 and 0.15 or 0.85)
		st.TextTransparency = 1 - math.sin(f * math.pi)
		st.Rotation = f * 90
	end
end

RunService.RenderStepped:Connect(function()
	if reducedMotion then
		return
	end
	local t = os.clock()
	for plate, stars in live do
		local gui = plate:FindFirstAncestorWhichIsA("LayerCollector")
		if gui and gui.Enabled then -- only plates on screen: the shop's 40+ plates sit idle while it's closed
			EffectArt._twinkle(stars, t)
		end
	end
end)

return EffectArt
