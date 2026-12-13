-- ❄️ Falling snow around the local camera. Three layers on invisible plates that follow the camera: a few big flakes
-- right in front of you, a thick middle layer, and a distant curtain that fills the view. Flakes are opaque, lit
-- white and fall at a steady snowfall pace (gravity against drag: about 6 studs/s) while slow gusts make them
-- drift. Snow pauses under a roof. Client-only: nothing replicates, and the cost is the same anywhere on the map.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local camera = workspace.CurrentCamera
local FALL, DRAG = 4, 0.65 -- downward pull and air drag: settles at FALL / DRAG ≈ 6 studs/s

local function layer(name, size, height, rate, flake)
	local plate = Instance.new("Part")
	plate.Name = name
	plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CanTouch = true, false, false, false
	plate.Transparency, plate.CastShadow = 1, false
	plate.Size = Vector3.new(size, 1, size)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds" -- built-in soft round blob
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = rate
	local fall = height / (FALL / DRAG) -- seconds to fall past the camera
	e.Lifetime = NumberRange.new(fall * 1.2, fall * 1.5)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(20, 20)
	e.Drag = DRAG
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	-- a little size wobble so the flakes aren't all identical
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, flake, flake * 0.3), NumberSequenceKeypoint.new(1, flake, flake * 0.3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0), NumberSequenceKeypoint.new(0.9, 0), NumberSequenceKeypoint.new(1, 1) })
	e.LightInfluence, e.LightEmission, e.Brightness = 0, 0.15, 2 -- solid white in sun and shade alike
	e.Color = ColorSequence.new(Color3.new(1, 1, 1))
	e.Parent = plate
	plate.Parent = camera -- local to this client
	return { plate = plate, emitter = e, height = height }
end

-- shortcut: about 3,000 flakes alive at once; if phones struggle, lower the far layer's rate first.
local layers = {
	layer("SnowClose", 40, 14, 60, 0.45),
	layer("SnowMid", 120, 30, 160, 0.8),
	layer("SnowFar", 260, 45, 120, 1), -- far flakes a bit bigger to read at a distance; more piles into haze
}

local roofCheck = RaycastParams.new()
roofCheck.FilterType = Enum.RaycastFilterType.Exclude
local nextCheck = 0
RunService.RenderStepped:Connect(function()
	local at = camera.CFrame.Position
	local t = os.clock()
	-- wind: slow gusts that swing direction, so the flakes drift and swirl rather than drop straight
	local wind = Vector3.new(math.noise(t * 0.12, 1.7) * 3, -FALL, math.noise(t * 0.12, 8.3) * 3)
	for _, l in layers do
		l.plate.CFrame = CFrame.new(at.X, at.Y + l.height, at.Z)
		l.emitter.Acceleration = wind
	end
	if t >= nextCheck then
		nextCheck = t + 0.5
		local ignore = { Players.LocalPlayer.Character }
		for _, l in layers do table.insert(ignore, l.plate) end
		roofCheck.FilterDescendantsInstances = ignore
		local open = workspace:Raycast(at, Vector3.new(0, 45, 0), roofCheck) == nil
		for _, l in layers do l.emitter.Enabled = open end
	end
end)
