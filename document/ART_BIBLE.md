# Idle Game art bible

## Visual direction

Bright storybook fantasy. Use The Minish Cap as a mood reference for sunny colors, readable silhouettes, and playful proportions. Give Idle Game its own costumes, icons, landscapes, and interface. The first location is a forest road with pale grass, warm earth, leafy silhouettes, and a clear combat lane.

## Portrait screen and scaling

- Design at **360 × 640 logical pixels**. Treat 720 × 1280 and 1080 × 1920 as example device sizes. Keep the game portrait-only.
- Reserve the top **64 px** for stage, wave, and timer, the middle **336 px** for battle, and the lower **240 px** for hero controls and navigation. These are layout targets at the reference size.
- Respect device safe areas. On taller displays, put extra room into the battlefield and surrounding spacing. On shorter usable screens, trim decorative space first. Preserve access to all five hero controls and keep essential combat positions within view.
- Draw sprites at their native pixel size and display them at **2×** in the reference layout. Use nearest-neighbor sprite filtering. Use scalable UI text so labels remain readable across devices. Check sprite motion and sharpness on phones with non-integer scaling before finalizing the rendering setup.

## Characters and camera

**Sprite perspective** means which sides of the character you can see. Use a side-facing sprite with a slightly elevated three-quarter view. You can see a little of the top of the hair, shoulders, and feet, while the silhouette still reads in profile. Heroes face right and enemies face left. Mirror sprites where asymmetric details permit it.

Use compact characters about **2.5 to 3 heads tall**. Exaggerate heads, hands, and weapons enough to show each hero's role. Give the guard a broad shield, the spear fighter a long silhouette, the fire mage a distinct staff tip, the archer a curved bow, and the healer a rounded staff crest.

| Sprite | Native frame canvas | Visible body height | Reference display height |
| --- | --- | --- | --- |
| Hero | 48 × 48 px | 25–30 px | 50–60 px |
| Regular enemy | 48 × 48 px | 20–32 px | 40–64 px |
| Boss | 72 × 72 px | 38–46 px | 76–92 px |

Canvas size is the full animation cell, including transparent space for poses and weapons. Body height excludes swing trails, projectiles, and shadows. Keep a consistent foot anchor across frames. Use a small ground shadow to show where each unit stands.

The battlefield is a **slightly elevated side view**, with a short band of visible ground. Use small vertical offsets to separate silhouettes, while movement and formation read left to right. Keep decorative grass and foreground objects away from feet and HP bars. Use lower contrast behind combatants and save strong saturation for characters and effects.

## Frame-by-frame animation

Start with 4 idle frames, 6 walk frames, 5 basic-attack frames, 6 Active Skill frames, 2 hit-reaction frames, and 4 defeat frames per hero. Treat these as budgets. Hold poses for timing and reuse frames where readable. Establish a clear wind-up, impact pose, and recovery for each attack. Reuse hit sparks, dust and projectile effects across heroes. Build one guard, one enemy, and their attacks before producing the full roster.

The combat simulation provides the resolved outcome. The presentation shows the corresponding animation, impact flash, and damage number without applying a second hit.

## UI and icon language

Use cream panels, leaf-green accents, warm gold highlights, and deep ink for readable text. Reserve brighter colors for actionable controls and important feedback. Use compact pixel illustrations alongside a clear, scalable UI font. Keep tooltips and item names available wherever an icon stands alone.

| Category | Visual convention |
| --- | --- |
| Element | Small round badge with a unique silhouette and color. Fire uses an orange flame. Future elements get their own shape and label. Show the badge on the relevant skill. |
| Role | Shield for tank, crossed blades for melee damage, bow for ranged damage, pennant for support, and cross for healer. Use a neutral badge shape distinct from element badges. |
| Rarity | Use a border and a written label. Reserve stars or notches as a second cue when tiers are defined. Equipment tier labels stay explicit wherever promotion matters. |
| Resource | Gold Coins use a round stamped coin. Gold Ore uses an irregular rock with gold veins. Diamonds use a cut blue gem. Experience Scrolls use a rolled parchment with an upward arrow. Skill Scrolls use a rolled parchment with a spell seal. |

Draw icons on a **16 × 16 px** native grid as a starting point. Check silhouettes in grayscale and at actual phone size. Give interactive icons a larger touch area than the artwork itself.

## Battle readability budget

- Target **five heroes and up to five regular enemies visible at once**. For the first boss, use the boss alone. These are art and encounter targets for the prototype.
- Allow up to **two prominent effects** on screen at once. Use smaller sparks for other hits and combine overlapping floating numbers where possible. Keep all combat outcomes intact when presentation is simplified.
- Keep HP, the wave timer, and the five hero controls readable through combat. Avoid full-screen flashes or opaque effects over the squad. Keep the automatic positioning legible if multiple units converge.
- Test a crowded fight at the reference size and on a narrow phone. Check that you can identify the front line, spot the boss, read a hero’s HP, and find a ready Active Skill during overlapping attacks. If those checks fail, simplify the effects or reduce enemy density before shrinking sprites.
