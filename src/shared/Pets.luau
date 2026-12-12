-- Pets sold for coins in the shop. Looks only. The models and their moves are in PetData (generated from art/pets);
-- the rarity names and colours are the profile effects' (Effects.TIERS), with pet prices.
local Effects = require(script.Parent.Effects)

local Pets = {}

local PRICES = { common = 250, uncommon = 750, rare = 2000, epic = 5000, legendary = 12000, mythic = 30000 }
Pets.TIERS = {}
for _, t in Effects.TIERS do
	if PRICES[t.id] then
		table.insert(Pets.TIERS, { id = t.id, name = t.name, color = t.color, price = PRICES[t.id] })
	end
end

-- Order matters: the shop lists them this way.
Pets.LIST = {
	{ id = "frog", name = "Frog", tier = "common" },
	{ id = "hamster", name = "Hamster", tier = "common" },
	{ id = "bunny", name = "Bunny", tier = "common" },
	{ id = "duck", name = "Duck", tier = "common" },
	{ id = "cat", name = "Cat", tier = "uncommon" },
	{ id = "dog", name = "Puppy", tier = "uncommon" },
	{ id = "sheep", name = "Sheep", tier = "uncommon" },
	{ id = "turtle", name = "Turtle", tier = "uncommon" },
	{ id = "seal", name = "Seal", tier = "rare" },
	{ id = "penguin", name = "Penguin", tier = "rare" },
	{ id = "hedgehog", name = "Hedgehog", tier = "rare" },
	{ id = "redpanda", name = "Red Panda", tier = "rare" },
	{ id = "axolotl", name = "Axolotl", tier = "epic" },
	{ id = "croc", name = "Croc", tier = "epic" },
	{ id = "bat", name = "Bat", tier = "epic" },
	{ id = "butterfly", name = "Butterfly", tier = "epic" },
	{ id = "fox", name = "Fox", tier = "legendary" },
	{ id = "firefly", name = "Firefly", tier = "legendary" },
	{ id = "ghost", name = "Ghost", tier = "mythic" },
	{ id = "dragon", name = "Dragon", tier = "mythic" },
}

Pets.byId = {}
for _, p in Pets.LIST do
	Pets.byId[p.id] = p
end
Pets.tierById = {}
for _, t in Pets.TIERS do
	Pets.tierById[t.id] = t
end

function Pets.price(id: string): number?
	local p = Pets.byId[id]
	return p and Pets.tierById[p.tier].price
end

return Pets
