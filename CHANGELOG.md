# Changelog

## 0.2.4-NI — Adaptive Rune Economy

### Unholy
- Improved rune allocation and Blood Boil priorities for cleave and AoE.
- Prioritizes Blood Boil on available native Blood Runes at two detected targets.
- At three or more detected targets, available Blood and Death Runes favor Blood Boil over paired-strike fillers, while preserving higher-priority disease maintenance, Desolation, Death and Decay planning and runic power overflow protection.
- Contextual Blood Tap recommendations account for rune availability, health, cooldown and runic power.
- Preserves single-target, Frost and Blood priority logic.

### Interface
- Live ST/AoE indicator above the recommendation icon, with detected enemy estimate.
- Drag-resizable recommendation icon when unlocked.
- Improved recommendation refresh when the player uses a different ability.
- Existing HUD positions and settings are retained.

### Validation
- Tested in live Unholy dungeon and Icecrown Citadel reputation trash combat.
- Recommendations only; no automated spell casting or targeting.
- Full boss-encounter and broader Frost/Blood validation remain open.

## 0.2.3-beta-NI

### Disease-Driven Automatic AoE Detection
- Automatic Single-Target / AoE switching based on your own Pestilence disease-spread events.
- Tracks distinct enemy GUIDs instead of counting duplicate disease events.
- Handles disease applications, refreshes, removals and enemy deaths.
- Enables AoE at two detected targets and returns to Single Target after five seconds without multi-target evidence.
- Resets detection when combat ends.
- Displays the detected target estimate and active rotation mode in Combat settings.

### Unholy Improvements
- Blood Boil is preferred over Blood Strike at three or more detected targets, including builds with Reaping.
- Retains Desolation, disease maintenance and Death and Decay rune reservation priorities.

### Interface and Cleanup
- Removed manual Area damage (AoE) checkbox.
- Removed Summon Gargoyle recommendations, alert, settings and automatic runic power reservation.
- Preserved recommendation stability, existing rotation HUD and saved settings.
- No diagnostics UI.

### Validation
- Live Unholy dummy tests confirmed automatic switching in both directions, rotation adaptation and detected target counts.
- 206 automated assertions passed using mocked APIs and captured Combat Log replay.
- Beta: broader dungeon, raid and specialization validation remains open.
