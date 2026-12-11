# Commitment Issues (`ae_ci.kpf`)

**Author:** Aftonstjarna

Restricts quicksaving, quickloading, or both (configurable) when your health
drops below a configurable percentage of your difficulty's max HP, or while an
active hostile enemy is searching for you (`[CAUTION]`) or fighting you
(`[DANGER]`). In standard mode, quickloading remains allowed while dead so you
cannot get soft-locked. Displays `Blocked: ...` when an action is prevented.

Includes two optional **Iron Man** modes (`ci_ironman_mode`) that disable
mid-mission saving and loading, forcing you to restart the mission or the entire
campaign on death.

## Included Files

- **Lite (`ae_ci_lite.kpf` — no `-local` required):**
  - `mods/ae_ci_lite.kpf`
- **Full (`ae_ci-<version>.zip` — adds `-local` menu overrides):**
  - `mods/ae_ci.kpf`
  - `local/menu/tpl_sim.rml`
  - `local/menu/post_debrief.rml`
  - `local/menu/post_stats.rml`
  - `local/menu/dialog_restart.rml`
  - `local/menu/dialog_saving.rml`
  - `local/menu/lua/sim.lua`
  - `local/menu/lua/commitment_issues.lua`

## Iron Man Mode

Set `ci_ironman_mode` in your `.cfg` file (or under **Extras** → **Mod Config**
→ **Commitment Issues** if MCM is installed):

- **`0` (Off, default):** Standard Commitment Issues health and enemy alert
  restrictions.
- **`1` (Mission):**
  - Saving is allowed only during the first 15 seconds of mission time (while
    alive) and between missions on the post-mission debrief screen.
  - Mid-mission manual saving, quicksaving, quickloading (including when dead),
    and in-mission loading are blocked.
  - Death or mission failure forces a mission restart.
- **`2` (Campaign):**
  - All saving is disabled everywhere (at mission start, mid-mission, and after
    mission completion).
  - Quickloading (including when dead) and pause/debrief loading are blocked.
  - Death, mission failure, or choosing **Restart** resets the entire campaign
    cleanly from its starting mission (`A Keeper's Training` if the run started
    there, `Lord Bafford's Manor` otherwise, or the first mission of a Fan
    Mission).

If you also use **Safe Autosave**, disable it (or set `autosave_interval 0`)
while playing an Iron Man run so scheduled autosaves do not write saves for you.

## Installation

Choose either the **Full** package or the `.kpf`-only **Lite** alternative
(both share the same mod name, MCM page, and `.cfg`/`user.bnd` settings):

### Option A: Full (`ae_ci-<version>.zip` — requires `-local`)

Includes menu overrides for Pause/Debrief `Save Game` and `Load Game`
blocking, gamepad pause-menu quicksave blocking, and automatic Campaign Iron
Man restarts from the first mission on death, mission failure, or restart.

1. Open your *Thief: The Dark Project Remastered* install folder
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Extract `ae_ci-<version>.zip` directly into your install folder
   so `mods/ae_ci.kpf` goes into `mods/` and the menu overrides go
   into `local/menu/`.
3. **Add the `-local` launch option in Steam** (required so the game loads the
   menu overrides in `local/`):
   - In Steam, right-click **Thief: The Dark Project Remastered** → **Properties**
     → **General** → **Launch Options** and add `-local`.
   - *(If launching outside Steam, pass `-local` to `Thief1Remastered.exe`.)*
4. Launch the game, open **Extras** → **Mods**, enable **Commitment Issues**,
   and click **Apply**.
5. Complete the **Required keybind setup (`user.bnd`)** below.

### Option B: Lite (`ae_ci_lite.kpf` only — no `-local` required)

Provides all standard HP/alert quicksave/quickload restrictions, MCM
integration, and Iron Man hotkey blocking (`Alt+S` / `Alt+L`) with a single
`.kpf` file. Pause/Debrief menu buttons stay vanilla and automatic Campaign Iron
Man restarts require Option A (`-local`). Do not enable both Full and Lite at
the same time.

1. Open your *Thief: The Dark Project Remastered* install folder
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Copy `ae_ci_lite.kpf` into the `mods/` folder.
3. Launch the game, open **Extras** → **Mods**, enable **Commitment Issues
   (Lite)**, and click **Apply**.
4. Complete the **Required keybind setup (`user.bnd`)** below.

### Required keybind setup (`user.bnd`)

Open `user.bnd` in your Saved Games config folder:

- **Windows:**
  ```text
  %USERPROFILE%\Saved Games\Nightdive Studios\Thief Remastered\user.bnd
  ```
- **Linux / SteamOS (Proton):**
  ```text
  ~/.local/share/Steam/steamapps/compatdata/4200960/pfx/drive_c/users/steamuser/Saved Games/Nightdive Studios/Thief Remastered/user.bnd
  ```

Replace your quicksave and quickload bindings with:

```text
bind s+alt "eval qs_hook %squick_save"
bind l+alt "eval qs_hook %squick_load"
```

To restrict only one action in standard mode, replace just that binding, or
replace both and toggle `qs_block_enabled` / `ql_block_enabled` in your `.cfg`
file. Substitute your preferred keys if you do not use `Alt+S` / `Alt+L`. If you
later disable Commitment Issues in the Mods menu, these bindings fall back to
normal quicksave/quickload on the next launch, and the menu overrides in
`local/menu/` stay inactive while the mod is disabled.

### Example installed folder layout (Full install)

Extracting `ae_ci-<version>.zip` into the root of your game install
folder places `local/` alongside the base `menu/` folder (multiple `-local` mods
share `local/menu/`) and `ae_ci.kpf` inside `mods/`:

```text
Thief The Dark Project Remastered/
├── local/
│   └── menu/
│       ├── dialog_restart.rml
│       ├── dialog_saving.rml
│       ├── post_debrief.rml
│       ├── post_stats.rml
│       ├── tpl_sim.rml
│       └── lua/
│           ├── commitment_issues.lua
│           └── sim.lua
└── mods/
    └── ae_ci.kpf
```

## Configuration (Optional)

If you have **[Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)**
installed, all keybinds and settings below appear automatically under
**Extras** → **Mod Config** → **Commitment Issues** (no extra files needed).

You can also configure them manually in `cam_user.cfg` or `user.cfg` inside your
Saved Games config folder (one per line, space-separated):

| Setting | Default | Description |
|---|---|---|
| `ci_ironman_mode <0\|1\|2>` | `0` | Iron Man mode:<br>`0` = Off (standard HP and enemy alert rules)<br>`1` = Mission (save only at mission start or between missions; death restarts mission)<br>`2` = Campaign (all saving disabled; death or restart resets the entire campaign) |
| `qs_block_enabled <0\|1>` | `1` | Enable (`1`) or disable (`0`) quicksave blocking in standard mode. |
| `ql_block_enabled <0\|1>` | `1` | Enable (`1`) or disable (`0`) quickload blocking in standard mode. |
| `qs_min_hp_pct <0..100>` | `50` | Blocks quicksaving when HP is below this percentage of your difficulty's max HP (`16` Normal, `13` Hard, `10` Expert). Set to `0` to disable. |
| `ql_min_hp_pct <0..100>` | `50` | Blocks quickloading (while alive) when HP is below this percentage of your difficulty's max HP. Set to `0` to disable. |
| `qs_block_alert_level <0\|1\|2\|3>` | `2` | Minimum enemy threat level that blocks quicksaving:<br>`0` = Disabled (no enemy alert/combat restriction)<br>`1` = Suspicious with line of sight, actively searching, or in combat<br>`2` = Actively searching with weapon raised or in combat<br>`3` = Active combat or max-alert searching only |
| `ql_block_alert_level <0\|1\|2\|3>` | `2` | Same behavior as `qs_block_alert_level`, applied to quickloading (while alive). |
| `qs_show_alert_level <0\|1>` | `0` | `0` = Shows `[CAUTION]` when an enemy is searching<br>`1` = Appends the alert level `(N)`, e.g. `[CAUTION] (2)` |

Example `.cfg` snippet:

```text
ci_ironman_mode 0
qs_block_enabled 1
ql_block_enabled 1
qs_min_hp_pct 50
ql_min_hp_pct 50
qs_block_alert_level 2
ql_block_alert_level 2
qs_show_alert_level 1
```

## Changelog

### v2.0.0-beta.1
- Renamed the packaged archives to `ae_ci.kpf` (Full) and `ae_ci_lite.kpf`
  (Lite) to help stay under the game's `255`-character `mod_path` limit *(when
  upgrading from `v1.9.0`, remove the old `mods/commitment_issues.kpf` file)*.
- Added standalone `ae_ci_lite.kpf` as a `.kpf`-only Lite alternative (no
  `-local` required), alongside the Full `ae_ci-<version>.zip` package.
- Added optional **Iron Man Mode** (`ci_ironman_mode`): `1` (Mission) restricts
  saving to the first 15 seconds of mission time (while alive) and
  post-mission debrief while blocking quickload and mid-mission loading and
  restarting the current mission on failure; `2` (Campaign) disables all saving
  and in-mission/post-mission loading and restarts the entire campaign cleanly
  from its first mission on death, mission failure, or restart.
- Added `-local` menu overrides under `local/menu/` to enforce save/load
  restrictions in Pause, Debrief, Stats, Save, and Restart menus (automatically
  inactive whenever Commitment Issues is disabled in the Mods menu).
- Added Iron Man Mode to the built-in MCM configuration page, including an
  "Are You Sure?" confirmation prompt advising you to back up your current
  saves before enabling it (requires `thief-mcm` v1.5.0+).

### v1.9.0
- Added built-in [Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)
  integration so all keybinds and settings appear automatically under
  **Extras** → **Mod Config** → **Commitment Issues** when MCM is installed.

### v1.8
- Added independent `qs_block_enabled` and `ql_block_enabled` options to
  enable quicksave blocking, quickload blocking, or both.

### v1.7
- Initial Commitment Issues release with configurable health percentage and
  enemy threat thresholds for quicksaving and quickloading, plus optional alert
  level display in block notices.

## AI Notice

This mod and its documentation were created with AI assistance; the maintainer
reviews and playtests all output.
