-- Hyprland Lua Configuration
-- Reference: https://wiki.hypr.land/configuring/

------------------
---- MONITORS ----
------------------

dofile(os.getenv("HOME") .. "/.config/hypr/parse_monitor.lua")
    .load_file(os.getenv("HOME") .. "/.config/hypr/monitors.conf")

---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "walker"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("swaync & hyprpaper")
    hl.exec_cmd(os.getenv("HOME") .. "/.config/waybar/waybar-helper.sh")
    hl.exec_cmd("nm-applet")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("blueman-applet")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 3,
        gaps_out = 0,

        border_size = 1,

        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        resize_on_border = true,
        allow_tearing    = false,
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },

        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper  = 1,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        vrr                      = 1,
    },

    input = {
        kb_layout  = "de",
        kb_variant = "neo_qwertz",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0.5,

        touchpad = {
            natural_scroll = true,
        },
    },

    gestures = {
        workspace_swipe_distance           = 500,
        workspace_swipe_invert             = true,
        workspace_swipe_min_speed_to_force = 30,
        workspace_swipe_cancel_ratio       = 0.5,
        workspace_swipe_create_new         = true,
        workspace_swipe_forever            = true,
    },
})

--------------------
---- ANIMATIONS ----
--------------------

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.animation({ leaf = "global",              enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",              enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",             enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",           enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 80%" })
hl.animation({ leaf = "windowsOut",          enabled = true, speed = 2.0,  bezier = "easeOutQuint", style = "popin 80%" })
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 4.0,  bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeIn",              enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",             enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",                enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",              enabled = true, speed = 1.2,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",            enabled = true, speed = 1.5,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",           enabled = true, speed = 1.2,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",        enabled = true, speed = 1.0,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut",       enabled = true, speed = 0.8,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesIn",        enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesOut",       enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "specialWorkspace",    enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "slidevert" })

-- Super+S (magic) slides in from the bottom; Super+D (magic2) slides in from the top.
hl.workspace_rule({
    workspace = "special:magic",
    animation = "slidevert 100%",
})
hl.workspace_rule({
    workspace = "special:magic2",
    animation = "slidevert -100%",
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

local function swipe_special(target, opposite)
    return function()
        local active = hl.get_active_special_workspace()
        if active and active.name == "special:" .. opposite then
            hl.dispatch(hl.dsp.workspace.toggle_special(opposite))
        else
            hl.dispatch(hl.dsp.workspace.toggle_special(target))
        end
    end
end

hl.gesture({
    fingers   = 3,
    direction = "down",
    action    = swipe_special("magic2", "magic"),
})

hl.gesture({
    fingers   = 3,
    direction = "up",
    action    = swipe_special("magic", "magic2"),
})

hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

hl.bind(mainMod .. " + return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C",      hl.dsp.window.close())
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", function()
    local win = hl.get_active_window()
    if win and win.pinned then
        hl.dispatch(hl.dsp.window.pin())
    end
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
end)
hl.bind(mainMod .. " + P", function()
    local win = hl.get_active_window()
    if not win then
        return
    end
    if win.pinned then
        hl.dispatch(hl.dsp.window.pin())
        return
    end
    if not win.floating then
        hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    end
    hl.dispatch(hl.dsp.window.pin())
end)
hl.bind(mainMod .. " + space",  hl.dsp.exec_cmd(menu))

hl.bind("PRINT",         hl.dsp.exec_cmd("hyprshot -m window -o $HOME/Media/Screenshots"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("hyprshot -m region -o $HOME/Media/Screenshots"))

-- Move focus with mainMod + hjkl
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + l", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen())

-- Workspaces 1-10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspaces (scratchpads)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + D",         hl.dsp.workspace.toggle_special("magic2"))
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.window.move({ workspace = "special:magic2" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "share-picker-float",
    match = { class = "^(hyprland-share-picker)$" },
    float = true,
    pin   = true,
})

hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Disable fade animations on slurp/hyprpicker overlays so their selection
-- box and crosshair cursor do not appear in hyprshot screenshots.
hl.layer_rule({
    name    = "no-anim-selection",
    match   = { namespace = "^(selection|hyprpicker)$" },
    no_anim = true,
})
