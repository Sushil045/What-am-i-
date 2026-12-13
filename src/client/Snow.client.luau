-- Local snowfall confined to the main deck. Flakes stay in world space as the player moves.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local frame = workspace:WaitForChild("LakeWorld"):WaitForChild("Deck"):WaitForChild("Frame")
local center, size = frame.Position, frame.Size
local surface = center.Y + size.Y / 2 + 1
local layers = {}
local function layer(name, width, height, speed, rate, diameter)
    local plate = Instance.new("Part")
    plate.Name = name
    plate.Anchored, plate.CanCollide, plate.CanTouch, plate.CanQuery = true, false, false, false
    plate.Transparency, plate.CastShadow = 1, false
    plate.Size = Vector3.new(width, 0.1, width)
    local e = Instance.new("ParticleEmitter")
    e.Enabled = false
    e.Texture = "rbxasset://textures/particles/smoke_main.dds"
    e.EmissionDirection = Enum.NormalId.Bottom
    e.LockedToPart = false
    e.Rate = rate
    e.Speed = NumberRange.new(speed, speed * 1.08)
    e.Lifetime = NumberRange.new((height - 0.2) / (speed * 1.08))
    e.SpreadAngle = Vector2.new(4, 4)
    e.Rotation = NumberRange.new(0, 360)
    e.RotSpeed = NumberRange.new(-30, 30)
    e.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, diameter, diameter * 0.28),
        NumberSequenceKeypoint.new(1, diameter, diameter * 0.28),
    })
    e.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.13, 0.12),
        NumberSequenceKeypoint.new(0.86, 0.12), NumberSequenceKeypoint.new(1, 1),
    })
    e.LightInfluence, e.LightEmission, e.Brightness = 0, 0.1, 1.8
    e.Parent = plate
    plate.Parent = workspace
    table.insert(layers, {plate = plate, emitter = e, height = height, half = width / 2})
end
layer("DeckSnowNear", 52, 23, 4.4, 58, 0.43)
layer("DeckSnowFar", 120, 35, 5.2, 82, 0.68)

-- Bound spread and gust drift within a six-stud margin at each edge.
local elapsed, active = 0, false
local connection = RunService.Heartbeat:Connect(function(dt)
    elapsed += dt
    if elapsed < 0.1 then return end
    elapsed = 0
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local pos = root and root.Position
    local inside = pos ~= nil and math.abs(pos.X-center.X) <= size.X/2
        and math.abs(pos.Z-center.Z) <= size.Z/2 and pos.Y >= surface-1
    if not inside and not active then return end
    local t = os.clock()
    for _,l in layers do
        if inside then
            local dx, dz = size.X/2-l.half-6, size.Z/2-l.half-6
            l.plate.Position = Vector3.new(center.X + math.clamp(pos.X-center.X,-dx,dx),
                surface+l.height, center.Z + math.clamp(pos.Z-center.Z,-dz,dz))
            l.emitter.Acceleration = Vector3.new(0.095*math.sin(t*0.7),0,0.07*math.cos(t*0.51))
        elseif active then
            l.emitter:Clear()
        end
        l.emitter.Enabled = inside
    end
    active = inside
end)
script.Destroying:Connect(function()
    connection:Disconnect()
    for _,l in layers do l.plate:Destroy() end
end)
