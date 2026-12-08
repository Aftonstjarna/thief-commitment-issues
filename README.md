# Commitment Issues (`commitment_issues.kpf`)

**Author:** Aftonstjarna

Restricts quicksaving, quickloading, or both (configurable) when your health
drops below a configurable percentage of your difficulty's max HP, or while an
active hostile enemy is searching for you (`[CAUTION]`) or fighting you
(`[DANGER]`). Quickloading remains allowed while dead so you cannot get
soft-locked. Displays `Blocked: ...` when an action is prevented.

## Installation

1. Open your *Thief: The Dark Project Remastered* install folder
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Copy `commitment_issues.kpf` into the `mods/` folder.
3. Launch the game, open **Extras** → **Mods**, enable **Commitment Issues**,
   and click **Apply**.
4. **Required keybind setup (`user.bnd`):**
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

   To restrict only one action, replace just that binding, or replace both and
   toggle `qs_block_enabled` / `ql_block_enabled` in your `.cfg` file.
   Substitute your preferred keys if you do not use `Alt+S` / `Alt+L`. If you
   later disable the mod, these bindings automatically fall back to normal
   quicksave/quickload on the next launch.

## Configuration (Optional)

If you have **[Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)**
installed, all keybinds and settings below appear automatically under
**Extras** → **Mod Config** → **Commitment Issues** (no extra files needed).

You can also configure them manually in `cam_user.cfg` or `user.cfg` inside your
Saved Games config folder (one per line, space-separated):

| Setting | Default | Description |
|---|---|---|
| `qs_block_enabled <0\|1>` | `1` | Enable (`1`) or disable (`0`) quicksave blocking. |
| `ql_block_enabled <0\|1>` | `1` | Enable (`1`) or disable (`0`) quickload blocking. |
| `qs_min_hp_pct <0..100>` | `50` | Blocks quicksaving when HP is below this percentage of your difficulty's max HP (`16` Normal, `13` Hard, `10` Expert). Set to `0` to disable. |
| `ql_min_hp_pct <0..100>` | `50` | Blocks quickloading (while alive) when HP is below this percentage of your difficulty's max HP. Set to `0` to disable. |
| `qs_block_alert_level <0\|1\|2\|3>` | `2` | Minimum enemy threat level that blocks quicksaving:<br>`0` = Disabled (no enemy alert/combat restriction)<br>`1` = Suspicious with line of sight, actively searching, or in combat<br>`2` = Actively searching with weapon raised or in combat<br>`3` = Active combat or max-alert searching only |
| `ql_block_alert_level <0\|1\|2\|3>` | `2` | Same behavior as `qs_block_alert_level`, applied to quickloading (while alive). |
| `qs_show_alert_level <0\|1>` | `0` | `0` = Shows `[CAUTION]` when an enemy is searching<br>`1` = Appends the alert level `(N)`, e.g. `[CAUTION] (2)` |

Example `.cfg` snippet:

```text
qs_block_enabled 1
ql_block_enabled 1
qs_min_hp_pct 50
ql_min_hp_pct 50
qs_block_alert_level 2
ql_block_alert_level 2
qs_show_alert_level 1
```

## Changelog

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

This mod and its documentation were created with AI assistance.
