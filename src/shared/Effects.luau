-- Profile effects: the player's name in a themed frame over their head, with VFX around their body (everyone sees
-- both). Looks only; bought with coins in the shop. Drawn by the client's EffectArt from the fields here:
--   icon: the emoji next to their name at the table
--   frame: the frame picture, rendered by art/effects/build_frames.py
--   vfx: particle layers around the player's body (EffectArt.LAYERS), tinted with `colors`; rarer tiers stack more.
local Effects = {}

-- Rarer tiers cost more and move more. Order matters: the shop lists them this way.
Effects.TIERS = {
	{ id = "common", name = "Common", color = Color3.fromRGB(170, 175, 190), price = 100 },
	{ id = "uncommon", name = "Uncommon", color = Color3.fromRGB(90, 210, 110), price = 250 },
	{ id = "rare", name = "Rare", color = Color3.fromRGB(70, 150, 255), price = 600 },
	{ id = "epic", name = "Epic", color = Color3.fromRGB(175, 90, 255), price = 1500 },
	{ id = "legendary", name = "Legendary", color = Color3.fromRGB(255, 190, 40), price = 4000 },
	{ id = "mythic", name = "Mythic", color = Color3.fromRGB(255, 90, 170), price = 10000 },
	{ id = "divine", name = "Divine", color = Color3.fromRGB(255, 245, 200), price = 25000 },
	{ id = "celestial", name = "Celestial", color = Color3.fromRGB(80, 230, 255), price = 50000 },
}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local RAINBOW = { rgb(255, 80, 80), rgb(255, 190, 50), rgb(90, 220, 100), rgb(70, 170, 255), rgb(190, 90, 255), rgb(255, 80, 80) }

Effects.LIST = {
	{ id = "mint", name = "Clover", icon = "🍀", tier = "common", frame = "rbxassetid://95547541560699", colors = { rgb(120, 235, 190) }, vfx = { "ground", "petals", "glints" } },
	{ id = "sky", name = "Cloud", icon = "☁️", tier = "common", frame = "rbxassetid://103857863137879", colors = { rgb(120, 190, 255) }, vfx = { "ground", "smoke", "orbs" } },
	{ id = "peach", name = "Peach", icon = "🍑", tier = "common", frame = "rbxassetid://86861584035463", colors = { rgb(255, 170, 140) }, vfx = { "ground", "petals", "orbs" } },
	{ id = "sunset", name = "Sunset", icon = "🌅", tier = "uncommon", frame = "rbxassetid://84878023561952", colors = { rgb(255, 150, 60), rgb(255, 80, 150) }, vfx = { "ground", "rays", "embers" } },
	{ id = "lagoon", name = "Wave", icon = "🌊", tier = "uncommon", frame = "rbxassetid://91355687876904", colors = { rgb(60, 220, 200), rgb(50, 110, 255) }, vfx = { "ground", "ring", "bubbles", "glints" } },
	{ id = "berry", name = "Grape", icon = "🍇", tier = "uncommon", frame = "rbxassetid://91311920714633", colors = { rgb(170, 80, 255), rgb(255, 110, 200) }, vfx = { "ground", "bubbles", "orbs", "glints" } },
	{ id = "candy", name = "Candy Swirl", icon = "🍭", tier = "rare", frame = "rbxassetid://87346860952258", colors = { rgb(255, 90, 175), rgb(255, 130, 200), rgb(90, 195, 255) }, vfx = { "ground", "swirl", "stars", "hearts", "specks" } },
	{ id = "frost", name = "Frostbite", icon = "❄️", tier = "rare", frame = "rbxassetid://116830641316472", colors = { rgb(255, 255, 255), rgb(120, 220, 255), rgb(60, 120, 255) }, vfx = { "ground", "aura", "snow", "ring", "smoke" } },
	{ id = "firefly", name = "Firefly", icon = "✨", tier = "epic", frame = "rbxassetid://87956945589905", colors = { rgb(60, 120, 60), rgb(220, 255, 90) }, vfx = { "ground", "aura", "embers", "orbs", "glints" } },
	{ id = "stardust", name = "Stardust", icon = "🌌", tier = "epic", frame = "rbxassetid://118575604152407", colors = { rgb(90, 50, 200), rgb(230, 170, 255) }, vfx = { "ground", "aura", "swirl", "specks", "stars" } },
	{ id = "gold", name = "Golden Crown", icon = "👑", tier = "legendary", frame = "rbxassetid://121006118755160", colors = { rgb(255, 240, 150), rgb(255, 170, 30), rgb(255, 240, 150) }, vfx = { "ground", "aura", "halo", "rays", "glints", "specks" } },
	{ id = "spirit", name = "Spirit Flame", icon = "🔥", tier = "legendary", frame = "rbxassetid://131654649557617", colors = { rgb(120, 255, 230), rgb(40, 140, 255), rgb(120, 255, 230) }, vfx = { "ground", "aura", "fire", "embers", "smoke" } },
	{ id = "wordsmith", name = "Wordsmith", icon = "📖", tier = "mythic", frame = "rbxassetid://86406499194938", colors = RAINBOW, vfx = { "ground", "aura", "sigil", "streaks", "stars", "specks" } },
	{ id = "prism", name = "Prism", icon = "🌈", tier = "mythic", frame = "rbxassetid://98347591187434", colors = RAINBOW, vfx = { "ground", "aura", "swirl", "ring", "streaks", "specks", "glints" } },
	{ id = "angel", name = "Angel Light", icon = "😇", tier = "divine", frame = "rbxassetid://88423237133868", colors = { rgb(255, 255, 255), rgb(255, 205, 90) }, vfx = { "ground", "aura", "halo", "rays", "pentagram", "petals", "glints" } },
	{ id = "heartbeat", name = "Heartbeat", icon = "💖", tier = "divine", frame = "rbxassetid://104347287400062", colors = { rgb(255, 120, 180), rgb(255, 60, 120) }, vfx = { "ground", "aura", "ring", "hearts", "rays", "petals", "specks" } },
	{ id = "thunder", name = "Thunder King", icon = "⚡", tier = "celestial", frame = "rbxassetid://131815005957084", colors = { rgb(200, 240, 255), rgb(60, 140, 255), rgb(150, 90, 255) }, vfx = { "ground", "aura", "bolts", "crackle", "sigil", "streaks", "embers" } },
	{ id = "galaxy", name = "Galaxy Gate", icon = "🪐", tier = "celestial", frame = "rbxassetid://100188817742275", colors = { rgb(40, 20, 120), rgb(170, 80, 255), rgb(90, 220, 255) }, vfx = { "ground", "aura", "swirl", "pentagram", "halo", "starbits", "specks", "stars" } },
}

Effects.byId = {}
for _, e in Effects.LIST do
	Effects.byId[e.id] = e
end
Effects.tierById = {}
for _, t in Effects.TIERS do
	Effects.tierById[t.id] = t
end

function Effects.price(id: string): number?
	local e = Effects.byId[id]
	return e and Effects.tierById[e.tier].price
end

return Effects
