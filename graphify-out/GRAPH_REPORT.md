# Graph Report - RiddleGame  (2026-12-13)

## Corpus Check
- Corpus is ~37,714 words - fits in a single context window. You may not need a graph.

## Summary
- 254 nodes · 405 edges · 38 communities (13 shown, 25 thin omitted)
- Extraction: 86% EXTRACTED · 14% INFERRED · 0% AMBIGUOUS · INFERRED: 58 edges (avg confidence: 0.84)
- Token cost: 69,320 input · 0 output

## Community Hubs (Navigation)
- Player Data and Book Saves
- HUD Toolkit
- v1 Table Match
- Pet Followers
- Riddle Match Server
- Table Panel and Book UI
- Profile Effects Art
- Game Design Rules
- v1 Riddle Bank
- Shop and Passes
- Daily Rewards UI
- Map and Landscape
- Project Setup
- Park Builder
- Cosmetics Policy

## God Nodes (most connected - your core abstractions)
1. `publish()` - 14 edges
2. `HudBar.text()` - 10 edges
3. `PlayerData.buy()` - 10 edges
4. `adopt()` - 9 edges
5. `PlayerData.save()` - 9 edges
6. `HudBar.paint()` - 8 edges
7. `catalog()` - 8 edges
8. `Analytics.coins()` - 8 edges
9. `fresh()` - 8 edges
10. `upgrade()` - 8 edges

## Surprising Connections (you probably didn't know these)
- `toggle()` --calls--> `draw()`  [INFERRED]
  src/client/Lobby.client.luau → v1/src/client/RiddleUI.client.luau
- `Map.build()` --calls--> `tree()`  [INFERRED]
  v1/src/server/Map.luau → Landscape.luau
- `run()` --calls--> `Analytics.custom()`  [INFERRED]
  Match.server.luau → src/server/Analytics.luau
- `run()` --calls--> `Analytics.matchFinished()`  [INFERRED]
  Match.server.luau → src/server/Analytics.luau
- `run()` --calls--> `Analytics.matchStarted()`  [INFERRED]
  Match.server.luau → src/server/Analytics.luau

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Coin economy (match payouts, daily cap, chapter rewards, profile persistence)** — notes_coin_balance, notes_chapter_rewards, notes_whatami_profile_v1, notes_scoring [INFERRED 0.85]

## Communities (38 total, 25 thin omitted)

### Community 0 - "Player Data and Book Saves"
Cohesion: 0.14
Nodes (29): Analytics.coins(), Book.progress(), adopt(), fresh(), join(), keepBook(), keepMatchCount(), load() (+21 more)

### Community 1 - "HUD Toolkit"
Cohesion: 0.17
Nodes (21): fit(), HudBar.button(), HudBar.coin(), HudBar.outline(), HudBar.paint(), HudBar.rays(), HudBar.text(), HudBar.tile() (+13 more)

### Community 2 - "v1 Table Match"
Cohesion: 0.21
Nodes (17): M:check(), M:finish(), M:join(), M:leave(), M:nextRound(), M:pick(), M:publish(), M:reset() (+9 more)

### Community 3 - "Pet Followers"
Cohesion: 0.15
Nodes (14): watch(), add(), addMove(), angleTo(), make(), newPet(), play(), remove() (+6 more)

### Community 4 - "Riddle Match Server"
Cohesion: 0.22
Nodes (11): board(), deck(), phase(), run(), send(), Analytics.custom(), Analytics.matchFinished(), Analytics.matchStarted() (+3 more)

### Community 5 - "Table Panel and Book UI"
Cohesion: 0.16
Nodes (8): clear(), drawPages(), make(), make(), price(), refresh(), setBuyable(), show()

### Community 6 - "Profile Effects Art"
Cohesion: 0.26
Nodes (8): EffectArt.plate(), EffectArt._twinkle(), EffectArt.vfx(), make(), sequence(), refresh(), watch(), refreshEffectRow()

### Community 7 - "Game Design Rules"
Cohesion: 0.25
Nodes (9): Chapter completion rewards (Easy 250 to Legendary 3000), Provisional coin balance (50 leaders, 10 scorers, daily cap 1500), Original master riddle bank, Match rules (ten rounds, 25/35/45/60/75s, no strikes or elimination), Pre-release test checklist, Riddle Book, Scoring (100 + up to 25 speed points), Solo practice (no coins, 500-point analytics threshold) (+1 more)

### Community 8 - "v1 Riddle Bank"
Cohesion: 0.22
Nodes (3): B.check(), B.pick(), valid()

### Community 9 - "Shop and Passes"
Cohesion: 0.31
Nodes (4): checkStarter(), checkVip(), setup(), sparkle()

### Community 10 - "Daily Rewards UI"
Cohesion: 0.33
Nodes (6): corner(), flyCoins(), make(), refresh(), show(), tween()

### Community 12 - "Map and Landscape"
Cohesion: 0.38
Nodes (4): tree(), label(), Map.build(), part()

### Community 13 - "Project Setup"
Cohesion: 0.40
Nodes (4): default.project.json script mapping, Place1 working Studio scene, RiddleEvent RemoteEvent, What Am I? (project notes)

## Knowledge Gaps
- **3 isolated node(s):** `Place1 working Studio scene`, `RiddleEvent RemoteEvent`, `Cosmetics: effects and four wild pets`
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 78 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `catalog()` connect `HUD Toolkit` to `Player Data and Book Saves`?**
  _High betweenness centrality (0.194) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `publish()` (e.g. with `Daily.status()` and `Daily.today()`) actually correct?**
  _`publish()` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Place1 working Studio scene`, `RiddleEvent RemoteEvent`, `Cosmetics: effects and four wild pets` to the rest of the system?**
  _3 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Player Data and Book Saves` be split into smaller, more focused modules?**
  _Cohesion score 0.13513513513513514 - nodes in this community are weakly interconnected._
- **Why does `owns()` connect `Player Data and Book Saves` to `HUD Toolkit`?**
  _High betweenness centrality (0.189) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `HudBar.text()` (e.g. with `catalog()` and `petPicture()`) actually correct?**
  _`HudBar.text()` has 6 INFERRED edges - model-reasoned connections that need verification._
- **Should `Pet Followers` be split into smaller, more focused modules?**
  _Cohesion score 0.14736842105263157 - nodes in this community are weakly interconnected._