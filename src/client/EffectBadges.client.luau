-- Everyone's equipped profile effect: their name in its frame over their head (above the score tag at the tables) and
-- particle VFX around their body. Built on this client from each player's "Effect" attribute, which the server sets.
local Players = game:GetService("Players")
local EffectArt = require(script.Parent:WaitForChild("EffectArt"))
local HEIGHT = 1.9

local function refresh(p: Player)
	local char = p.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	for _, d in char:GetDescendants() do
		if d.Name == "EffectBillboard" or d.Name == "EffectVFX" then
			d:Destroy()
		end
	end
	local id = p:GetAttribute("Effect")
	local plate, aspect = EffectArt.plate(id, p.DisplayName, 100)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then -- the frame shows the name, so hide Roblox's own name tag
		hum.DisplayDistanceType = plate and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
	end
	if not plate then
		return
	end
	local board = Instance.new("BillboardGui")
	board.Name = "EffectBillboard"
	board.Size = UDim2.fromScale(HEIGHT * aspect, HEIGHT) -- studs: grows and shrinks with distance like a real object
	board.StudsOffset = Vector3.new(0, 3.2, 0) -- above the score tag (1.9) at the tables
	board.MaxDistance = 80
	board.LightInfluence = 0
	board.Adornee = head
	plate.Size = UDim2.fromScale(1, 1)
	plate.Parent = board
	board.Parent = head
	EffectArt.vfx(id, char)
end

local function watch(p: Player)
	p:GetAttributeChangedSignal("Effect"):Connect(function()
		refresh(p)
	end)
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head", 10)
		char:WaitForChild("HumanoidRootPart", 10)
		refresh(p)
	end)
	refresh(p)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	task.spawn(watch, p)
end
