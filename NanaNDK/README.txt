NanaNDK 0.2.4-NI
NanaN & Iris (N&I)
PLAY SMARTER. HIT HARDER.
World of Warcraft: Wrath of the Lich King 3.3.5a (build 12340, Interface 30300)
Adaptive Rune Economy - Unholy AoE.
Validated in live Unholy dungeon and ICC reputation trash combat.
Full boss encounters and broader Frost/Blood validation remain open.

INSTALL
1. Exit WoW completely, or log out before replacing addon files.
2. Copy your existing Interface/AddOns/NanaNDK folder somewhere outside AddOns.
3. Extract the NanaNDK folder into Interface/AddOns. Keep exactly one NanaNDK folder;
   the .toc must be at Interface/AddOns/NanaNDK/NanaNDK.toc.
4. Keep WTF and SavedVariables/NananUdkDB intact. The saved-variable name and
   all existing keys are unchanged. Re-enter WoW and select your specialization.
5. Rollback: exit WoW, restore your previous NanaNDK folder.
   No SavedVariables reset is required.

DISEASE-DRIVEN AUTOMATIC AOE DETECTION
AUTOMATIC AOE AND ADAPTIVE RUNE ECONOMY
- Automatic ST/AOE detection based on your own Pestilence disease spread.
  Apply both diseases and cast Pestilence manually to initiate detection.
  Unique GUIDs with active disease evidence are counted, not individual
  disease events. Two detected targets enable AOE. The initial collection
  window is 750 ms; loss of multi-target evidence for five seconds returns
  to ST. Combat exit or a zone change resets detection immediately.
  Periodic disease ticks alone do not renew or create evidence.
- Combat options: the manual Area damage checkbox has been replaced with
  a read-only automatic rotation/status label. No mode switching required.
- Unholy Adaptive Rune Economy:
  At 2 detected targets, prioritize native Blood Rune Blood Boil.
  At 3+ targets, prioritize Blood Boil using native or Death runes
  before paired-strike fillers. Maintain Desolation and diseases,
  prevent RP overflow, and reserve runes for near-term DnD.
  Blood Tap is a contextual recommendation, never an automatic cast.
  It is conservative about health, RP, cooldown and Blood rune recharge.
  Target TTD is not treated as pack TTD; a dying target in a large pack
  does not prevent useful AoE. Frost, Blood and ST priorities unchanged.
  Configured recommendation stabilization is preserved; any player spell
  cast releases the hold. A still-valid Blood Boil can remain stable when
  evidence changes from 3 to 2 targets.
- Live combat status above the recommendation icon: ST or AoE (estimated count).
- Unlock the rotation icon and drag the lower-right corner to resize it.
- Diagnostic recording is disabled in this public build. Existing saved
  settings and previous local trace data are retained.
- Summon Gargoyle is entirely player-managed: no recommendation, alert,
  checkbox, snapshot logic or automatic RP reservation. Legacy saved
  coordinates are retained to preserve the Blood defensive alert position.
- Limitations: disease evidence is not an exact census of enemies within
  Blood Boil radius. Enemies not hit by Pestilence cannot be inferred;
  sustained combat with distant diseased enemies may affect the estimate.
  Full boss encounters and other specializations need broader validation.

EXISTING ENGINE FEATURES (from 0.2.2)
- Recommendation stability: 500 ms by default, configurable 0-1000 ms in
  100 ms steps. The displayed action stays for that interval only while
  usable. Player cast success releases the hold; target/range changes,
  immunity, pause and invalid actions bypass it. A brief post-cast settling
  window avoids holding a stale recommendation before resource updates.
- Unholy AOE: prioritize owned disease setup/spread and DnD, with RP-cap
  prevention. Ranged AOE may
  open with DnD instead of consuming the last Frost rune on Icy Touch.
  Rune reservation looks up to 3 seconds beyond the current GCD, allowing
  other spenders when enough runes remain for DnD. Wait briefly (up to
  350 ms beyond the current GCD) for imminent DnD; the existing ST paired
  strike waiting behavior is unchanged. Does not fabricate ready runes.
- DnD at range: supported in AOE (Unholy/Blood), and in Unholy single target
  when enabled, clearly outside melee for at least 600 ms, at least five
  runes available and the other usability checks pass. No automatic ground
  placement or movement detection. High-threat ground AoE is situational;
  choose placement and consider target movement/aggro before casting.
  Range is inferred conservatively from known positive Icy Touch / Death
  Coil range, not coordinates or a ground-target range API.
- Horn of Winter: still generates RP with its buff active, but avoids
  starting a GCD when a relevant rune spell is forecast to become usable
  within the next GCD (1 s with Unholy Presence, otherwise 1.5 s, a small
  margin, and remaining current GCD).
- Sudden Doom: removed the disabled checkbox altogether; the old saved
  key, if present, is ignored. No automatic cast code is added.
- Both new settings persist in the existing NananUdkDB. Existing HUD anchors remain untouched.

PREVIOUS ENGINE FEATURES
- Unholy: disease durations, native and Death Runes, Desolation and runic power management.
- Frost: Killing Machine favors Frost Strike or Howling Blast, not Obliterate;
  Rime supports free Howling Blast. Annihilation and supported glyphs matter.
- Blood: keeps the existing survival focus; improved Death Strike, Rune Strike,
  blood rune spending, and RP handling. Not a separate Blood DPS simulator.
- All specs: target validity, per-spell range, known ability, resources,
  cooldown, own disease tracking; Horn of Winter fills idle GCDs.
- Shown only when a viable recommendation exists. A global cooldown can show
  the next action before it finishes. The icon hides when no action is suitable.
- Known immunity/reflect buffs suppress offensive recommendations. Observed
  REFLECT temporarily suppresses recommendations for that target; IMMUNE only
  suppresses the failed spell temporarily. Not a universal boss-mechanic detector.
- Low-health TTD estimate uses a sustained health-loss history, resets after
  target changes/heals; skips disease refresh if predicted time <= 3 seconds.
  Does not predict boss scripted phase timers or DBM timers.
- Automatic AOE and optional AMS (OFF by default).
- Rotation, boss warning and Blood defensive HUD anchors retained.
  In 3.3.5a, Sudden Doom triggers Death Coil itself.

GRAPHICAL OPTIONS
Esc > Interface > AddOns > NanaNDK > Combat options
(or select the Combat subcategory below NanaNDK).
- Automatic rotation: read-only mode and detected target estimate.
- Suggest Anti-Magic Shell (DPS): optional Unholy/Frost prompt; Blood retains
  its existing defensive alerts.
- Pause rotation recommendations: checked to pause; uncheck to resume.
- Ranged Death and Decay (Unholy single target): optional, enabled by default.
- Recommendation stability: 0 ms (off) to 1000 ms; default 500 ms.
- Reset combat modes: return to single-target, AMS off and rotation active;
  restore the default stability and ranged DnD settings.
AOE detection, AMS and pause are session-only. AoE and pause reset at combat end. Stability
and ranged DnD are saved. Existing saved settings and HUD layout are retained.

OPTIONAL LEGACY SHORTCUTS
/nanan          existing options
/nanan aoe      display current automatic mode (legacy command)
/nanan st       display current automatic mode (legacy command)
/nanan ams      toggle optional AMS recommendation (session, default OFF)
                Only after two recent known periodic raid-magic ticks:
                Sindragosa Frost Aura / Halion Dusk Shroud. Do not stand in
                avoidable damage. AMS is not a guaranteed RP fill.
/nanan hold    pause recommendations (does not stop combat or autoattacks)
/nanan resume  resume recommendations; hold also resets when combat ends.

TEST STATUS
206 assertions passed with mocked APIs and replayed Combat Log captures
from build 12340, including five distinct GUIDs, single-target casts,
instant aura removal, simulated two-target detection and continuous-combat
ST fallback. The integrated addon was tested in-game on Unholy: automatic ST/AOE
switching in both directions, rotation adaptation and detected target count
were confirmed. Adaptive Rune Economy was subsequently tested in live
Unholy dungeon and Icecrown Citadel reputation trash combat. Full boss
encounters and broader Frost/Blood validation remain open.
Report unexpected recommendations with specialization and encounter details.
Recommendations only; no automated spell casts or targeting.
