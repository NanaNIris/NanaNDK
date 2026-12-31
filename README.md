![NanaNDK — NanaN & Iris](NanaNDK-banner-840.png)

# NanaNDK — NanaN & Iris

## PLAY SMARTER. HIT HARDER.

**Adaptive Death Knight Combat Assistant for World of Warcraft: Wrath of the Lich King 3.3.5a**

**Disease-Driven Automatic AoE Detection**

NanaNDK uses your own disease-spread events in the Combat Log to adapt its recommendations to single-target and multi-target combat. One icon, contextual priorities, and no manual AoE mode switching.

### Highlights

- **Automatic ST/AoE switching:** after Pestilence spreads your diseases, distinct enemy GUIDs determine the active mode. Two detected targets enable AoE; when multi-target evidence is lost for five seconds, ST resumes.
- **Dynamic Unholy Blood Boil priority:** preferred over Blood Strike at three or more detected targets, subject to disease maintenance, Desolation, rune availability and Death and Decay reservation.
- **Adaptive combat priorities:** disease duration, runes, runic power, cooldowns, range and known procs.
- **Stable recommendations:** adjustable display stability without holding an unusable spell.
- **Three specialization modes:** Unholy, Frost and Blood, plus automatic specialization detection.
- **Raid awareness:** warnings for selected detectable mechanics and temporary suppression for known immunity or reflection.
- **Minimalist UI:** configurable rotation icon, automatic mode status, and Blood defensive alerts.

### Installation

1. Download `NanaNDK.zip` from Releases.
2. Exit WoW and keep a backup of your existing NanaNDK folder outside AddOns.
3. Extract the archive and place the included NanaNDK folder inside `Interface/AddOns`.
4. Verify the addon folder is `Interface/AddOns/NanaNDK`.
5. Launch WoW, enable NanaNDK and open its options through Interface > AddOns.

The original 3.3.5a client (build 12340, interface 30300) is the target. Existing saved settings are retained.

### Usage

On a single target, follow the normal recommendations. On groups, apply your diseases and cast Pestilence once to initiate detection. After multi-target evidence is captured, the addon switches automatically. No AoE checkbox is required. Summon Gargoyle and ground-target placement are entirely player-controlled.

### Beta status

Automatic switching in both directions, target counts and rotation adaptation were confirmed in live Unholy dummy testing. Detection estimates targets from disease evidence, not physical proximity; it cannot detect every nearby enemy before Pestilence. Frost and Blood retain their existing priority logic with automatic mode selection, and need broader in-game validation. No automated casts or targeting.

### Credits

NanaN & Iris — N&I

*Less distraction. Better decisions. More damage.*
