# Idle Squad RPG — Game Design & Codex Handoff

Version: 0.5 | Date: 2026-12-08 | Status: Pre-production

## 1. Project vision

A small, independent idle RPG focused on entertaining automatic squad combat and long-term equipment refinement. This is a break from Afterlight, not an expansion of it. Prioritize a manageable solo-development workload and a finished, enjoyable game over breadth of features.

- Combat inspiration: Blue Archive — distinctive characters, automatic attacks, manual or automatic skills, humorous reactions.
- Visual inspiration: Streets of Rogue, Soul Knight, Enter the Gungeon, Metal Slug and Castle Crashers.
- Progression inspiration: idle RPG farming and MMORPG equipment refinement.
- Use original characters and assets; references are inspiration, not assets to copy.
- Cartoon violence: enemies are knocked unconscious rather than graphically killed.
- Core pillars: fun to watch, satisfying to improve, simple to develop and maintain.

## 2. Decision status

### Agreed direction
- 2D automatic squad combat with cute, funny animations (supersedes the initial 3D concept).
- Player squad of exactly 5 units.
- Each unit has a normal attack, passive skill and active skill; active skills support manual and automatic casting.
- Multiple weapon types and attack behaviors.
- Defeated enemies drop gold and upgrade items/materials.
- Core unit stats: ATK, DEF, SPD.
- Premium currency (Diamonds), earned through recurring quests or IAP.
- Equipment should be relatively easy to acquire; its value comes mainly from refinement (+1, +2, +3, etc.), not a long ladder of equipment rarities.

### Proposed direction (validate before finalizing)
- Godot 4 with typed GDScript; Android-first mobile game, iOS/desktop potentially later.
- Portrait mobile presentation with the active battle on the Home screen; pixel art or detailed cartoon sprites. Exact style undecided.
- Individual assignable equipment per character, shared global forge mastery.
- Enemies drop artifacts/materials used with gold to craft gear, replacing unrestricted gear purchases.
- Gold-based refinement, Diamond-based substat enchantment.
- Forge mastery increases through cumulative operations, unlocking better attributes and potentially higher refinement caps.
- HP as a fourth core stat; SPD controls attack frequency, movement speed separate.
- Offline farming, automatic stage repetition and optional auto-refinement.

## 3. Core gameplay loop

```text
Assemble squad -> Automatic combat -> Enemy defeats
  -> Gold Coins + ores -> Forge/reforge equipment
  -> Stronger squad + forge mastery -> Stronger enemies -> Repeat
```

Recurring quests provide Diamonds, which may be spent on substat optimization. Avoid a progression system where gold becomes useless once gear is acquired. Provide guaranteed power gains alongside randomized optimization.

## 4. Combat design

- Units automatically acquire targets, move within the arena, attack and use passive abilities.
- Active abilities can be triggered by the player or an auto-cast policy.
- Reusable attack behaviors: single projectile, burst/rapid fire, cone, area damage, damage over time, healing, summons and knockback.
- Example prototype characters (not final roster):

| Unit | Normal attack | Passive | Active |
|---|---|---|---|
| Heavy gunner | Rapid-fire gun | Attack speed ramps up | Barrage |
| Bomber | Grenade launcher | Periodic enhanced explosion | Oversized bomb |
| Scientist | Chemical projectile | Applies poison | Toxic cloud |
| Medic | Pistol | Periodic ally heal | Throws healing supplies |

- Other potential weapons: sniper rifle, shotgun, rocket launcher, oversized hammer.
- Keep visual weapon identity separate from equipment stat bonuses so a scientist does not lose her signature attack when changing gear.
- Proposed combat flow: either stationary wave defense or automatically advancing through enemy groups (closer to Blue Archive). Start with a stationary arena for the prototype; final progression remains undecided.
- Battle continues while the player opens other screens. Changing equipment during active combat counts as a defeat, then uses the normal defeat-and-restart flow so combat cannot continue under stale item statistics. The interrupted wave grants no completion rewards. Reward duplication, temporary effects, cooldowns and spawned combat objects must be cleared through the same atomic defeat cleanup. The precise behavior for squad changes still needs a decision.
- Boss waves, defeat handling, target priorities, skill cooldowns, auto-cast rules and healing rules need design and tuning.

## 5. Visual comedy and animation

Make combat enjoyable even when the player does nothing. Use readable, exaggerated reactions rather than realistic simulation.

| Attack | Suggested reaction |
|---|---|
| Bullet | Flash, stagger, fall backward |
| Explosion | Launch, spin, land unconscious |
| Poison | Purple tint, wobble, collapse |
| Electricity | Shake and exaggerated expression |
| Ice | Freeze into an ice cube and tip over |
| Hammer | Squash/stretch, exaggerated knockback |
| Healing | Throw a medical box or sandwich |

Unconscious enemies may remain briefly with circling stars, then disappear; gold/materials scatter and are collected automatically. No gore. Avoid excessive screen shake or visual clutter.

Use sprite sheets for idle (2–4 frames), walk (4–6), attack (2–4), cast (3–6) and optional celebration. These are estimates, not requirements. Use procedural position, rotation, scale, recoil, tint, squash/stretch, particles and facial overlays for hit reactions and knockouts. Keep the simulated combat position separate from visual knockback where appropriate. Reuse effects across units and enemies. Independent weapon sprites can rotate and recoil without full directional attack animations.

## 6. Unit stats and equipment

ATK determines base damage; DEF mitigates damage; SPD determines attack frequency (proposed interpretation). Add HP for survival. Exact damage formula, stat growth and caps are undecided. Critical rate, critical damage, cooldown reduction, penetration and status bonuses are future options, not MVP requirements.

Individual equipment is proposed. Start with a small number of slots; candidate full set: weapon (ATK), armor (HP/DEF), accessory (SPD), module (specialization). Five units with four slots create 20 pieces to improve. Equipment instances should have unique IDs and be assignable without duplication; equipment should be reusable across compatible characters. Set bonuses and character-exclusive gear are not decided.

## 7. Economy and forge

| Resource | Source | Intended sink |
|---|---|---|
| Gold Coins | Combat, offline farming | Forging, reforging and other ordinary progression costs |
| Ores | Enemy drops and stage rewards | Weapon forging, tier-related recipes and merging; exact ore rules deferred |
| Diamonds | Recurring quests, IAP | Premium purchases and other premium systems; exact sinks deferred |
| Forge EXP | Forge operations | Global mastery progression |

The resource model uses three primary resource families: Gold Coins, Diamonds and ores. Ores may include Gold Ore, Silver Ore and later fantasy metals. UI and documentation must consistently distinguish the Gold Coin currency from Gold Ore.

### Crafting
Craft equipment using gold plus enemy-dropped materials. Do not rely on equipment rarity as the primary progression mechanic. The previous unrestricted equipment shop and rarity ladder are superseded proposals. Whether gold-only basic crafting exists is undecided.

### Refinement
Increase an item's level (+1, +2, +3...). Gold is the proposed main cost. Refinement should provide a recurring gold sink independent of material availability. Equipment stays useful over time rather than being discarded at every stage. Increasing costs and/or success-rate changes are possible. Recommended initial implementation: guaranteed refinement, configurable costs and stat gains. Random failures, pity, caps and automatic refinement are later design decisions. If failures are introduced, prefer no destruction or downgrade.

### Enchantment
Reroll substats separately from refinement, potentially using Diamonds. Attribute quality can have rarity tiers even if gear itself does not. Consider keeping the old roll if the new roll is worse, optional stat locking and a gold-based alternative. These are proposals, not approved rules. Avoid requiring premium spending for ordinary progression.

### Global forge mastery
Cumulative operations improve forge mastery, including unsuccessful attempts if those exist. Example concept: after 100 operations unlock improved attributes; after 1,000 unlock legendary attributes. Actual thresholds, operation weights, rarity probabilities and caps are undecided. Ensure cheap low-tier operations cannot trivialize mastery. Do not hardcode earlier illustrative tables or exponential growth rates as final balance.

### Economy balancing
- Gold income and refinement costs must scale with stage progression.
- Material shortages must not block all meaningful gold spending.
- Track gold/hour, spend/hour, time to next upgrade, power gain/hour, forge EXP/hour and stage clear rates.
- Provide a reliable progression path even during bad enchantment luck.
- Keep formulas and probabilities configurable; simulate progression before choosing final values.
- Avoid unlimited compounding that creates runaway power or numerical overflow.

## 8. Idle progression and monetization

Offline progression is intended but exact rules are undecided. Prefer a deterministic or seeded aggregate reward calculation based on elapsed time and a sustainable cleared stage, rather than simulating every offline battle. Define an offline cap and prevent duplicate claims; consider clock manipulation later.

Recurring quests should track ordinary gameplay counters (enemy defeats, bosses, idle reward claims). Daily/weekly cadence and rewards are provisional. Diamonds must be obtainable without purchases. IAP packs, monthly pass and skins are possible later. Character acquisition/gacha is undecided. No real payments in the prototype. Before commercial release, review platform purchase, randomized reward disclosure and validation requirements; do not trust client-side premium balances for real-money transactions.

## 9. Recommended technical architecture

- Unity 6 LTS / Universal 2D (recommendation; verify installed editor version and target platform before setup).
- C#; ScriptableObjects for immutable configuration, plain C# runtime state and calculation services.
- SpriteRenderer, Animator, Physics2D where needed, Tilemaps for reusable arenas, pooled particles/projectiles/loot, uGUI for simple HUD.
- Separate simulation from rendering and UI. Avoid putting economy rules in MonoBehaviour visual scripts.
- Suggested domains: Combat (targeting, damage, skills, status effects), Presentation (sprites/VFX), Progression (stats/equipment/forge), Economy (wallet/loot), Persistence (versioned save data), UI.
- Use stable IDs, explicit runtime state, configurable values, seeded randomness for tests and atomic wallet operations. Never mutate shared ScriptableObject definitions at runtime.
- Local JSON saves initially; no server, multiplayer, real IAP or complex backend in MVP.
- Prefer a fresh project. Reuse Afterlight code only if clearly beneficial and isolated; do not import its world systems or modify its repository.

## 10. Implementation roadmap

### Phase 1 — Combat toy (first task)
- [ ] Create a single 2D arena using placeholders.
- [ ] Spawn four allied units and one enemy archetype in waves.
- [ ] Implement automatic target selection, movement and normal attacks.
- [ ] Implement three reusable attacks: rapid projectile, area explosion and poison damage over time.
- [ ] Add basic HP, damage, defeat and gold drops with automatic collection.
- [ ] Add funny hit/knockout reactions: flash, launch/spin, collapse, stars, particles.
- [ ] Add a minimal HUD (gold, wave, unit HP) and repeat/reset behavior.

Acceptance: enter Play Mode and watch the squad repeatedly fight without intervention; the three attacks are visually distinguishable, defeated enemies stop attacking and drop gold exactly once, and waves continue without accumulating orphaned objects. Verify reset and a sustained play session. Use placeholders rather than spending time on polished art.

### Phase 2 — Skills and combat polish
- Add passive and active abilities, manual and automatic casting, additional enemy behavior and a simple boss.
- Decide stationary defense vs advancing expedition after evaluating Phase 1.
- Improve visual readability, effects, audio and character sprites.

### Phase 3 — Equipment and progression
- Implement wallet, artifact drops, crafting, inventory and per-unit equipment.
- Implement guaranteed gold refinement and global forge mastery with configurable thresholds.
- Add stage difficulty and reward scaling; verify equipment changes affect combat.
- Add tests for costs, stats, ownership, insufficient funds and save/load.

### Phase 4 — Idle and retention
- Add versioned persistence, offline rewards and recurring quests.
- Add local simulated Diamond wallet and enchantment; balance gold and premium progression.
- Add bulk/automatic operations only when manual loops are proven.

### Phase 5 — Release preparation (later)
- Original art/audio, mobile performance and battery testing, accessibility, platform integration and real IAP if appropriate.

## 11. Scope guardrails and open questions

Do not implement exploration, territorial conquest, base building, complex quests, multiplayer, live services or gacha by default. The project is intended to be smaller than Afterlight.

Open decisions: title and setting; pixel art vs high-resolution cartoon sprites; exact squad size; final engine/template and orientation; combat stage flow; unit acquisition; equipment slot count; refinement cap and failure rules; forge mastery thresholds; enchantment costs and probabilities; offline limits; quest cadence and monetization details.

## 12. Instructions for Codex

Treat agreed direction as requirements and proposals as hypotheses. Inspect the repository/editor setup first; do not assume a Unity project already exists. Start with Phase 1 only. If no project exists, explain the minimal Unity setup needed. Use simple, modular code and placeholder art. Do not add packages, unrelated systems, paid services or elaborate architecture without a concrete need. Keep a short decision log and implementation progress in the repository. Report what changed, how to run the prototype, tests actually executed, and any unverified behavior or blockers. Ask before making major unresolved design decisions. Do not claim the game is implemented based on this document alone.
