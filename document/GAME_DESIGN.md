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
- Battle continues while the player opens other screens. Changing equipment during active combat counts as a defeat, then uses the normal defeat-and-restart flow so combat cannot continue under stale item statistics. The interrupted wave grants no completion rewards. Reward duplication, temporary effects, cooldowns and spawned combat objects must be cleared through the same atomic defeat cleanup. Changing the active squad restarts the current wave with the new squad and discards that attempt’s pending loot.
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

Each hero initially has two equipment slots: Weapon and Armour. More slots may be added later. Every hero has a fixed weapon type and can equip only matching weapons; armour is unrestricted for now. Equipment instances have unique IDs, remain assigned when heroes move between squads, and cannot be duplicated across heroes. Set bonuses and character-exclusive gear are not decided.

## 7. Economy and forge

| Resource | Source | Intended sink |
|---|---|---|
| Gold Coins | Combat, offline farming | Shared base fee for ordinary progression: hero levels, skill levels, forging, reforging and related upgrades |
| Experience Scrolls | Enemy drops | Hero experience and hero levels; using them also costs Gold Coins |
| Skill Scrolls | Enemy or activity drops; exact distribution deferred | Skill levels; using them also costs Gold Coins |
| Ores, Gemstones and Enchanting Materials | Enemy drops, stages and activities | Forge and reforge recipes in addition to Gold Coins |
| Diamonds | Recurring quests and IAP | Hero gacha and selected premium purchases |
| Forge EXP | Forge operations | Global mastery progression |

Gold Coins are the common fee shared by ordinary progression systems, while each system also requires its specialized resource. Gacha is the main exception: hero pulls use Diamonds rather than Gold Coins. Ores may include Gold Ore, Silver Ore and later fantasy metals. UI and documentation must consistently distinguish Gold Coins from Gold Ore.

Hero duplicates are converted into hero-specific duplicate progression credit. Advancing a duplicate rank raises that hero's maximum level by 10 and all three maximum skill levels by 1. Exact copy requirements for later ranks and excess-duplicate conversion remain undecided.

### Crafting
Craft equipment using Gold Coins plus appropriate Ores, Gemstones or Enchanting Materials. Do not rely on equipment rarity as the primary progression mechanic. The previous unrestricted equipment shop and rarity ladder are superseded proposals.

### Refinement
Increase an item's level (+1, +2, +3...) through accepted reforges. Reforging costs Gold Coins plus appropriate Ores, Gemstones or Enchanting Materials. Equipment stays useful over time rather than being discarded at every stage. Costs increase with item level and tier. The candidate may be declined, but its resources remain spent.

### Enchantment
Reforge candidates redistribute item growth and may be accepted or declined. Ordinary item optimization must not require Diamonds. Future effect enchantment may use specialized Enchanting Materials, but equipment effects beyond numerical stats are deferred.

### Global forge mastery
Cumulative operations improve forge mastery, including unsuccessful attempts if those exist. Example concept: after 100 operations unlock improved attributes; after 1,000 unlock legendary attributes. Actual thresholds, operation weights, rarity probabilities and caps are undecided. Ensure cheap low-tier operations cannot trivialize mastery. Do not hardcode earlier illustrative tables or exponential growth rates as final balance.

### Economy balancing
- Gold income and refinement costs must scale with stage progression.
- Material shortages must not block all meaningful gold spending.
- Scarcity should create prioritization: the player chooses which hero, skill or item to improve first.
- A functional item should be affordable; chasing an ideal reforge distribution should be deliberately expensive.
- Bad random candidates must consume resources without creating a permanent progression dead end; Reset and later Merge provide recovery paths.
- Track gold/hour, spend/hour, time to next upgrade, power gain/hour, forge EXP/hour and stage clear rates.
- Provide a reliable progression path even during bad enchantment luck.
- Keep formulas and probabilities configurable; simulate progression before choosing final values.
- Avoid unlimited compounding that creates runaway power or numerical overflow.

## 8. Idle progression and monetization

Offline rewards use the current infinite-wave farming profile derived from the highest cleared main stage. Rewards accumulate for at most **5 hours**. Use deterministic or aggregate reward calculation rather than simulating every offline battle. Claims must be atomic to prevent duplication; clock manipulation handling can be added later.

Each main stage defines an aggregate resource-per-minute profile. Active play generates actual enemy drops during combat, but ownership is committed only when the complete wave is cleared. Offline time uses the resource-per-minute profile and never simulates individual kills. These reward paths must not both pay for the same elapsed interval.

Recurring quests should track ordinary gameplay counters (enemy defeats, bosses, idle reward claims). Daily/weekly cadence and rewards are provisional. Diamonds must be obtainable without purchases and are used for hero gacha. Duplicate pulls advance hero-specific duplicate progression. IAP packs, monthly pass and skins are possible later. No real payments in the prototype. Before commercial release, review platform purchase, randomized reward disclosure and validation requirements; do not trust client-side premium balances for real-money transactions.

## 9. Progression-system unlock order

Systems unlock after stage clears and receive a short guided walkthrough. Exact stage numbers depend on final stage duration; use this conceptual order:

1. **Battle and Active Skills** — teach automatic combat and the player's main combat decision.
2. **Hero leveling** — unlock after the player receives initial Experience Scrolls and Gold Coins.
3. **Team management and Gacha** — teach the five-hero squad, presets, recruitment and duplicate progression.
4. **Equipment and equipping** — provide starter items before asking the player to craft or optimize them.
5. **Forge** — unlock once the player understands equipment and has earned basic crafting materials.
6. **Reforge** — unlock after the player owns an item worth developing and can understand accept-versus-decline decisions.
7. **Dungeon** — introduce targeted resource farming after the player recognizes which resources are scarce.
8. **Base and Blessings** — introduce the larger meta-progression hub after the core battle and equipment loop is familiar.
9. **Merge and Reset** — unlock only when the player approaches a max-level item or has enough eligible equipment for these actions to be meaningful.

Do not expose every locked menu immediately. A newly unlocked feature should answer a problem the player has already encountered and should provide enough introductory resources to perform its tutorial action without additional grinding.

## 10. Recommended technical architecture

- Godot 4 for the 2D mobile prototype.
- Proposed typed GDScript with shared Godot Resources for definitions and separate runtime state.
- Use Godot 2D nodes for battle presentation and Control nodes for the HUD.
- Separate simulation from rendering and UI. Avoid putting economy rules in UI or presentation scripts.
- Suggested domains: Combat (targeting, damage, skills, status effects), Presentation (sprites/VFX), Progression (stats/equipment/forge), Economy (wallet/loot), Persistence (versioned save data), UI.
- Use stable IDs, explicit runtime state, configurable values, seeded randomness for tests and atomic wallet operations. Never mutate shared Resource definitions at runtime.
- Local JSON saves initially; no server, multiplayer, real IAP or complex backend in MVP.
- Prefer a fresh project. Reuse Afterlight code only if clearly beneficial and isolated; do not import its world systems or modify its repository.

## 11. Implementation roadmap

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

Open decisions: title; pixel art vs high-resolution cartoon sprites; exact tier limits; refinement calibration; forge mastery thresholds; enchantment costs and probabilities; quest cadence; monetization details; and the promoted item's exact level behavior.

## 12. Instructions for Codex

Treat agreed direction as requirements and proposals as hypotheses. Inspect the repository/editor setup first; do not assume a Godot project already exists. Start with Phase 1 only. If no project exists, explain the minimal Godot setup needed. Use simple, modular code and placeholder art. Do not add packages, unrelated systems, paid services or elaborate architecture without a concrete need. Keep a short decision log and implementation progress in the repository. Report what changed, how to run the prototype, tests actually executed, and any unverified behavior or blockers. Ask before making major unresolved design decisions. Do not claim the game is implemented based on this document alone.
