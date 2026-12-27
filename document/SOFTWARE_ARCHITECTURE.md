# Software Architecture Draft

Version: 0.1  
Date: 2026-12-08  
Status: Discussion draft — no implementation decisions are locked

## 1. Purpose

This document records the current architectural direction for the fantasy idle squad RPG. It is intentionally provisional. The architecture should keep the project understandable, support the first combat prototype, and avoid designing systems that the game does not yet need.

The chosen engine direction is Godot 4. The working language recommendation is typed GDScript, but this remains to be confirmed.

## 2. Architectural principles

1. Game rules should not depend on visuals. Damage, targeting, cooldowns, equipment and rewards should be able to operate independently from animations, particles and UI.
2. Scenes compose objects; scripts implement focused behavior. Avoid large all-purpose scripts.
3. Godot Resources contain editor-authored definitions, not mutable runtime state.
4. Runtime state remains separate from persistent save data.
5. Systems communicate through narrow method calls and local signals. Avoid a global event bus.
6. Build a small vertical slice before extracting generalized frameworks.
7. Do not design for hypothetical multiplayer, servers or other out-of-scope features.

## 3. Conceptual domains

```text
Game
├── Application
│   ├── Startup
│   ├── Scene transitions
│   └── Session lifecycle
├── Combat
│   ├── Simulation
│   ├── Combatants
│   ├── Targeting
│   ├── Attacks and effects
│   ├── Waves
│   └── Rewards
├── Presentation
│   ├── Character views
│   ├── Animation
│   ├── VFX
│   ├── Audio
│   └── Camera
├── Progression
│   ├── Roster
│   ├── Equipment
│   ├── Refinement
│   └── Stat calculation
├── Economy
│   ├── Wallet
│   ├── Loot
│   └── Transactions
├── Persistence
│   ├── Save schema
│   ├── Serialization
│   └── Migrations
└── UI
    ├── Combat HUD
    ├── Squad
    ├── Equipment
    └── Forge
```

These are responsibility boundaries, not a requirement to create every directory, class or system at the beginning of development.

## 4. Godot object roles

### Nodes

Use Nodes for objects that exist in the scene tree or require Godot lifecycle behavior. Likely examples include the arena, combatant presentation, projectiles, animation controllers, VFX, audio, wave presentation, HUD and input handling.

### Resources

Use custom Resources for immutable, editor-authored definitions, such as:

- `UnitDefinition`
- `AttackDefinition`
- `SkillDefinition`
- `StatusEffectDefinition`
- `EnemyDefinition`
- `EquipmentDefinition`
- `StageDefinition`
- `LootTableDefinition`

Shared definitions must not contain current HP, cooldowns, equipment ownership, refinement levels or other mutable state.

### RefCounted or plain runtime objects

Use lightweight runtime objects for rules and mutable session state. Possible examples include:

- `CombatantState`
- `StatBlock`
- `DamageRequest`
- `DamageResult`
- `TargetQuery`
- `StatusEffectInstance`
- `EquipmentInstance`
- `WalletTransaction`

This separation should allow important rules to be tested without constructing a full scene tree.

## 5. Proposed combat separation

```text
UnitDefinition
      ↓ creates
CombatantState ← combat rules → DamageResult
      ↓ observed by
CombatantView → animation, sprite, VFX and audio
```

A combatant may eventually be represented by:

- `CombatantState`: mutable combat data such as HP, team, logical position, target, cooldowns and active effects.
- `CombatBrain`: selects targets and actions.
- `AttackExecutor`: resolves an attack definition.
- `CombatantView`: presents movement, attacks, damage and knockout reactions.

The arena or battle session owns the current combat encounter. Candidate responsibilities include the combat clock, combatant registry, targeting, wave lifecycle, rewards and presentation coordination. These responsibilities do not all need to become separate Godot Nodes.

## 6. Attack model hypothesis

Sword, bow and magic attacks may share the following lifecycle:

```text
Select target
→ Validate range
→ Approach if required
→ Wind-up
→ Resolve
→ Recovery or cooldown
```

Their resolution remains distinct:

- Sword: close-range hit or arc.
- Bow: projectile with an impact.
- Magic: delayed area impact, projectile or persistent area.
- Healing: ally selection followed by a beneficial effect.

Do not build a universal visual ability editor initially. Implement a few concrete attacks, observe their genuine common behavior, and generalize only afterward.

## 7. Ownership rules

- The battle session owns the active battle.
- A combatant state owns one fighter's mutable combat state.
- The wave controller owns spawning and wave completion.
- The reward service grants each reward exactly once.
- The wallet is the only authority allowed to change currency totals.
- The inventory is the authority for equipment instances and ownership.
- UI displays state and sends requests; it does not calculate costs or combat power.
- Presentation does not decide whether an attack succeeds.
- Persistence does not contain balancing rules.

## 8. Communication rules

Use direct method calls for commands or requests, for example:

- `request_attack(target)`
- `apply_damage(request)`
- `try_spend(cost)`
- `equip(item_id, unit_id)`

Use signals to announce completed state changes, for example:

- `health_changed`
- `combatant_defeated`
- `wave_started`
- `wave_completed`
- `currency_changed`
- `equipment_changed`

Working rule: methods ask something to happen; signals announce that something has happened.

## 9. Global state

Start with zero Autoloads. Keep one persistent `GameRoot` scene and have it create one `GameSession`. The session owns the player profile, the chosen save repository and progression services. The battle controller owns the live battle session. Screens receive the state and actions they need from the root. If audio later needs a lifetime beyond the root scene, consider an AudioManager Autoload then.

### First scene tree

```text
GameRoot (Node)
├── BattleHost (Node2D)
│   ├── BattleController
│   └── BattleView
└── Interface (CanvasLayer)
    ├── ScreenHost (Control)
    └── OverlayHost (Control)
```

ScreenHost switches between Title, Home/Battle HUD, Dungeon, Team, Forge, Base and Shop. A full view covers or hides the battle presentation while leaving BattleController running. OverlayHost handles dialogs such as quests, offline claims, battle results and confirmations. Battle starts when a profile is ready. The Draw.io file describes the player-facing navigation. This tree describes which Godot nodes stay alive as the player navigates.

### First-pass content Resources

A schema lists the fields each reusable content template needs. These are starter fields, with balance values and detailed status-effect rules deferred.

| Resource | Starter fields |
| --- | --- |
| SkillDefinition | Stable ID, activation kind, cooldown, targeting, element, effects by skill level |
| EnemyDefinition | Stable ID, base stats, attack range and timing, skill references, Gold Coin amount, material drop rates |
| StageDefinition | Stable ID, five wave definitions with three enemy groups each, wave timer, offline resource rates per minute |
| EquipmentDefinition | Stable ID, slot, weapon type where applicable, allowed stat rolls and affixes |

Multiple instances can reference one shared definition. Current HP, cooldowns, item rolls and item level live on runtime instances. Saves reference shared definitions by stable ID.

## 10. Explicitly avoided architecture

- Entity Component System for the initial game
- Dependency-injection framework
- Universal service locator
- Global event bus
- Behavior trees for the first enemies
- Generic node-based ability editor
- Networking-ready infrastructure
- Premature multithreading
- Deep character-class inheritance
- One enormous `GameManager`
- Saving entire scene trees

## 11. Architecture milestones

### Version 0.1 — Combat toy

Design only the battle lifecycle, combatant state, targeting, three attack styles, damage, defeat, waves, one-time rewards, presentation events, reset and cleanup.

### Version 0.2 — Vertical slice

After combat is validated, consider active and passive skills, status effects, squad configuration, character definitions, stage definitions and basic persistence.

### Version 0.3 — Progression

After the vertical slice, consider wallet transactions, inventory ownership, equipment instances, stat calculation, refinement, forge mastery and save migrations.

## 12. Open architectural decisions

The following recommendations are not locked:

- Typed GDScript as the project language.
- Fixed-tick combat rules with interpolated presentation versus ordinary frame/timer-driven combat.
- Constrained formations or lanes versus unrestricted continuous movement.
