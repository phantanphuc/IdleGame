# Persistence and Offline Progress

> Status: initial persistence contract for the local prototype. A future server-backed implementation must preserve the same gameplay-facing commands while becoming authoritative for economy operations.

## 1. Save ownership

The first version uses a local save. Server-backed persistence is deferred.

Gameplay code must not directly read and write files or contain `if local / else server` branches. It communicates through a persistence interface, for example:

```text
SaveRepository
├── load_profile()
├── commit_transaction(transaction)
├── save_checkpoint(checkpoint)
└── save_settings(settings)

Implementations
├── LocalSaveRepository
└── ServerSaveRepository        // future
```

A configuration flag may choose the implementation at application startup:

```text
persistence_backend = LOCAL | SERVER
```

This flag changes the adapter, not the rules. The loaded profile has one authoritative owner for the whole session; local and server repositories must never both modify the same economy state concurrently.

A future server version will additionally require authentication, server-authoritative timestamps and balances, globally unique transaction IDs, retry/idempotency handling, conflict rules, and an explicit one-time local-to-account migration. The interface reduces the rewrite, but a flag alone cannot provide those guarantees.

## 2. Saved data

The profile save contains:

- heroes, experience, levels, duplicate ranks, and skill levels;
- equipment instances, assignments, accumulated reforge growth, and refund-relevant spending;
- squad presets and the selected preset;
- highest cleared stage, current stage/wave/subwave checkpoint, and infinite-wave farming profile;
- hero HP, cooldown progress, and defeated state captured at the current subwave checkpoint;
- currencies and materials;
- per-preset Active Skill auto-cast preferences;
- Base buildings, decoration state, and active blessings;
- feature unlocks and tutorial progress;
- quests, claimed one-time rewards, and other claim states;
- last trusted logout timestamp;
- save schema version and save revision.

Calculated final stats, visual effects, projectiles, and other temporary presentation state are reconstructed rather than saved.

## 3. Checkpoints and active battle

- A stage contains 5 waves, and a wave contains 3 subwaves.
- Enemy rewards remain pending for the entire wave.
- Clearing a subwave writes the boundary state for the start of the next subwave but does not add its rewards to the player's inventory.
- The boundary state includes hero HP, cooldown progress, defeated heroes, the next subwave index, previously generated pending wave rewards, the wave-attempt ID, and all other persistent wave-level effects required to honor carry-over rules.
- If the application closes during combat, the current subwave restarts from its saved beginning checkpoint when the profile is loaded.
- Uncommitted rewards generated during the interrupted subwave are reconstructed from the saved deterministic wave/subwave reward seed rather than rerolled.
- Active projectiles, targets, animations, enemy instances, and effects that do not persist across the checkpoint are reconstructed for the restarted subwave.
- Clearing the third subwave atomically grants the complete pending wave reward, marks the wave-attempt ID as rewarded, clears the pending reward state, advances progression, and saves the next wave checkpoint.
- If the wave is lost or abandoned, its complete pending reward state is cleared without granting it.
- When a new wave begins, heroes revive and the wave-start state replaces the previous wave's combat checkpoint.

The save records stable encounter boundaries rather than attempting to serialize every frame of a live combat simulation. The rewarded wave-attempt ID and atomic grant prevent duplication, while the deterministic reward seed prevents force-closing to reroll drops.

## 4. Online and offline rewards

### Online

While the game is actively running, rewards are generated from enemies that are actually defeated. Enemy definitions provide Gold Coin amounts and material drop rates. Generated drops remain pending and become owned only when all 3 subwaves of the current wave are cleared.

### Offline

Every main stage defines an aggregate offline reward profile expressed as resources per minute. The current infinite-wave farming profile uses the profile associated with the player's highest cleared main stage.

```text
offline_minutes = min(valid_elapsed_minutes, 300)
reward[resource] = stage_rate_per_minute[resource] * offline_minutes
```

The current cap is **5 hours (300 minutes)**.

Offline rewards are calculated rather than simulated enemy by enemy. Fractional expected material rewards may be retained in fixed precision internally and rounded only when presented or committed according to the economy rule.

Online enemy drops and offline per-minute income must not run for the same elapsed interval. When the application enters a state treated as offline, record the start timestamp; when it returns, calculate the elapsed interval once and advance the timestamp atomically with the reward claim.

## 5. Commit before animation

Economy actions complete when the player confirms or presses the action button, not when their animation finishes.

The required order is:

```text
1. Validate requirements.
2. Construct the complete transaction result.
3. Deduct costs and grant results in memory.
4. Persist the complete transaction atomically.
5. Begin the animation and reveal the already-committed result.
```

If persistence fails, the gameplay action does not begin and the UI reports an error. An animation is never proof that a transaction succeeded.

Examples:

- **Forge:** spend Gold Coins/materials and create the equipment instance before the forge animation.
- **Gacha:** spend Diamonds, generate the pull result, apply duplicate progression, and save before the reveal animation.
- **Reward claim:** mark the reward claimed and grant its contents in one transaction before the presentation.
- **Merge/Reset:** apply the irreversible item changes and save before the result animation.
- **Reforge roll:** spend the cost, generate the candidate, and save it as a pending decision before showing it. If the game closes, reopening returns to the same Accept/Decline candidate.
- **Reforge Accept/Decline:** save the selected outcome immediately when the corresponding button is pressed.

Every economic transaction receives a unique transaction ID. The local implementation can use it for debugging and duplicate prevention; the future server implementation will use it to make retries idempotent.

## 6. Atomic local writes

The local repository writes complete transactions safely:

```text
1. Serialize the new profile to a temporary file.
2. Flush and validate the temporary file.
3. Preserve the previous valid save as a backup.
4. Atomically replace the primary save where the platform permits.
5. Advance the save revision only with the committed profile.
```

Save after completed economy actions and subwave boundary checkpoints, not after every dropped coin or individual field change. Pending wave rewards are granted to the inventory only by the atomic wave-clear transaction.

## 7. Save versioning

The root save contains separate integers:

```json
{
  "schema_version": 1,
  "content_version": 1,
  "save_revision": 42
}
```

- `schema_version` describes the serialized data structure.
- `content_version` records the compatible game-content/data release when needed.
- `save_revision` increases after every committed profile write and helps diagnose stale or duplicate writes.

Start the prototype at `schema_version = 1`. Never reinterpret an existing schema version after release.

## 8. Migration policy

Migrations are small, sequential and deterministic:

```text
v1 -> v2 -> v3 -> current
```

Rules:

- Keep one migration function for every version transition.
- Back up the original save before the first migration attempt.
- Migrate a working copy in memory and validate it before replacing the original.
- Each migration supplies explicit defaults for newly added fields.
- Do not delete unknown or retired player value without a documented conversion or compensation rule.
- Test every supported old-version fixture against the current version.
- If migration fails, preserve the original save and offer retry/recovery; never silently create a new profile.
- If the save's schema version is newer than the installed game understands, refuse to overwrite it and ask the player to update the game.
- Keep migration logic separate from normal load and gameplay rules.

Supporting every historical version indefinitely is unnecessary. Before removing an old migration path, first ship an intermediate release that upgrades active saves to a supported baseline.

## 9. Validation and recovery

After loading or migration, validate at minimum:

- non-negative currency and material balances;
- unique equipment IDs and valid ownership references;
- one equipment instance cannot be equipped by multiple heroes;
- hero and skill levels do not exceed unlocked caps;
- stage and wave values are within configured bounds;
- referenced definitions exist or have an explicit fallback/compensation rule;
- claimed one-time rewards cannot be claimed again;
- timestamps and offline elapsed time are within permitted bounds.

Maintain one known-good backup save for local recovery. Checksums can detect accidental corruption but are not security against deliberate save editing. Real-money and premium economy security requires a server-authoritative implementation.

## 10. Open decisions

- Exact local serialization format and optional compression.
- Platform-specific atomic replacement behavior on Android and iOS.
- Clock-manipulation policy for local offline rewards.
- When and how a local profile is linked or migrated to a future account.
- Whether offline rewards are automatically committed on return or first shown in a claim dialog.
