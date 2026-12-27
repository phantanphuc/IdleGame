# Architecture test cases

These fixtures define expected behavior for the first Godot implementation. Numerical fixtures are examples for testing, not balance targets.

| Case | Setup and action | Expected result |
| --- | --- | --- |
| Stat order | Hero has 100 level-derived ATK, equipment grants 20 ATK, and passives grant +30% and +20% ATK. | Raw ATK is 120. Final ATK is 180. |
| Normal damage | Use ATK 100, skill multiplier 1.5, DEF 30, minimum damage 1, no dodge or crit. | Damage is 120. Calculation alone leaves HP unchanged. |
| Critical damage | Repeat the normal hit with a 2× critical multiplier. | Damage is 270. |
| Dodge and floor | Test a dodged hit, then a landed noncritical hit with DEF 200 and minimum damage 1. | Dodge returns 0. The landed hit returns 1. |
| Valid reforge | Base ATK 10, current cumulative growth +20%, accepted candidate adds +5 percentage points and passes all bounds. | Item ATK becomes 12.5 and item level rises once. |
| Reforge bounds | Inject a candidate above a tier ceiling, then a candidate below a stat floor. | Neither invalid candidate is offered or applied. Any replacement candidate stays within bounds and has a nonnegative percentage sum. |
| Decline reforge | Pay for a roll, then decline. | Cost remains spent. Item stats and level remain unchanged. |
| Wave reward duplication | Clear a wave with 30 pending Gold Coins, then reload and retry its completion using the same attempt ID. | The balance rises by 30 total and the checkpoint has advanced once. |
| Subwave checkpoint | Clear subwave 1 with pending loot, then close during subwave 2 and reopen. | Resume at the start of subwave 2 with the recorded HP, cooldowns, and pending loot. Wallet is unchanged until wave clear. |
| Squad change | Switch the active squad during subwave 2 with pending loot. | Same wave, subwave 1, new squad, fresh timer, and no pending loot from the interrupted attempt. |
| Forge interruption | Save a successful craft, then close before its animation finishes. | On reload, exactly one crafted item exists and the cost was deducted once. |
| Offline cap | Return after six hours with a rate of 2 Gold Coins per minute. | Grant 600 Gold Coins once for the eligible interval. |
| Wave recovery | Finish a wave with one defeated hero, damaged survivors, and skills still cooling down. | The next wave starts with all five heroes alive at full HP and cooldowns ready. |
| Simultaneous clear and defeat | Defeat the last enemy of subwave 3 on the same update as timer expiry or the last hero falling. | Clear the wave and grant its rewards once. If it was Wave 5, complete the stage. |

## Running the tests

Start with a small headless GDScript runner once the Godot project exists. Run calculations directly with fixed inputs. Inject dodge and crit outcomes and reforge candidates so failures are reproducible. Use a test save location for reload scenarios. Return a nonzero exit code if any assertion fails. The runner can execute the fixtures without a HUD, animations or production save data.
