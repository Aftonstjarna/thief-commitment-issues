-- Commitment Issues: Iron Man menu enforcement and Campaign restart helpers
-- Loaded by tpl_sim.rml, post_debrief.rml, post_stats.rml, dialog_restart.rml, dialog_saving.rml.
-- Reads live config flags set by sq_scripts/commitment_issues.nut via thief_options data binding
-- without disturbing thief_goals stats.

ci_ironman = ci_ironman or {}
if ci_ironman.allow_post_save == nil then
    ci_ironman.allow_post_save = false
end
if ci_ironman.in_update == nil then
    ci_ironman.in_update = false
end

local PROBE_SLOTS = { "bob_factor", "fov", "inv_item_timeout" }

function ci_ironman.resolve_doc(doc)
    if doc ~= nil then
        return doc
    end
    if kex ~= nil and kex.get_document_from_top ~= nil then
        local ok, top = pcall(kex.get_document_from_top, 0)
        if ok and top ~= nil and top.document ~= nil then
            return top.document
        end
    end
    return nil
end

function ci_ironman.probe_ints(doc, vars)
    local results = {}
    if ci_ironman.in_update == true then
        return results
    end
    doc = ci_ironman.resolve_doc(doc)
    if doc == nil
        or type(vars) ~= "table"
        or #vars == 0
        or not (kex and kex.execute)
        or not (rmlui and rmlui.contexts and rmlui.contexts.main)
        or doc.CreateElement == nil then
        return results
    end

    local count = math.min(#vars, #PROBE_SLOTS)
    for i = 1, count do
        local slot = PROBE_SLOTS[i]
        local var = vars[i]
        kex.execute("unset _ci_sw_" .. slot)
        kex.execute("unset _ci_sb_" .. slot)
        kex.execute("ifdef " .. slot .. " set _ci_sw_" .. slot .. " 1")
        kex.execute("ifdef " .. slot .. " eval " .. slot .. " set _ci_sb_" .. slot .. " %s")
        kex.execute("set " .. slot .. " 0")
        if type(var) == "string" and var ~= "" then
            kex.execute("ifdef " .. var .. " eval " .. var .. " set " .. slot .. " %s")
        end
    end

    local ok_cr, host = pcall(function() return doc:CreateElement("div") end)
    local parent = (doc.QuerySelector and doc:QuerySelector("body")) or doc.document_element or doc
    local attached = nil
    if ok_cr and host ~= nil and parent ~= nil and parent.AppendChild ~= nil then
        local ok_ap, node = pcall(function() return parent:AppendChild(host) end)
        if ok_ap and node ~= nil then
            attached = node
        end
    end

    if attached ~= nil then
        local doc_alive = true
        pcall(function()
            if attached.SetAttribute ~= nil then
                attached:SetAttribute("style", "display: none;")
            end
            local spans = {}
            for i = 1, count do
                table.insert(spans, '<span id="_ci_p' .. tostring(i) .. '" data-attr-v="' .. PROBE_SLOTS[i] .. '"></span>')
            end
            local depth_before = (kex and kex.get_document_stack_depth) and kex.get_document_stack_depth() or nil
            local path_before = (kex and kex.get_document_path) and kex.get_document_path() or nil
            attached.inner_rml = '<div data-model="thief_options">' .. table.concat(spans) .. '</div>'
            ci_ironman.in_update = true
            local ok_upd = pcall(function() rmlui.contexts.main:Update() end)
            ci_ironman.in_update = false
            local depth_now = (kex and kex.get_document_stack_depth) and kex.get_document_stack_depth() or nil
            local path_now = (kex and kex.get_document_path) and kex.get_document_path() or nil
            if depth_now == 0
                or (depth_before ~= nil and depth_now ~= depth_before)
                or (path_before ~= nil and path_now ~= path_before) then
                doc_alive = false
                return
            end
            if not ok_upd then
                return
            end
            local nodes = attached:GetElementsByTagName("span") or {}
            for i = 1, count do
                local ele = (doc.GetElementById and doc:GetElementById("_ci_p" .. tostring(i))) or nodes[i]
                if ele ~= nil and ele.attributes ~= nil then
                    local num = tonumber(ele.attributes.v)
                    if num ~= nil then
                        results[i] = math.floor(num + 0.5)
                    end
                end
            end
            attached.inner_rml = ""
        end)
        if doc_alive and parent.RemoveChild ~= nil then
            pcall(function() parent:RemoveChild(attached) end)
        end
    end

    for i = 1, count do
        local slot = PROBE_SLOTS[i]
        kex.execute("unset " .. slot)
        kex.execute("ifdef _ci_sw_" .. slot .. " eval _ci_sb_" .. slot .. " set " .. slot .. " %s")
        kex.execute("unset _ci_sw_" .. slot)
        kex.execute("unset _ci_sb_" .. slot)
    end

    return results
end

function ci_ironman.fallback_diff()
    if gscript ~= nil and gscript.diff_get ~= nil then
        local ok, d = pcall(gscript.diff_get)
        if ok and type(d) == "number" and d >= 0 and d <= 2 then
            return math.floor(d)
        end
    end
    return 2
end

function ci_ironman.fallback_start_mission()
    if thief ~= nil and thief.missel_starting_missions ~= nil then
        local ok, list = pcall(thief.missel_starting_missions)
        if ok and type(list) == "table" and type(list[1]) == "number" and list[1] > 0 then
            return list[1]
        end
    end
    return 1
end

function ci_ironman.get_state(doc)
    local p1 = ci_ironman.probe_ints(doc, { "ci_mod_active", "ci_ironman_mode", "ci_im_can_save" })
    if p1[1] == nil then
        if ci_ironman.last_state ~= nil then
            return ci_ironman.last_state
        end
        return { active = false, mode = 0, can_save = true, diff = 2, start_miss = 1 }
    end

    local active = (p1[1] == 1)
    local raw_mode = p1[2] or 0
    if not active or raw_mode <= 0 then
        local st = { active = active, mode = 0, can_save = true, diff = 2, start_miss = 1 }
        ci_ironman.last_state = st
        return st
    end

    local mode = (raw_mode >= 2) and 2 or 1
    local can_save = (mode == 1 and (p1[3] or 0) ~= 0)
    local diff = ci_ironman.fallback_diff()
    local start_miss = ci_ironman.fallback_start_mission()

    if mode == 2 then
        local p2 = ci_ironman.probe_ints(doc, { "ci_im_diff", "ci_im_start_miss" })
        if p2[1] ~= nil and p2[1] >= 0 and p2[1] <= 2 then
            diff = p2[1]
        end
        if p2[2] ~= nil and p2[2] > 0 then
            start_miss = p2[2]
        end
    end

    local st = {
        active = true,
        mode = mode,
        can_save = can_save,
        diff = diff,
        start_miss = start_miss
    }
    ci_ironman.last_state = st
    return st
end

function ci_ironman.set_disabled(ele, disabled)
    if ele == nil then
        return
    end
    if disabled then
        ele:SetAttribute("disabled", "")
    else
        ele:RemoveAttribute("disabled")
    end
end

function ci_ironman.apply_sim_menu(doc)
    ci_ironman.allow_post_save = false
    doc = ci_ironman.resolve_doc(doc)
    if doc == nil then
        return
    end
    local st = ci_ironman.get_state(doc)
    local save_disabled = (st.mode == 2) or (st.mode == 1 and not st.can_save)
    local load_disabled = (st.mode == 1 or st.mode == 2)

    ci_ironman.set_disabled(doc:GetElementById("ci_btn_save"), save_disabled)
    ci_ironman.set_disabled(doc:GetElementById("ci_btn_load"), load_disabled)

    local qs_hint = doc:GetElementById("ci_act_quicksave")
    if qs_hint ~= nil and qs_hint.SetClass ~= nil then
        qs_hint:SetClass("ci_hidden", save_disabled)
    end
end

function ci_ironman.open_save_menu(doc)
    local st = ci_ironman.get_state(doc)
    if st.mode == 0 or (st.mode == 1 and st.can_save) then
        kex.push_menu("save_game.rml")
    else
        thief.sfx_play("atten1")
    end
end

function ci_ironman.open_load_menu(doc)
    local st = ci_ironman.get_state(doc)
    if st.mode == 0 then
        kex.push_menu("load_game.rml")
    else
        thief.sfx_play("atten1")
    end
end

function ci_ironman.can_gamepad_quicksave(doc)
    local st = ci_ironman.get_state(doc)
    return st.mode == 0 or (st.mode == 1 and st.can_save)
end

function ci_ironman.restart_campaign(st, pop_menu)
    local start_miss = (st ~= nil and type(st.start_miss) == "number" and st.start_miss > 0) and st.start_miss or ci_ironman.fallback_start_mission()
    local diff = (st ~= nil and type(st.diff) == "number" and st.diff >= 0 and st.diff <= 2) and st.diff or ci_ironman.fallback_diff()
    if pop_menu then
        kex.pop_menu()
    end
    thief.start_game(start_miss, diff, 0)
end

function ci_ironman.apply_post_menu(doc)
    ci_ironman.allow_post_save = false
    doc = ci_ironman.resolve_doc(doc)
    if doc == nil then
        return
    end
    local st = ci_ironman.get_state(doc)
    ci_ironman.set_disabled(doc:GetElementById("ci_post_load"), st.mode == 1 or st.mode == 2)
    ci_ironman.set_disabled(doc:GetElementById("ci_post_save"), st.mode == 2)

    local restart_lbl = doc:GetElementById("ci_post_restart_label")
    if restart_lbl ~= nil then
        if st.mode == 2 then
            if ci_ironman.orig_restart_label == nil then
                ci_ironman.orig_restart_label = restart_lbl.inner_rml
            end
            restart_lbl.inner_rml = "Restart Campaign"
        elseif ci_ironman.orig_restart_label ~= nil then
            restart_lbl.inner_rml = ci_ironman.orig_restart_label
        end
    end
end

function ci_ironman.post_load_click(doc)
    local st = ci_ironman.get_state(doc)
    if st.mode == 0 then
        kex.push_menu("load_game.rml")
    else
        thief.sfx_play("atten1")
    end
end

function ci_ironman.post_save_click(doc)
    local st = ci_ironman.get_state(doc)
    if st.mode == 2 then
        thief.sfx_play("atten1")
        return
    end
    if st.mode == 1 then
        ci_ironman.allow_post_save = true
    end
    kex.push_menu("save_game.rml")
end

function ci_ironman.post_continue_click(doc, ele)
    local is_complete = (ele ~= nil and ele.IsClassSet ~= nil and ele:IsClassSet("ci_complete") == true)
    if is_complete then
        kex.pop_menu()
        thief.continue()
        return
    end
    local st = ci_ironman.get_state(doc)
    if st.mode == 2 then
        ci_ironman.restart_campaign(st, true)
    else
        kex.pop_menu()
        thief.continue()
    end
end

function ci_ironman.apply_dialog_restart(doc)
    doc = ci_ironman.resolve_doc(doc)
    if doc == nil then
        return
    end
    local st = ci_ironman.get_state(doc)
    if st.mode == 2 then
        local title = doc:GetElementById("ci_restart_title")
        if title ~= nil then
            title.inner_rml = "Restart Campaign"
        end
        local msg = doc:GetElementById("ci_restart_msg")
        if msg ~= nil then
            msg.inner_rml = "Campaign Iron Man is active. Restarting will reset the entire campaign from the beginning."
        end
        local confirm = doc:GetElementById("ci_restart_confirm")
        if confirm ~= nil then
            confirm.inner_rml = "Restart Campaign"
        end
    end
end

function ci_ironman.dialog_restart_confirm(doc)
    local st = ci_ironman.get_state(doc)
    if st.mode == 2 then
        ci_ironman.restart_campaign(st, false)
    else
        thief.restart()
    end
end

function ci_ironman.dialog_saving_run(doc)
    local prev = ci_ironman.in_update
    ci_ironman.in_update = true
    local ok, err = pcall(function()
        local st = ci_ironman.last_state
        if st == nil then
            st = { active = false, mode = 0, can_save = true, diff = 2, start_miss = 1 }
        end
        local allowed = (st.mode == 0) or (st.mode == 1 and (st.can_save or ci_ironman.allow_post_save == true))
        ci_ironman.allow_post_save = false
        if not allowed then
            thief.sfx_play("atten1")
            kex.close_dialog()
            return
        end
        thief.save_game(thief.get_selected_slot(), "Thief EX Save")
        gscript.pop_sim()
    end)
    ci_ironman.in_update = prev
    if not ok then
        error(err)
    end
end
