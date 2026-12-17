-- addin_restore: Lua device script that restores LD_PRELOAD addins after a reboot.
-- Runs inside MPC's Lua VM (io=nil, os=nil; package.loadlib works).

local function find_module()
    if debug and debug.getinfo then
        local src = debug.getinfo(1, "S").source
        if src and src:sub(1,1) == "@" then
            local dir = src:sub(2):match("(.*/)")
            if dir then return dir .. "addin_restore.so" end
        end
    end
    for _, root in ipairs({"/sdcard", "/nvme", "/storage", "/data/UserData", "/data", "/media/az01-internal", "/media/az01-internal-sd"}) do
        for _, docs in ipairs({"/Force Documents", "/MPC Documents"}) do
            local path = root .. docs .. "/Devices/Addin Restore/addin_restore.so"
            local f = package.loadlib(path, "*")
            if f then return path end
        end
    end
    return nil
end

local function log(msg)
    if print then pcall(print, "[addin-restore] " .. tostring(msg)) end
end

local function try_restore()
    log("try_restore start")

    if not package or type(package.loadlib) ~= "function" then
        log("no package.loadlib")
        return "no-loadlib"
    end

    local module = find_module()
    log("module path: " .. tostring(module))
    if not module then
        log("could not find addin_restore.so")
        return "no-module"
    end

    local fn, err1, err2 = package.loadlib(module, "addin_restore_check")
    log("loadlib: fn=" .. tostring(fn) .. " err1=" .. tostring(err1) .. " err2=" .. tostring(err2))

    if type(fn) ~= "function" then
        log("loadlib failed")
        return "load-failed"
    end

    log("calling addin_restore_check")
    local ok, result = pcall(fn)
    log("result: ok=" .. tostring(ok) .. " val=" .. tostring(result))

    return "done:" .. tostring(result)
end

log("script loaded")
local r = try_restore()
log("direct: " .. tostring(r))

if addin_restore ~= nil then
    log("registering OnLoad/OnUnload")
    function addin_restore.OnLoad()
        log("OnLoad")
        return try_restore()
    end
    function addin_restore.OnUnload()
        log("OnUnload")
    end
end

return "helper-registered"
