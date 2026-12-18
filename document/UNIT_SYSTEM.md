# Unit (Hero) System

> Status: early design draft. Confirmed rules are separated from questions that still require design and balance work.

## Purpose

Heroes are the player's collectible combat units. The player recruits heroes through the gacha system, develops them over time, and forms a squad of five heroes for battle.

The system should give every hero a clear combat identity without requiring excessive manual control in an idle battle.

## Confirmed Core Rules

- Heroes are recruited through the gacha system.
- The active squad contains five heroes.
- Battles use a left-to-right side view suitable for 2D character sprites.
- The battlefield has front, middle, and back combat zones.
- Heroes automatically move toward the appropriate zone according to their combat behavior; the player does not manually assign formation slots.
- Every hero has three skill categories:
  - one cooldown-based **Active Skill**;
  - one **Automatic Skill**, cast automatically when its condition is met;
  - one **Passive Skill**, which provides a persistent buff or other passive effect.
- Skills can be upgraded by spending resources.
- Pulling a duplicate of an owned hero increases that hero's:
  - maximum unit level;
  - maximum skill level.

## Combat Roles

The initial role structure is:

- Tank
- Melee damage
- Ranged damage
- Support
- Healer

Hybrid heroes may be introduced later, but each hero should still have one clearly communicated primary role.

## Battlefield and Automatic Formation

Combat is presented from the side and progresses horizontally. The player squad and enemies enter from opposite sides of the battlefield.

The player does not place heroes into fixed formation slots. Instead, every hero has combat behavior that causes them to seek an appropriate relative position:

- **Front:** tanks and short-range melee heroes generally operate closest to the enemy.
- **Middle:** medium-range attackers, flexible damage dealers, and some support heroes generally operate behind the front line.
- **Back:** long-range attackers, healers, and vulnerable support heroes generally maintain the greatest distance.

Front, middle, and back are behavioral zones rather than permanently occupied grid cells. A hero may move when its target moves, its preferred attack range is invalid, the front line collapses, or a skill changes its position.

The exact movement, spacing, collision, and target-selection rules will be designed when unit combat implementation begins.

### Design Requirements for Later Implementation

- Heroes should preserve readable spacing and avoid visually stacking on top of one another.
- A back-line hero should advance when necessary rather than becoming unable to attack after the front line moves.
- When a front-line hero is defeated, the remaining squad should reform smoothly instead of teleporting abruptly.
- A hero's preferred zone and attack range should be separate concepts. This allows unusual designs such as a durable ranged front-liner or a mobile melee hero that returns to the middle line.
- Movement should support skill behavior without becoming a separate system the player must constantly manage.

## Skill Roles

### Active Skill

The hero's main cooldown-based ability. It should be the most visible expression of the hero's combat identity.

The player can toggle auto-cast on or off:

- **Auto-cast on:** the hero attempts to use the Active Skill whenever it is ready and its casting requirements are satisfied.
- **Auto-cast off:** the skill remains ready until the player activates it manually.

The auto-cast preference should persist between waves and screens. Whether it is stored separately for each hero, squad slot, or skill loadout will be decided when squad presets are designed.

Auto-cast must use the same targeting and validation rules as manual casting. If no valid target exists, the skill remains ready instead of wasting its cooldown.

### Automatic Skill

The hero casts this without player input when a defined trigger is satisfied. Possible triggers include:

- after a number of basic attacks;
- when an enemy enters a particular state;
- when the hero or an ally falls below a health threshold;
- at the beginning of a wave;
- after dodging, receiving damage, or defeating an enemy.

The trigger should be explicit in the skill description so players can understand and build around it.

### Passive Skill

A persistent effect that does not require casting. It may affect the hero, selected allies, the entire squad, or particular unit and elemental categories.

Examples include increased ATK, defensive protection, elemental bonuses, cooldown support, healing bonuses, and conditional squad buffs.

Passive buffs need stacking rules. Each effect should eventually declare whether multiple copies stack, use the strongest value, or belong to a non-stacking category.

## Hero Progression

Hero progression currently has three related tracks:

1. **Hero level** — raises the hero's normal combat stats according to that hero's stat-growth rates, up to the current level cap.
2. **Skill level** — improves individual skill values up to the current skill-level cap.
3. **Duplicate progression** — raises the maximum hero and skill levels available to that hero.

Each of the hero's three skills is upgraded independently.

## Hero Stats and Level Growth

Every hero has:

- a current level;
- a maximum level determined by duplicate progression;
- base values for their normal combat stats;
- a growth value for each stat.

The base value represents the hero's stat at level 1. The growth value determines how much that stat increases for every additional hero level.

For the initial design, hero stats use simple linear growth:

```text
stat_at_level = base_stat + growth_per_level * (level - 1)
```

Example:

```text
Base ATK:        100
ATK growth:        5 per level
Hero level:       10

ATK at level 10 = 100 + 5 * (10 - 1) = 145
```

This calculation produces the hero's level-derived stat before equipment, passive effects, buffs, and other combat modifiers are applied.

Base stats and growth values should both express hero identity. For example, a tank may start with high DEF and gain DEF quickly, while a ranged damage hero may have lower starting durability and stronger ATK growth.

The exact stat list, growth values, rounding rules, and whether growth remains linear at very high levels will be decided during combat-stat design. The initial implementation should prefer linear growth because it is easy to understand, preview, and balance.

Pulling a duplicate should increase potential rather than instantly granting all of that potential. The player still spends ordinary progression resources to reach the newly unlocked caps. This preserves the value of both duplicates and normal play.

## Duplicate Handling

When the player pulls a duplicate hero:

1. The duplicate is converted into hero-specific progression credit.
2. That credit advances the hero's duplicate progression rank.
3. The new rank raises the hero-level cap and skill-level cap according to data defined for that rank.
4. The hero's current levels do not automatically increase unless explicitly granted as an additional reward.

Using hero-specific credit is safer than retaining duplicate hero objects in the inventory: it avoids accidental consumption and makes partial progress toward later ranks possible.

The system should define a useful reward for duplicates received after a hero reaches the final duplicate rank. This is not yet decided.

## Important Safeguards

- A newly recruited hero should be usable without duplicates. Duplicates increase long-term potential rather than completing a broken or incomplete base kit.
- The three skills should exist at the first copy unless a future design explicitly introduces an additional unlock system.
- Duplicate ranks should not add too many unrelated bonuses. Their primary purpose is raising progression caps.
- Skill upgrade costs and hero-level costs should remain separate enough to create meaningful choices, but should avoid an excessive number of currencies.
- The interface must preview exactly what the next duplicate rank unlocks.
- Gacha probabilities, guarantees, pity rules, premium prices, and duplicate requirements must be data-driven rather than embedded in UI or combat code.

## Suggested Data Boundary

Static hero definitions should contain:

- hero identity, presentation, role, element, and weapon type;
- level-1 base stats and per-level growth values;
- references to the three skill definitions;
- level-cap and skill-cap values for each duplicate rank.

Player-owned hero state should contain:

- whether the hero is owned;
- current hero level;
- current level of each skill;
- duplicate rank and any saved duplicate credit;
- equipped items and squad assignment.

Skill definitions should describe targeting, trigger or cooldown, effect values by level, and combat tags. Combat code should execute these definitions; UI should only display them and issue player commands.

## Questions to Resolve Later

- Does each duplicate immediately advance a rank, or do later ranks require multiple copies?
- Which resources pay for hero levels and skill levels?
- Does duplicate rank unlock anything besides higher caps?
- What happens to duplicate pulls after maximum duplicate rank?
- Are heroes assigned fixed weapon types and elements?
- Can passive squad buffs stack when multiple heroes provide similar effects?
- Do benched heroes provide any account-wide or base-related benefits?

## First Prototype Scope

For the first playable version:

- use a small roster;
- give each hero exactly one Active, one Automatic, and one Passive skill;
- use a single duplicate rank for testing;
- make that rank raise both the hero-level cap and all three skill-level caps;
- use placeholder resources for hero and skill upgrades;
- postpone final gacha probabilities, pity, monetization, and excess-duplicate conversion.

This is enough to validate whether the three-skill structure creates distinct heroes before introducing the full collection economy.
