# Battle System

> Status: early design draft. This document records confirmed rules and highlights decisions that still need calibration.

## Core Stage Structure

- A stage contains **5 waves**.
- Each wave contains **3 subwaves**.
- Each subwave spawns a configured group of enemy units.
- Clearing all enemies in a subwave starts the next subwave.
- Clearing all 3 subwaves wins the current wave.
- Clearing all 5 waves completes the stage.
- After a cleared wave, the squad advances a short distance through the environment before the next wave begins.
- Progression continues automatically after a victory.

The terms must remain distinct in UI and code:

```text
Stage
└── 5 Waves
    └── 3 Subwaves per Wave
        └── Enemy group
```

## Victory and Defeat

### Victory

- A subwave is cleared when all enemies in that subwave are defeated.
- A wave is cleared when all 3 of its subwaves are cleared.
- A stage is cleared when all 5 waves are cleared.
- The squad automatically continues after wave victory.

### Defeat

A battle attempt is defeated when either:

- all five heroes are defeated; or
- the current wave's battle timer expires.

Each wave has its own defeat timer. Starting a new wave resets the timer for that wave.

If the final enemy of the third subwave falls in the same simulation update that the timer expires or the last hero falls, wave clear takes priority. Grant the wave rewards once and advance progression.

After defeat, the player returns to the repeatable infinite-wave battle with weaker enemies. The player can press a **Continue Main Stage** button when ready to attempt the main progression battle again.

Changing equipment during an active main-stage attempt also counts as a defeat, performs the normal defeat cleanup, and returns the player to the infinite-wave battle.

Changing the active squad restarts the current wave at subwave 1 with the new squad. The wave timer and wave-start combat state reset, and pending loot from the interrupted attempt is discarded. Previously secured rewards remain owned.

## Infinite-Wave Battle

The infinite-wave battle is the safe fallback state of the Home screen:

- its difficulty is based on the highest main stage the player has cleared;
- it remains weaker than the next uncleared main-stage encounter;
- combat continues automatically;
- it provides ongoing progression while the player upgrades the squad;
- the player explicitly chooses when to retry the main stage;
- it must not advance main-stage completion progress.

Infinite-wave difficulty advances when the player clears a higher main stage. It does not independently become harder merely because the player survives for a long time.

## Persistence Between Encounters

Within a wave:

- hero HP carries between its 3 subwaves;
- skill and attack cooldown progress carries between subwaves;
- defeated heroes remain defeated for the rest of that wave.

When the next wave begins:

- surviving and defeated heroes are restored and revived;
- every hero starts at full HP;
- attack and skill cooldowns start ready. Triggered skills still wait for their trigger.

This makes each wave one continuous attrition challenge while giving the squad a clean recovery point before the next wave.

## First playable battle

Use one forest-road stage with placeholder art. Start the player with five preassigned heroes and no recruitment step. Each uses a basic attack and one Active Skill for this first build. Add Automatic and Passive skills after this combat loop is playable.

| Hero | Zone | Active Skill |
| --- | --- | --- |
| Sword guard | Front | Heavy strike against the nearest enemy |
| Spear fighter | Front | Sweeping hit against nearby enemies |
| Fire mage | Middle | Fire burst against an enemy group |
| Archer | Back | Strong shot against one enemy |
| Staff healer | Back | Heal the living ally with the lowest HP percentage |

Use three regular enemies (melee raider, armored brute, ranged caster) and one boss. Each wave has three subwaves. Use a mixed or reinforced group for its third subwave, with the boss occupying the final group of Wave 5.

| Wave | What it tests |
| --- | --- |
| 1 | Automatic positioning and basic attacks against melee enemies |
| 2 | Timing a single-target Active Skill against an armored brute |
| 3 | Healing and back-line pressure from ranged casters |
| 4 | Timing area damage against mixed groups |
| 5 | Managing skills and HP across two groups before the boss |

Use a provisional 60-second timer per wave, one fire-tagged skill, and Gold Coins plus one material as test drops. Leave elemental reactions for a separate test once their rules are defined. Include the manual/auto-cast toggle, the weaker infinite-wave fallback, and Continue Main Stage. Forge, gacha, Base and final art can follow after this battle works.

The build is playable when all five heroes can finish the stage, HP and cooldowns carry between subwaves, the squad recovers between waves, and victory grants the wave's drops once. Also verify that defeat reaches the fallback and switching screens leaves battle running.

## Player Input

Normal movement, targeting, and basic attacks are automatic.

The player's primary combat action is choosing when to activate each hero's Active Skill (the hero's ultimate). Every Active Skill can be toggled between:

- **Auto-cast on:** cast when ready and a valid target exists.
- **Auto-cast off:** wait for manual player activation.

## Battlefield

- Combat occurs in a small rectangular, left-to-right 2D battlefield.
- Allies and enemies enter from opposite sides.
- Heroes automatically seek their appropriate front, middle, or back position.
- Allied units may pass through one another.
- Enemies advance when the allied front line collapses.
- The exact field dimensions, spacing, movement speeds, and collision behavior are postponed until implementation testing.

### Range Representation

Attack and skill ranges should be stored as numeric world-distance values. A circle around a unit is a useful editor/debug visualization, but horizontal distance should be the primary gameplay test for the side-view battlefield.

For the initial implementation:

```text
target_is_in_range = horizontal_distance(attacker, target) <= attack_range
```

If meaningful vertical movement is added later, this can change to full two-dimensional distance without changing skill data.

## Target Selection

### Heroes

- A hero's default basic-attack target is the closest valid enemy.
- The hero keeps its current target while that target remains alive, valid, and reasonably reachable, to avoid rapid target switching.
- A skill may override basic targeting with its own targeting rule.

### Enemies

- An enemy's default basic-attack target is the closest valid hero.
- Enemy skills may use different rules, such as nearest, farthest, lowest HP, highest ATK, random, or a specifically marked target.
- Targeting rules belong to the attack or skill definition rather than being hard-coded into the unit type.

## Basic Attacks and Cooldowns

A unit can perform a basic attack when:

- its attack cooldown is ready;
- it has a living, valid target; and
- that target is within attack range.

Cooldowns are time-based. If the target is out of range, the unit moves toward its preferred combat distance. A ready attack should remain ready until it has a valid target rather than repeatedly resetting while the unit moves.

## Initial Combat Formula

The proposed raw damage formula is:

```text
raw_damage = ATK * skill_multiplier
critical_damage = raw_damage * crit_damage_multiplier
final_damage = max(minimum_damage, critical_damage - DEF)
```

For a non-critical hit, the critical multiplier is `1.0`.

This preserves the original intent:

```text
damage = ATK * multiplier * critical_damage_rate - DEF
```

but adds a minimum-damage rule so high DEF cannot produce zero or negative damage forever. The exact minimum may be a fixed value or a small percentage of raw damage; this is not yet decided.

- Critical hits use a percentage chance.
- Dodge uses a percentage chance.
- Both chances require caps so progression cannot accidentally reach guaranteed dodge or exceed sensible limits.
- The order of checks is: validate target, roll dodge, roll critical hit, calculate damage, apply damage.
- Healing, elemental modifiers, damage types, and detailed defense scaling still require design.

The subtractive DEF formula is suitable for the first prototype, but it must be tested across large level and tier differences. If it becomes unstable, a ratio-based defense formula can replace it without changing the visible ATK and DEF stats.

## Rewards and Idle Progress

- Each enemy definition has its own Gold Coin drop amount.
- Each enemy definition has material drop entries and drop rates.
- Enemy drops remain pending throughout all 3 subwaves of the current wave.
- Clearing a subwave preserves its generated drops in the pending wave-reward state but does not yet add them to the player's inventory.
- Clearing the entire wave atomically grants all pending Gold Coins, materials and equipment from that wave.
- If the player is defeated or otherwise abandons the wave, all of that wave's pending drops are discarded.
- Offline/idle rewards accumulate for at most **5 hours**.

Idle rewards use the player's current infinite-wave farming profile. That profile is derived from the highest cleared main stage. Offline progress should calculate rewards from this profile rather than simulating every individual battle.

Enemy-by-enemy random rolls should not create excessive variance in multi-hour offline rewards. The eventual reward calculation may use expected drop values while active combat still performs normal drop rolls.

## Feature Unlocks and Tutorial

- New systems unlock gradually as the player clears stages.
- After a stage unlocks a feature, the game presents a short guided walkthrough for that feature.
- Tutorials should teach one action at a time and should not interrupt an active combat decision.
- The unlock table and exact stage numbers will be designed after the feature list is stable.

## Elements

Elements are included in the first prototype.

The prototype should begin with a small elemental set and one simple interaction model. Complex reaction chains should wait until the normal damage, targeting, and skill systems are proven readable.

## Buffs, Debuffs, and Status Effects

Detailed effect rules will be designed together with the first hero skills. The underlying architecture will still need to support:

- source and target;
- duration;
- stacking rule;
- refresh behavior;
- periodic effects;
- removal on death or wave transition;
- tags for immunity and cleansing.

## Decisions Still Needed

- What minimum-damage rule should the subtractive DEF formula use?
- What are the critical-hit and dodge caps?
- Which initial elements exist, and what is their simplest interaction model?

