# Changelog

## 1.0.0 — 2026-12-07

First stable release, published on [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670). The GitHub release uses the same eight runtime files (manifest 13).

### Player-facing changes

- Automatically renew offensive and counterspy missions with independent per-spy controls.
- Assign a mission normally, then toggle repeat in the overview or with the unit-panel gear. No extra assignment checkboxes.
- Turning repeat off keeps the current mission. Pause for promotions, escape, travel and invalid targets.
- Preserve existing SpyRepeat save settings. In-game text: Simplified Chinese and English; Workshop copy: 12 languages.
- Multiplayer and hotseat are not currently supported.

### Implementation and regression details

- Keep the native main actions right aligned, with left-to-right order: '+' | repeat gear | existing actions. Move only the owned gear to the first slot using a snapshot of all sibling ranks; preserve native and third-party relative order, including hidden pooled controls.
- Restore the selected spy's gear shortcut with the original native action style and direct toggle. Mount only the owned button in StandardActionsStack, so it belongs to the main actions on the right of '+'. Native stack layout reserves its space; preserve other controls' order and callbacks, detach on hide/shutdown, and revalidate identity and geometry on click. Reuse the existing per-spy state and save format.
- Hide owned overview switches when diplomacy or another native parent hides the overview. Keep the parent-visibility regression.
- Keep per-spy overview switches and the unit-panel gear. Remove both assignment-time checkboxes and all draft tracking. Assign normally, then enable repeat. Remove the separate management panel and floating entry.
- Remove all three native UI script replacements and native callback wrapping. No native geometry setters or handlers are overwritten. The owned unit shortcut uses native stack layout. Mission briefings and counterspy selection have no owned mounts or internal-layout lookups.
- Accepting a task does not automatically opt in. Enabling through overview or gear captures the actual active mission and district. Existing enabled spies keep repeat for same-city mission changes; off spies stay off. Add regressions for native acceptance, old records, counterspy target retention and removed/destroyed assignment controls.
- Match overview rows through unique complete names to current unit IDs, revalidate on click and hide ambiguous, clipped or crowded rows. Respect occupied space including BES promotion icons.
- Wait during World Congress and after the player submits their turn. These temporary native action locks no longer permanently pause an otherwise valid mission.
- Query native mission eligibility at the city center and validate the returned district list. Counterspy renewal now keeps the selected district instead of incorrectly pausing a legal assignment.
- Leave promotion and escape handling to the game's own interfaces. Paused automation resumes only after explicit player action.
- Add regression coverage for reserved dispatches during global locks, player intervention before acknowledgement, independent spies, counterspy district retention and explicit recovery.
- Preserve the mod ID and SpyRepeat_Registry_v1 save schema, leaving the former SpyRepeat_UI_v1 layout property intact. Add legacy-save and native-UI boundary regressions. Supported mode remains single-player; multiplayer and hotseat are not supported.
