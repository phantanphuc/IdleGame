# Forge System Design

Version: 0.1  
Date: 2026-12-09  
Status: Core design discussion

## 1. Design goal

Forging should let players create the weapon type they want and then develop that individual item through a sequence of meaningful, resource-consuming reforge decisions. Every accepted reforge increases the item's total growth, but the resulting distribution may be unfavorable for a particular build.

## 2. Forge

The player chooses a weapon type and crafts it using:

- Gold Coins.
- Ores, Gemstones and Enchanting Materials dropped by enemies or earned from stages, including materials such as Gold Ore and Silver Ore.
- Potentially two lower-tier items as an alternative ingredient path.

The forged item receives:

- Base Max HP, ATK, DEF and/or SPEED values according to the equipment definition.
- Two fixed special-affix types.
- Tier, current level and maximum level.

The player may eventually be able to influence or choose special-affix types by paying additional resources. Exact recipes, costs and tier rules are deferred.

The term `Gold Coins` refers to ordinary currency, while `Gold Ore` refers to a crafting material. These names must remain distinct in the interface.

## 3. Equipment boundaries

Each hero currently has exactly two equipment slots:

- **Weapon**
- **Armour**

More slots may be added later, but the first version should implement only these two.

Every hero has a fixed weapon type and may equip only matching weapons. For example, a sword user cannot equip a bow. Armour compatibility is unrestricted for now unless a later armour-type system is deliberately introduced.

Equipment belongs to and remains equipped on the hero when that hero moves into or out of a squad. Changing squad composition does not unequip, transfer or otherwise modify equipment.

Equipment may eventually grant behavior beyond numerical stats, such as triggered effects or skill modifications. This is deferred. The data model may reserve optional effect references, but the first implementation should not execute equipment effects.

## 4. Core stats

- Max HP
- ATK
- DEF
- SPEED

SPEED may provide a small increase to attack speed and dodge. Diminishing returns, contribution weights and caps will be calibrated later.

## 5. Special affixes

Current examples include:

- Healing power
- Critical rate
- Critical damage
- Cooldown reduction

More affixes may be added later. A weapon has two special-affix slots. The affix types are fixed during normal reforging, although their values may participate in reforge growth rolls.

## 6. Reforge

Reforging is both the optimization action and the weapon's level-up process.

1. The player pays the reforge cost in Gold Coins plus the configured Ore, Gemstone or Enchanting Material.
2. A candidate set of percentage changes is generated.
3. The sum of the generated percentage changes must be at least 0%.
4. Individual stats or affix values may decrease.
5. The player may apply or discard the candidate.
6. Applying the candidate advances the weapon by one level.
7. Discarding the candidate loses the spent resources and leaves the weapon unchanged.

Example candidate:

```text
ATK                 +2%
DEF                 +1%
SPEED               -2%
Cooldown reduction  -4%
Critical rate       +6%
Total               +3%
```

The percentage sum measures the quantity of growth, not the candidate's usefulness for a specific character. For example, DEF +5% and ATK -4% is valid total growth of +1%, even if the distribution is undesirable for an attacker.

## 7. Growth calculation

Accepted reforge modifiers are cumulative but do not compound against the item's current value. They are always calculated from the item's original forged base values.

```text
current true value = base value × (1 + cumulative modifier)
```

Example:

```text
Base ATK:             10
Cumulative ATK gain:  +34%
True current ATK:     13.4
Displayed ATK:        rounded according to the UI rule
```

Internal modifiers should use stable fixed precision, such as integer basis points, while the UI may display rounded values.

### Equipment contribution and stat order

Equipment contributes to a hero's raw stats. The initial calculation order is:

```text
1. level_stat = hero_base + hero_growth_per_level * (hero_level - 1)
2. equipment_stat = sum of each equipped item's calculated current value
3. raw_stat = level_stat + equipment_stat
4. final_stat = raw_stat * (1 + sum of applicable percentage bonuses)
5. apply stat-specific caps and derive dependent values
```

An item's calculated current value already includes its accepted reforge growth:

```text
item_current_stat = item_base_stat * (1 + item_cumulative_reforge_modifier)
```

This order matters. For example, with 100 level-derived ATK, a weapon providing 20 ATK, and a +50% passive:

```text
raw ATK   = 100 + 20 = 120
final ATK = 120 * 1.50 = 180
```

If equipment were added after final percentage bonuses, the result would instead be 170. Defining one order prevents the same item from behaving inconsistently across combat, previews and offline calculations.

For the first prototype, bonuses affecting the same percentage stage are additive. Separate multiplicative modifier categories should be added only when a concrete skill or effect requires them.

## 8. Stat visualization

The item screen will use a normalized radar chart inspired by creature-stat displays. Core values must be normalized against appropriate tier limits before being plotted. Exact numerical values remain visible alongside the chart. During reforging, the current item and candidate should be visually comparable.

## 9. Stat bounds

Every reforgeable value requires lower and upper bounds so accumulated negative rolls cannot produce invalid values and one stat cannot grow without limit.

- A core stat must never reach zero or become negative.
- Each tier will define appropriate cumulative floors and ceilings.
- If a generated candidate crosses a bound, the generator should reroll or redistribute the invalid amount rather than silently clamping it and breaking the promised percentage total.

Exact limits are deferred until the stat model and tier structure are calibrated.

## 10. Tier and maximum level

Every tier has:

- A maximum weapon level.
- Maximum cumulative scaling.
- Stat and special-affix limits.

Illustrative ideas such as Bronze reaching 2× scaling and Silver reaching 5× scaling are not yet final. The reference point for each multiplier must be defined during tier balancing.

The player may obtain a higher-tier weapon by forging it directly or by merging eligible lower-tier items. The merge route exists so sustained progression cannot be blocked forever by acquisition luck.

### Confirmed merge rules

- A merge consumes exactly two items.
- The player explicitly selects one item as the primary item and the other as the consumed item.
- The UI must make those roles visually unmistakable before confirmation.
- Both items must have the same item type, such as two swords.
- Both items must be at their current tier's maximum level.
- The items may have different special-affix types and values.
- The resulting item preserves the primary item's stats; the consumed item's stats and affixes do not transfer.
- Equipped, favorited or locked items require appropriate protection against accidental consumption.

Each tier defines its own maximum item level. The promoted item's exact current level is still unresolved; defining only the new maximum does not determine where within that range the promoted item begins.

### How retained stats relate to new-tier limits

Promotion must distinguish three values:

- **current level** — the item's present progression position;
- **current stats** — the primary item's retained numerical power;
- **new-tier limits** — the higher ceilings that permit future reforges.

Example:

```text
Bronze maximum level: 10
Silver maximum level: 20
Primary Bronze sword: level 10, ATK 20
```

After promotion, retaining ATK 20 does not by itself answer whether the Silver sword is level 1, 10 or 11. If it becomes level 1 while retaining all previous growth, the meaning of item level becomes confusing. If Silver limits are not guaranteed to be at least as high as Bronze limits, retained modifiers could also be illegally clamped and make promotion weaker.

Recommended direction: use continuous level bands across tiers. The promoted item retains its numerical stats and accumulated modifiers, advances into the first level of the new tier, and receives a small guaranteed promotion gain.

```text
Bronze levels: 1–10
Silver levels: 11–20

Merge two eligible level-10 Bronze swords
→ primary becomes a level-11 Silver sword
→ primary stats and affix types are retained
→ guaranteed promotion growth is applied
→ levels 12–20 remain available for reforging
```

Every higher tier must have floors and ceilings compatible with every valid retained result from the previous tier. This guarantees that promotion never reduces power and still creates additional growth space. The continuous-level recommendation is not confirmed until reviewed.

## 11. Reforge reset

An unlucky or poorly developed weapon may be reset for another growth run.

Current proposal:

- Reset the weapon to level 1.
- Remove every accumulated reforge modifier.
- Preserve the weapon's identity, tier, original base values and special-affix types.
- Refund 25% of the resources spent on its accepted reforges.
- Previous discarded reforge costs are not refunded.

The exact refund scope and rounding rules require later definition. The reset must show the irreversible losses and expected refund before confirmation.

Reset and Merge can both appear to turn a developed item into a new progression starting point. Their UI, terminology and outcome presentation must be designed to communicate their different purposes clearly:

- Reset repeats growth within the same tier and refunds part of the invested resources.
- Merge consumes another maximum-level item to advance the primary item to a higher tier.

This distinction is a required later design task, not optional polish.

## 12. Backlog

### Max-level redistribution or polishing

Consider an optional max-level operation that redistributes cumulative growth without adding total power. This could rescue an unlucky weapon while preserving its earned total growth. It is not part of the current core direction because the full level-reset mechanic is simpler and creates a stronger consequence.

Revisit only after playtesting shows whether full resets are excessively punishing.

### Element interactions

Attacks may eventually have elements that interact for additional damage or effects. Elements belong primarily to the combat design. Their relationship to weapons and forging is deferred until basic sword, bow and magic combat works without elemental reactions.

## 13. Open decisions

- Exact tier structure and maximum levels.
- Reforge cost progression.
- Per-stat floors and ceilings.
- Reforge roll ranges and probability distributions.
- Whether higher levels provide larger or smaller percentage rolls.
- How special-affix values are weighted and bounded.
- Whether the 25% reset refund includes gold, materials or both.
- Whether reset refunds are calculated from historical costs or a deterministic tier-level table.
- Exact merge requirements and which item properties survive promotion.
- Whether to adopt continuous tier level bands and a guaranteed promotion gain.
- The exact promotion gain and new-tier starting level if continuous bands are not adopted.
