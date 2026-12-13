# Sphinx Oasis: world design (v0.1 graybox)

Replaces the storybook park as the What Am I? lobby. Open air, no roofs or walls. Art style: blocks.

## Fantasy
"Answer the Sphinx." A giant sphinx sits at the north end of a desert oasis and watches every table.
It is the landmark: you can see it from anywhere, so you never get lost.

## Layout (studs, spawn faces north = -Z)
```
z -110  SPHINX (blockout ~60 wide, 40 tall), faces the oasis
z  -60  Terrace 2 (+3): two 8-player tables at the paws
z  -28  Terrace 1 (+1.5): two 4-player tables between broken columns
z    0  Oasis pool (r 14) with palms; two 3-player tables beside it
z  +36  Open sand: two 2-player tables
z  +58  Shop stall (west)  ·  Riddle Book stone wall (east)
z  +75  Spawn
```
- Tables grow with group size toward the sphinx. Every match plays 10 random riddles from the one pool (Match.server.luau).
- Ramps (wedges) climb each terrace; no step is taller than the character can walk.
- Walk spawn to the far table: about 140 studs, roughly 9 s at default speed.

## Code contract (do not break)
Match.server.luau reads `workspace.RiddlePark`: each table is a child with attribute `Capacity`,
a `BillboardGui.Status` label, and `Seat` children that each hold a `ProximityPrompt`.
`Oasis.luau` builds exactly that shape.

## Phone budget
- Blocky toy-brick style: cubes only, studded tops, bright flat colours. Under 600 parts; shadows on big shapes only.
- Bright sand, dark seats: readable at low quality.

## Next passes
1. Graybox walk test (this build): distances, sight lines, ramps.
2. Art: sandstone materials, sky, sun angle, palm models, sound.
3. Sand pit "or else" moment when a round times out (cosmetic, no elimination).
4. Shop stall with item pedestals; Book wall that lights per finished chapter.
5. Playtest 1, 2 and 8 players; Device Simulator on a phone.
