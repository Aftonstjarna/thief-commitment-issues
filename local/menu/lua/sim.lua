sim = {}

-- Cycle between the goals and map screens.
function sim.cycle()
    local doc = kex.get_document_path()
    if doc == "menu/sim_goals.rml" then
        kex.swap_menu("sim_map.rml")
        thief.meta_snd_play("select")
    elseif doc == "menu/sim_map.rml" then
        kex.swap_menu("sim_goals.rml")
        thief.meta_snd_play("select")
    end
end

-- Someone clicked on the meta sound.
function sim.swap_menu(doc)
    thief.meta_snd_play("select")
    kex.swap_menu(doc)
end

-- Functions to run on both sim pages.
function sim.on_show(doc)
    -- Ensure the sim buttons are audible.
    local eles = doc:GetElementsByTagName("sim_tbutton")
    for _, ele in ipairs(eles) do
        gscript.hover_tick(ele)
    end

    -- And the paginator buttons.
    eles = doc:GetElementsByTagName("map_paginator_button")
    for _, ele in ipairs(eles) do
        gscript.hover_tick(ele)
    end

    -- Handle our per-page refreshing.
    local kexdoc = kex.get_document_path()
    if kexdoc == "menu/sim_goals.rml" then
        thief.refresh_objectives()
    elseif kexdoc == "menu/sim_map.rml" then
        local starting = thief.map_get_player_page()
        if starting ~= nil then
            thief.map_set_page(starting)
        end
        thief.map_refresh()
    end

    if ci_ironman ~= nil and ci_ironman.apply_sim_menu ~= nil then
        ci_ironman.apply_sim_menu(doc)
    end
end

-- Keydown checking on both sim pages.
function sim.on_keydown(ev)
    local key = ev.parameters["key_identifier"]
    if key == rmlui.key_identifier["JOY_LEFTSHOULDER"] or
        key == rmlui.key_identifier["JOY_RIGHTSHOULDER"] then
        sim.cycle()
    elseif "menu/sim_goals.rml" == kex.get_document_path() then
        if key == rmlui.key_identifier["JOY_FACE_UP"] then
            local doc = ev.target_element and ev.target_element.owner_document or nil
            if ci_ironman ~= nil and ci_ironman.can_gamepad_quicksave ~= nil and not ci_ironman.can_gamepad_quicksave(doc) then
                thief.sfx_play("atten1")
                return
            end
            thief.set_selected_slot(15)
            kex.open_dialog("dialog_saving.rml")
        end
    elseif "menu/sim_map.rml" == kex.get_document_path() then
        gscript.on_map_keydown(ev)
    end
end
