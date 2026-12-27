# First vertical slice

One portrait forest-road stage. Start with the five distinct heroes in the [starter roster](../prototype/starter_roster.json), with Active Skill auto-cast on for each hero. Players can turn it off and cast manually. Heroes find their own front, middle or back positions.

| Hero | Active | Automatic | Passive |
| --- | --- | --- | --- |
| Rowan, sword guard | Shield Bash hits the closest foe for 1.8× ATK, 8s cooldown | Second Wind heals 15% Max HP the first time Rowan drops below half HP each wave | Oak Guard grants Rowan +10% DEF |
| Fern, lance fighter | Sweeping Thrust hits up to two nearby foes for 1.4× ATK each, 9s | Quick Jab hits the current target for 0.6× ATK every third basic attack | Long Reach grants Fern +10% basic attack range |
| Ember, fire mage | Fireburst hits up to three clustered foes for 1.3× ATK each, 10s | Spark hits the current target for 0.7× ATK every fourth basic attack | Kindling grants Ember +10% damage on fire-tagged hits |
| Wren, archer | Piercing Shot hits one target for 2× ATK, 9s | Double Shot adds a 0.5× ATK hit every third basic attack | Steady Hand grants Wren +5 percentage points of crit chance |
| Briar, healer | Mend heals the living ally with the lowest HP percentage for 25% of their Max HP, 10s | First Aid heals the first ally to drop below 35% HP each wave for 10% of their Max HP | Field Care grants the squad +5% healing received |

Attack counters and once-per-wave triggers reset between waves. Healing requires an injured living target. All numbers are provisional. Ember's Fireburst and Spark carry a fire tag. Elemental reactions remain deferred.

## Encounters

The three enemy designs are a melee raider, an archer, and a mounted lancer as the cavalry boss. Reuse a stronger melee raider as the third regular enemy variant to reconcile the requested three regular types with the two regular designs listed. Groups below use R for raider, V for veteran raider, and A for archer. Use the same art for both raider variants with a readable palette cue.

| Wave | Subwave 1 | Subwave 2 | Subwave 3 |
| --- | --- | --- | --- |
| 1 | 2R | 3R | 2R + V |
| 2 | 2R + A | 2A + R | V + 2A |
| 3 | 2V | 2R + 2A | 2V + A |
| 4 | 2V + 2A | 3R + 2A | 2V + 3A |
| 5 | 2R + 2A | 2V + 2A | Mounted lancer alone |

Use a provisional 60 seconds per wave. Clear wins simultaneous defeat, rewards commit on wave clear, and heroes revive at full HP with cooldowns ready for the next wave. On defeat, use a weaker repeatable group of two raiders and offer Continue Main Stage. For this slice retry the failed wave at subwave 1.

## Progression and scope

- One equipment slot in the slice, Weapon, with sword, lance and bow recipes. Give the two staff users fixed starter weapons. Armour and staff recipes follow later.
- Forge uses Gold Coins and iron ore. Reforge uses Gold Coins and a green gemstone, previews a bounded candidate, and allows Accept or Decline. Accept raises item level once. Decline leaves the item as it was and consumes the paid resources. Use one test tier with a level-5 item cap. Merge and Reset are outside the slice.
- Start heroes at level 1. One Experience Scroll plus 20 Gold Coins grants one test level, up to a slice cap of 5. For the first tuning pass, add 8 Max HP, 2 ATK, 1 DEF and 0.25 SPEED per level. The full-game cap design remains 100 plus duplicate progression. Keep skills at level 1 in this slice.
- Populate the placeholder wallet from the roster data. Award Gold Coins and iron ore on wave clear, with Experience Scrolls on selected waves.
- Use a versioned local JSON snapshot with one writer. [LocalSaveRepository](../prototype/local_save_repository.gd) provides the storage component. Gameplay must still integrate transaction IDs, checkpoint data, and reward claims. Prototype profile data is separate from future production accounts.
- Skip payments, final gacha, Base decoration, and final art.

## Attack art

Use frame-by-frame sprite sheets. The built-in image generator produced [hero-attacks-draft.png](../assets/prototype/hero-attacks-draft.png) from an original bright storybook pixel-art prompt. The five rows are sword guard, spear fighter, fire mage, archer, and healer. Each row goes ready, wind-up, strike or release, follow-through, recover. Slice and align foot anchors manually. Some effects straddle cells and need cleanup before import. No animation frames are wired into Godot yet.
