# What Am I?

Place1 is the working Studio scene. Keep the two projects separate. `default.project.json` (project "What Am I?") maps every script to where it goes in Studio. Never publish or reuse another game's paid product IDs. ServerScriptService holds Bank, Match, Book, PlayerData, Analytics, Pets and Shop. Shared modules go under ReplicatedStorage.Shared. Client scripts, Panel and StoryMotion go in StarterPlayerScripts. RiddleEvent is a RemoteEvent in ReplicatedStorage. Tests go in ServerStorage.Tests. The top-level scenery scripts are one-time Studio edits, not startup scripts.

Use only the original master bank. Bank returns an array of records with a unique id, level, question, answers (canonical first) and optional explanation. The id names the player's Riddle Book page, so never change or reuse one once released. Keep answers server-only. Until populated, matches wait. Four difficulties need at least two unique questions except Easy needs three and Legendary needs one. Verify all 445 rows before release.

Play picks a waiting table first. Solo practice gives no coins. Ten rounds use 25/35/45/60/75 seconds. A correct answer earns 100 plus up to 25 speed points. Current provisional balance awards 50 coins to positive-score leaders (including ties), 10 to other scorers after 60 seconds. Daily match cap 1500. Practice analytics uses 500 points as the success threshold. No letter challenges, strikes or elimination.

Riddle Book: every riddle a player solves (practice included) becomes a saved page, with the answer shown. One chapter per level; filling a chapter pays a one-time provisional reward (Easy 250, Medium 500, Hard 1000, Expert 2000, Legendary 3000 coins).

Studio uses disposable balances. Published sessions use WhatAmI_Profile_v1. Cosmetics include effects and pets. Four wild pets keep client animation work low. All paid IDs are zero. Do not configure passes, tips, badges or universe changes without the owner's confirmation.

Before release, test real-bank rounds with 2/3/4/8 players, departure and replay, answer aliases, ties, device keyboards, saves across visits, analytics and physical phone performance. Verify content rights, maturity, description, icon, thumbnail and server capacity. Owner controls publication and visibility.
