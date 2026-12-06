# NPC and dialogue authoring

## Playtest

1. Run the project with **F5** in Godot 4.7. Create a character or continue a save. Walk north from Greenmere Approach into town.
2. Press **E** near **Scout Rowan** to accept or turn in the existing quests. Stop by **Mera Alder** for merchant dialogue and tonics. Rowan also retains the previous tonic service. Earn Greenmere reputation to change the greeting and price.
3. Talk to a generated resident or visitor on the northern or southern paths. Try introductions, directions, rumors and local history. Return on a later in-game day to compare residents and visitors. The Warden rumor changes after defeating the boss.
4. Enter **Loose Ends** and press **E** at Merriwick. Choose the Fateknot service to open the existing identification and selling interface.
5. In the editor, open `tests/npcs/population_lab.tscn`, press **F6**, then **F10**. Inspect names, outfits, held art, occupations, personalities, IDs and seeds. Generate defaults, add one NPC, try 10/25/50/100, or refresh visitors. Toggle test reputation, cycle rank, and toggle the Warden flag before starting a selected conversation. The lab controls are available only in the dedicated debug scene. Use a fresh test session for debug mutations.

## Dependency

Dialogue Manager **v4.2.0** targets the project's existing Godot 4.7 release. The addon is vendored at commit `bbf9d2a5f6a9eaa276310eea8b1379a936239d2e`, listed in the project plugin settings, and runs as an autoload. The project does not require the .NET editor. Open/import the project once from the editor to compile `.dialogue` resources before running headless scripts. The upstream MIT notice is retained in [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md). See the [upstream dialogue syntax documentation](https://dialogue.nathanhoad.net/).

## NPC scenes and appearance

- `world/npcs/ambient_npc.gd` provides a lightweight character body, existing 32×48 SpriteFrames, and the shared character rig. The Warrior's original locomotion is extracted unchanged to `data/animation/shared_warrior_locomotion.tres`, which both the player and NPCs reference. NPCs do not subscribe to inventory auras, take player input, join the player group, or carry a HUD or combat controller.
- `ValNpcProfile` identifies major and minor NPCs with names, occupations, portraits, explicit appearance, a dialogue file/cue, offered quest IDs and service configuration. Assign a profile to the corresponding marker in Greenmere or use the same profile with another settlement. For a new interaction, pass the profile and its identity to `ValConversation.begin()` when the player is in range. Rowan and Mera demonstrate authored NPCs. Merriwick retains his separate service component and uses that same conversation window.
- `ValNpcAppearancePool` selects complete weighted outfit rows. A row can restrict itself by occupation or region and hold optional `body`, `layers`, `held`, and `tint` keys. `body` points to SpriteFrames, `layers` maps the existing rig layer keys to SpriteFrames paths, and `held` points to a ValHeldArt resource. The same palette and hair labels as character creation are saved in the appearance snapshot. The current sample has shared locomotion, tints, and cosmetic axes, blades and staffs. Distinct skin, hair and clothing silhouettes require compatible frame layers. Missing body art falls back to shared locomotion; missing held art gives empty hands.
- Cosmetic weapon definitions are visual references. They do not populate item rewards or inventory.

## Populating regions

Assign a `ValPopulationProfile` to the settlement and configure names, surnames, occupations, personalities, appearance and dialogue pools. Define **movement regions** as rectangular patches on approved, reachable walkable surfaces. Keep them clear of entrances and scripted set dressing. Use optional idle points or walking routes within a rectangle. The current prototype chooses destinations inside one approved rectangle, rejects blocked spawn points with a physics shape query, and stops when it meets a blocker. NPCs have no blocking collision layer toward the player. This is a bounded wandering system with collision checks; it does not compute routes around buildings with a navigation mesh.

Choose a target, minimum, maximum, and density. Set **People per 10,000 Pixels** above zero to derive the target from the designated rectangles. Avoid overlapping rectangles in a density-based profile. For a travel region or district, add the same `ValNpcPopulation` node under the world scene with its own profile and call the same conversation component for interaction. The shipped population is in Greenmere.

Identity records use the world seed, region ID, resident/visitor category, and index. The character save records the identities, compatible appearance/outfit, spawn point, and dialogue history as data. Resident IDs survive visits and visitor refreshes. Visitors change by default every seven in-game days. Revisiting the area during the same epoch does not generate new identities. Handcrafted NPCs exist separately from the population manager.

Future profiles can use the same scheme with Valeris civic occupations and local naming pools, Blackwake dock work and sailing outfits, Tidefall fishing and traveling merchants, Lumenhold scholars, or Winter's Vigil winter clothing and guards. Art and locations for those settlements are reserved.

## Authoring dialogue and rumors

Write ordinary text in the files under `data/dialogue/`. Cues beginning with `~` act as reusable entry points. Branch with `- A response` and direct it to a cue using `=> cue`. Use `if` or response conditions such as `[if trusted /]`. `%2` and `%` on neighboring lines make a weighted random group. The editor imports these files for translation extraction. Names such as `{{npc_name}}` and `{{player_name}}` come from primitive conversation context. Rowan's trust branch, Merriwick's explanation branch and ambient greetings show the installed version's syntax. Rowan and the ambient pool both use the `greenmere_guidance.dialogue` snippet.

The **Rolodex** is a resource that maps a topic to weighted dialogue cues. Add rows with stable IDs, topics, cues, weights and optional priority. Add regional, occupation, personality or class lists. Use numeric minimum rank index, local reputation or global renown, plus `requires` or `excludes` to check accomplishment IDs such as `boss:greenfold_warden`, `quest:woodland_watch` or `milestone:greenfold_clear`. Set `once` for a rumor the player should hear only once. The selector filters conditions, prefers cues outside the recent window, then chooses from the highest eligible priority by weight. If nothing qualifies, it uses the profile's fallback cue. The sample warning excludes the defeated Warden. Rumors about a specific discovery should require a flag that proves it exists; avoid guaranteeing ungenerated treasure. Heard rumor IDs are saved for future journal use.

Responses tagged `[#topic=rumor]` ask for a cue from this pool. Services use allowlisted tags such as `[#service=tonic]` and `[#service=fateweaver]`. Quest responses use `[#accept=quest_id]` or `[#complete=quest_id]` with a quest listed in the NPC profile. The `quest_options["quest_id"]["can_accept"]` and `["can_complete"]` flags support conditional choices. Author effects through these services and leave GameState writes out of dialogue. The game requests dialogue lines with mutations skipped. Quest acceptance and rewards remain in the existing quest system; tonic purchases and Fateweaver handoff reuse the player's actual inventory and shop. Add new effect tags to the adapter only when you need a new gameplay capability. A future quest can already track the existing `speak` event by an authored NPC's stable ID.

## Validation and limits

Run `godot --headless --script tests/smoke/npc_dialogue.gd` with fresh test user data. It checks safe placement, missing art fallback, resident persistence, independent visitor refresh, reputation/rank-aware cues, modal pause ownership, and the Fateweaver handoff. The vertical slice test chooses Rowan's actual dialogue responses and verifies the quest payout remains one-time.

Population activation is sampled four times per second. Far NPCs pause locomotion and physics. Wander pauses are seeded per NPC. The lab reports actual actors placed and generation wall time. One headless run placed 10, 25, 50 and 100 NPCs in 0.99, 1.91, 4.64 and 9.96 ms respectively. These are single generation/refresh samples and do not measure full rendered FPS. Use the Godot profiler on a representative graphical build for frame-rate work.

The current build has no daily schedules, full obstacle pathfinding, separate facial or armor artwork for every occupation, editable faction relations, or rumor journal. NPCs may stop at an obstruction and choose another destination later. No runtime dialogue generation or external service is used.
