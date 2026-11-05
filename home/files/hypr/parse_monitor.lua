-- Shared monitor rule parser for Hyprland 0.57 Lua config and hyprdynamicmonitors.

local M = {}

function M.parse_line(line)
    line = line:gsub("^%s*(.-)%s*$", "%1")
    local parts = {}
    for part in (line .. ","):gmatch("([^,]*),") do
        table.insert(parts, (part:gsub("^%s*(.-)%s*$", "%1")))
    end
    if #parts >= 2 and parts[2] == "disable" then
        return {
            output   = parts[1],
            disabled = true,
        }
    end
    if #parts < 4 then
        return nil
    end

    local spec = {
        output   = parts[1],
        mode     = parts[2],
        position = parts[3],
        scale    = tonumber(parts[4]) or parts[4],
        disabled = false,
        mirror   = "",
        vrr      = 0,
    }

    local i = 5
    while i <= #parts do
        local key = parts[i]:lower()
        local val = parts[i + 1]
        if key == "transform" and val then
            spec.transform = tonumber(val) or 0
            i = i + 2
        elseif key == "vrr" and val then
            spec.vrr = tonumber(val) or 0
            i = i + 2
        elseif key == "mirror" and val then
            spec.mirror = (val == "none") and "" or val
            i = i + 2
        elseif key == "bitdepth" and val then
            spec.bitdepth = tonumber(val) or val
            i = i + 2
        elseif key == "cm" and val then
            spec.cm = val
            i = i + 2
        elseif key == "sdrbrightness" and val then
            spec.sdrbrightness = tonumber(val) or 1.0
            i = i + 2
        elseif key == "sdrsaturation" and val then
            spec.sdrsaturation = tonumber(val) or 1.0
            i = i + 2
        else
            i = i + 1
        end
    end

    return spec
end

function M.apply(line)
    local spec = M.parse_line(line)
    if spec then
        hl.monitor(spec)
    end
end

function M.load_file(path)
    local f = io.open(path, "r")
    if not f then
        return
    end
    for line in f:lines() do
        local m = line:match("^%s*monitor%s*=%s*(.-)%s*$")
        if m and m ~= "" and not m:match("^#") then
            M.apply(m)
        end
    end
    f:close()
end

return M
