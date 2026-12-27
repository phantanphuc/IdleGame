# Forest combat demo

Open the repository's `project.godot` in Godot 4 and press F5.

Five starter heroes fight through five waves of three groups each. Auto-cast starts on. Turn it off to time Active Skills yourself. Subwave clears carry health and cooldowns forward. A full wave awards the pending drops and restores the squad for the next wave. Defeat switches to repeatable farming. Continue Main Stage retries the failed wave.

`BattleSession` owns encounter state and damage. `GameRoot` advances the simulation and presents the result. The forest and enemies use simple drawn placeholders. Hero attacks use approximate slices of the existing draft sheet.

Wave rewards are tracked in memory for this build. Save integration, Automatic and Passive Skills, final movement animation, and equipment screens are later steps.
