-- Loads the 20 pet models (art/pets, uploaded as Roblox models) into ReplicatedStorage.Pets for the clients,
-- which make each player's pet follow them (src/client/Pets.client.luau).
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PetData = require(ReplicatedStorage.Shared.PetData)

local folder = Instance.new("Folder")
folder.Name = "Pets"
local left = #PetData.order
local function load(name)
	local ok, got = pcall(InsertService.LoadAsset, InsertService, PetData.ids[name])
	left -= 1
	if not ok then
		warn("Pet " .. name .. " didn't load: " .. tostring(got)) -- that pet just doesn't appear
		return
	end
	local model = got:FindFirstChildWhichIsA("Model") or got
	model.Name = name
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		elseif d:IsA("PackageLink") then
			d:Destroy()
		end
	end
	model.Parent = folder
	if got ~= model then
		got:Destroy()
	end
end
for _, name in PetData.order do
	task.spawn(load, name) -- all at once: about 1 s instead of 5
end
while left > 0 do
	task.wait()
end
folder.Parent = ReplicatedStorage
