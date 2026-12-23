-- Reversible shop-entry adapter for the configured compatibility server.
--
-- Static evidence in the shipped Lua:
--   LUA/data.txt:25562-25569
--     functionhiding row 1 is the MainForm shop button and declares level 10.
--   LUA/CLASSES/ItemClass.txt:1214-1219, 1311-1353
--     ButtonSet caches that row, dims the button and disables its collider
--     while the role level is below the declared level.
--   LUA/define.txt:4813-4826
--     g_OpenShopWorker checks only g_IsServerBlockShop(), then selects the
--     worker with g_CheckUIType().  It contains no role-level gate.
--   WORKER/LUA/ShopWorker.txt:152-165
--     OnStart immediately requests tab -1 and the selected tab.
--
-- This file intentionally does not change g_MainRole.Level, inventory,
-- currency, WebAPI responses, or any official-session state.  For a loopback
-- role only, it changes the cached level of functionhiding row 1 from 10 to 0,
-- refreshes MainForm's shipped ButtonSet, and records the original value for
-- full restoration through the shared adapter restore stack.

local A = rawget(_G, "g_LocalAdapter")
if type(A) ~= "table" or type(A.replace) ~= "function" then
    return "local-adapter-required"
end

if A.shop_adapter_installed then
    return "local-shop-adapter-already-installed"
end

local original_open = rawget(_G, "g_OpenShopWorker")
if type(original_open) ~= "function" then
    return "g_OpenShopWorker-missing"
end

local records = {}
local function replace(t, k, v)
    A.replace(t, k, v)
    records[#records + 1] = A.saved[#A.saved]
end

local S = {
    installed = true,
    opens = 0,
    failures = 0,
    original_open = original_open,
    selected_worker = nil,
    ui_style = nil,
    server_block_observed = nil,
    server_block_bypassed = false,
    last_error = nil,
    last_result = nil,
    level_gate_observed = false,
    level_gate_bypassed = false,
    level_gate_row = 1,
    level_gate_original = nil,
    level_gate_override = nil,
    button_refreshes = 0,
}

local function is_compat_role()
    return type(A.is_compat_server) == "function" and A.is_compat_server()
end

local function choose_worker()
    local style = 0
    if type(rawget(_G, "g_CheckUIType")) == "function" then
        local ok, value = pcall(g_CheckUIType)
        if ok and tonumber(value) then
            style = tonumber(value)
        elseif not ok then
            S.last_error = "g_CheckUIType: " .. tostring(value)
        end
    end
    S.ui_style = style
    if style == 0 then
        return "ShopWorker", "NewShoppingMallWorker"
    end
    return "NewShoppingMallWorker", "ShopWorker"
end

local function main_form_go()
    local worker = rawget(_G, "MainForm")
    if type(worker) == "table" and worker.go then
        return worker.go
    end
    if GameObject and type(GameObject.Find) == "function" then
        return GameObject.Find("UIRoot/MainForm") or GameObject.Find("MainForm")
    end
    return nil
end

local function refresh_main_form_buttons()
    local go = main_form_go()
    if not go or type(rawget(_G, "g_ButtonSetAddPanel")) ~= "function" then
        return false, "MainForm-or-g_ButtonSetAddPanel-missing"
    end
    local ok, err = pcall(function()
        if type(rawget(_G, "g_ButtonSetRemovePanel")) == "function" then
            g_ButtonSetRemovePanel(go)
        end
        g_ButtonSetAddPanel(go)
        if type(rawget(_G, "g_PanelDataSetReset_Update")) == "function" then
            g_PanelDataSetReset_Update()
        end
    end)
    if not ok then
        return false, tostring(err)
    end
    S.button_refreshes = S.button_refreshes + 1
    return true
end

local function ensure_local_shop_unlock()
    if S.level_gate_bypassed then
        if S.button_refreshes == 0 and main_form_go() then
            local refreshed, err = refresh_main_form_buttons()
            S.last_error = refreshed and nil or err
        end
        return true
    end
    if not is_compat_role() then
        return false, "not-loopback-role"
    end
    if not g_data or type(g_data.find_functionhiding) ~= "function" then
        return false, "g_data.find_functionhiding-missing"
    end

    local ok, info = pcall(g_data.find_functionhiding, 1)
    if not ok or type(info) ~= "table" then
        return false, "functionhiding-row-1-missing: " .. tostring(info)
    end

    local original = tonumber(info.level)
    if original == nil then
        return false, "functionhiding-row-1-level-missing"
    end

    S.level_gate_original = original
    S.level_gate_observed = original > tonumber(g_MainRole.Level or -1)
    if original ~= 0 then
        replace(info, "level", 0)
    end
    S.level_gate_override = tonumber(info.level)
    S.level_gate_bypassed = S.level_gate_override == 0

    local refreshed, refresh_error = refresh_main_form_buttons()
    if not refreshed then
        S.last_error = refresh_error
    end
    return S.level_gate_bypassed, refresh_error
end

local function start_worker(name)
    if not IronU or type(IronU.StartWorker) ~= "function" then
        return false, "IronU.StartWorker-missing"
    end
    local ok, result = pcall(function()
        return IronU.StartWorker(name)
    end)
    if not ok then
        return false, tostring(result)
    end
    return true, result
end

local function open_local_shop()
    if not is_compat_role() then
        -- Preserve the shipped behavior if this file is ever loaded outside
        -- the loopback adapter session.
        return original_open()
    end

    S.opens = S.opens + 1
    S.last_error = nil
    S.last_result = nil
    S.server_block_observed = nil
    S.server_block_bypassed = false

    local unlocked, unlock_error = ensure_local_shop_unlock()
    if not unlocked and unlock_error then
        S.last_error = unlock_error
    end

    if type(rawget(_G, "g_IsServerBlockShop")) == "function" then
        local ok, blocked = pcall(g_IsServerBlockShop)
        if ok then
            S.server_block_observed = not not blocked
            -- The server flag is not a level check.  Ignore it only for the
            -- loopback role; the function itself is never replaced.
            S.server_block_bypassed = not not blocked
        else
            S.last_error = "g_IsServerBlockShop: " .. tostring(blocked)
        end
    end

    local primary, fallback = choose_worker()
    local ok, result = start_worker(primary)
    if not ok then
        local first_error = result
        ok, result = start_worker(fallback)
        if not ok then
            S.failures = S.failures + 1
            S.selected_worker = nil
            S.last_error = primary .. ": " .. tostring(first_error)
                .. "; " .. fallback .. ": " .. tostring(result)
            S.last_result = false
            return false
        end
        S.selected_worker = fallback
    else
        S.selected_worker = primary
    end

    S.last_result = true
    return true
end

local function shop_status()
    return {
        installed = A.shop_adapter_installed == true,
        loopback = is_compat_role(),
        phase = A.phase,
        opens = S.opens,
        failures = S.failures,
        ui_style = S.ui_style,
        selected_worker = S.selected_worker,
        server_block_observed = S.server_block_observed,
        server_block_bypassed = S.server_block_bypassed,
        level_gate_observed = S.level_gate_observed,
        level_gate_bypassed = S.level_gate_bypassed,
        level_gate_row = S.level_gate_row,
        level_gate_original = S.level_gate_original,
        level_gate_override = S.level_gate_override,
        button_refreshes = S.button_refreshes,
        last_error = S.last_error,
        last_result = S.last_result,
    }
end

local function restore_shop_adapter()
    -- Remove only this file's records from the shared restore stack.  Other
    -- local-adapter patches remain active and A.restore() still works.
    for i = #records, 1, -1 do
        local record = records[i]
        record.t[record.k] = record.v
        for j = #A.saved, 1, -1 do
            if A.saved[j] == record then
                table.remove(A.saved, j)
                break
            end
        end
    end
    -- Row 1 has been restored by the shared records above.  Rebuild the
    -- ButtonSet once so its copied collider/alpha level also returns to 10.
    refresh_main_form_buttons()
    return "local-shop-adapter-restored"
end

ensure_local_shop_unlock()

-- The generated finder reassigns fields even when it returns its cached row.
-- Keep subsequent reads from reinstating the level-10 gate in local mode.
local original_find = g_data.find_functionhiding
replace(g_data, "find_functionhiding", function(id, ...)
    local info = original_find(id, ...)
    if tonumber(id) == 1 and S.level_gate_bypassed and is_compat_role() and type(info) == "table" then
        info.level = 0
    end
    return info
end)

replace(_G, "g_OpenShopWorker", open_local_shop)
replace(A, "shop", S)
replace(A, "unlock_shop", ensure_local_shop_unlock)
replace(A, "open_shop", open_local_shop)
replace(A, "shop_status", shop_status)
replace(A, "restore_shop_adapter", restore_shop_adapter)
replace(A, "shop_adapter_installed", true)

return "local-shop-adapter-installed"
