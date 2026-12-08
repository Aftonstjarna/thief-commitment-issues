if mcm_registry and mcm_registry.register then
    mcm_registry.register({
        id = "commitment_issues",
        title = "Commitment Issues",
        subtitle = "Quicksave/quickload restrictions and optional Iron Man modes",
        items = {
            { type = "header", label = "Keybinds (user.bnd)" },
            {
                type = "bind",
                filter = "kbm",
                label = "Guarded Quicksave",
                command = "eval qs_hook %squick_save",
                desc = "Quicksave keybind routed through Commitment Issues restrictions (default Alt+S)."
            },
            {
                type = "bind",
                filter = "kbm",
                label = "Guarded Quickload",
                command = "eval qs_hook %squick_load",
                desc = "Quickload keybind routed through Commitment Issues restrictions (default Alt+L)."
            },

            { type = "header", label = "Restrictions (cam_user.cfg)" },
            {
                type = "bool",
                var = "qs_block_enabled",
                label = "Block Quicksave",
                default = 1,
                desc = "Enable or disable quicksave restrictions when low HP or in danger."
            },
            {
                type = "bool",
                var = "ql_block_enabled",
                label = "Block Quickload",
                default = 1,
                desc = "Enable or disable quickload restrictions while alive."
            },
            {
                type = "bool",
                var = "qs_show_alert_level",
                label = "Show Alert Level in Notice",
                default = 0,
                desc = "Append the searching guard alert level (N) to [CAUTION] notices."
            },

            { type = "header", label = "Thresholds (cam_user.cfg)" },
            {
                type = "int",
                var = "qs_min_hp_pct",
                label = "Quicksave Min HP %",
                default = 50,
                min = 0,
                max = 100,
                step = 5,
                suffix = "%",
                zero_label = "Disabled (0%)",
                desc = "Block quicksave below this % of difficulty max HP. Shared with Safe Autosave."
            },
            {
                type = "int",
                var = "ql_min_hp_pct",
                label = "Quickload Min HP %",
                default = 50,
                min = 0,
                max = 100,
                step = 5,
                suffix = "%",
                zero_label = "Disabled (0%)",
                desc = "Block quickload (while alive) below this % of difficulty max HP."
            },
            {
                type = "enum",
                var = "qs_block_alert_level",
                label = "Quicksave Alert Threshold",
                default = 2,
                options = {
                    { 0, "Off" },
                    { 1, "Suspicious" },
                    { 2, "Searching" },
                    { 3, "Combat Only" }
                },
                desc = "Minimum enemy threat level that blocks quicksaving. Shared with Safe Autosave."
            },
            {
                type = "enum",
                var = "ql_block_alert_level",
                label = "Quickload Alert Threshold",
                default = 2,
                options = {
                    { 0, "Off" },
                    { 1, "Suspicious" },
                    { 2, "Searching" },
                    { 3, "Combat Only" }
                },
                desc = "Minimum enemy threat level that blocks quickloading while alive."
            },

            { type = "header", label = "Iron Man (cam_user.cfg)" },
            {
                type = "enum",
                var = "ci_ironman_mode",
                label = "Iron Man Mode",
                default = 0,
                options = {
                    { 0, "Off" },
                    { 1, "Mission" },
                    { 2, "Campaign" }
                },
                desc = "Mission: save only at mission start or debrief; failure restarts mission. Campaign: no saving; failure restarts campaign. Menu blocking and campaign restart require the -local files.",
                confirm = {
                    title = "Are You Sure?",
                    message = "Iron Man restricts saving and loading and restarts on death. Back up your current saves before enabling it.",
                    confirm_label = "Enable",
                    when = "enable"
                }
            }
        }
    })
end
