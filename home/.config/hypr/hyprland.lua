-- Hyprland Lua config — migrated from hyprland.conf (2026-10-12)
-- Reference: /usr/share/hypr/hyprland.lua, API stubs: /usr/share/hypr/stubs/hl.meta.lua
-- Rollback: delete or rename this file; Hyprland falls back to hyprland.conf.


------------------
---- MONITORS ----
------------------

hl.monitor({ output = "DP-1",     mode = "2560x1440@120", position = "0x0",    scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@144", position = "2560x0", scale = 1 })
-- Elgato HD60 Pro capture card, enumerates as Wayland output HDMI-A-2.
-- Feeds the 2nd PC (Meld Studio) via an OBS fullscreen projector.
-- Disabled by default; toggle with SUPER + F12 (~/.local/bin/hypr-capture-toggle).
-- Positioned far away with a gap so the cursor can never wander onto it.
hl.monitor({ output = "HDMI-A-2", disabled = true })
-- Cursor starts on the LG, never on the capture output.
hl.config({ cursor = { default_monitor = "DP-1" } })
hl.monitor({ output = "",         mode = "preferred",     position = "auto",   scale = "auto" })

-- Workspace assignments
-- LG (DP-1, main): workspaces 1-3. Asus (HDMI-A-1, secondary): workspaces 4-8.
for i = 1, 8 do
    hl.workspace_rule({ workspace = tostring(i), monitor = (i <= 3) and "DP-1" or "HDMI-A-1" })
end
-- Capture card (HDMI-A-2): workspace 9 only. No SUPER+9 bind on purpose.
hl.workspace_rule({ workspace = "9", monitor = "HDMI-A-2", default = true })


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "rofi -show drun"


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XAUTHORITY DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORMTHEME")
    hl.exec_cmd("nm-applet")
    hl.exec_cmd("sh -c 'systemctl --user import-environment WAYLAND_DISPLAY DISPLAY && systemctl --user start dunst.service'")  -- systemd unit auto-restarts dunst if it dies on screen-off
    hl.exec_cmd("waybar")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("awww img /mnt/vault/Wallpapers/pirate.png")
    hl.exec_cmd("~/.config/eww/scripts/workspace-watch.sh")
    hl.exec_cmd("/home/exhahe/.local/bin/xwayland-primary-watch")  -- keep DP-1 as XWayland primary after monitor sleep (WoW 1440p)
    hl.exec_cmd("udiskie --tray")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Hyprland has no applications.menu of its own (no hyprland-applications.menu
-- ships anywhere on this system), which left KDE apps' XDG_MENU_PREFIX
-- pointed at a menu file that doesn't exist -> kbuildsycoca6 silently indexed
-- zero applications -> Dolphin's "Open With" picker was always empty. Point
-- it at the KDE-provided menu (which does exist and lists everything) instead.
hl.env("XDG_MENU_PREFIX", "plasma-")
-- Without this, Qt/KDE apps (Dolphin etc.) don't load KDE's platform theme
-- under Hyprland and get a broken half-dark/half-light palette (dark text on
-- dark rows, pale alternating rows). "kde" = plasma-integration, so they read
-- the same Breeze style, colour scheme, fonts and icons as the KDE session.
-- Only set here, so the KDE session itself is untouched.
hl.env("QT_QPA_PLATFORMTHEME", "kde")


-----------------------
----- PERMISSIONS -----
-----------------------

-- Permission changes require a Hyprland restart.
-- hl.config({ ecosystem = { enforce_permissions = true } })
-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 20,

        border_size = 2,

        col = {
            active_border   = { colors = { "rgba(D8B8FFee)", "rgba(9F7AEAee)", "rgba(D8B8FFee)" }, angle = 45 },  -- light purple (Arch); Kali windows are red, see kali-red-border rule
            inactive_border = "rgba(9F7AEA66)",  -- dim purple for idle Arch windows (was near-black)
        },

        resize_on_border = false,
        allow_tearing    = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 0.85,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 1,
            color        = "rgba(9F7AEA10)",  -- faint purple glow (was red)
        },

        blur = {
            enabled  = true,
            size     = 8,
            passes   = 3,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },

    render = {
        direct_scanout = false,
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}    } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}  } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "caps:super",
        kb_rules   = "",

        follow_mouse = 0,

        sensitivity = 0,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C",         hl.dsp.window.close())
hl.bind(mainMod .. " + M",         hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd(terminal .. " -e spf"))
hl.bind(mainMod .. " + X",         hl.dsp.exec_cmd(terminal .. " --class kali-shell --title Kali -e /home/exhahe/.local/bin/kali"))  -- Kali toolbox shell (/mnt/vault/Projects/kali-box)
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd("/home/exhahe/.local/bin/kali run firefox-esr --name kali-firefox"))  -- Kali Firefox ESR (separate profile, reaches HTB via Kali VPN)
hl.bind(mainMod .. " + F",         hl.dsp.exec_cmd("librewolf"))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd(terminal .. " -e newsboat"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd(terminal .. " -e sh -c \"mbsync gmail; neomutt\""))
hl.bind(mainMod .. " + SHIFT + A", hl.dsp.exec_cmd(terminal .. " --class nowplaying --title \"Now Playing\" -o active_border_color=#9f7aea -o inactive_border_color=#9f7aea -o bell_border_color=#9f7aea -o confirm_os_window_close=0 -o window_border_width=0 -o background_opacity=0 -o background_blur=0 --session /home/exhahe/.config/kitty/nowplaying.session"))  -- Now Playing: Spotify track + cava visualizer
hl.bind(mainMod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D",         hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + slash",     hl.dsp.exec_cmd("/home/exhahe/.local/bin/hypr-cheatsheet"))  -- keybind cheat sheet
hl.bind(mainMod .. " + P",         hl.dsp.window.pseudo())               -- dwindle
hl.bind(mainMod .. " + T",         hl.dsp.layout("togglesplit"))         -- dwindle (moved off SUPER+J, which conflicted with focus-down)

-- Move focus with mainMod + arrow keys / vim keys
local dirs = { left = "left", right = "right", up = "up", down = "down",
               H = "left", L = "right", K = "up", J = "down" }
for key, dir in pairs(dirs) do
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = dir }))
end

-- Move windows with mainMod + SHIFT + vim keys
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("loginctl lock-session"))

-- Switch workspaces with mainMod + [1-8]
-- Move active window to a workspace with mainMod + SHIFT + [1-8]
for i = 1, 8 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",        hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + CTRL + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Screenshot (region select → clipboard + saved file)
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("~/.local/bin/hypr-screenshot"))
-- Emoji picker (same key as KDE): pick → copied to clipboard → Ctrl+Shift+V in kitty
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("plasma-emojier"))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia keys for volume and brightness
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Toggle focus-follows-mouse (WoW multiboxing) with a small toast
hl.bind("SHIFT + F8", hl.dsp.exec_cmd("/home/exhahe/.local/bin/hypr-focus-toggle"))

-- Toggle the capture-card output (HDMI-A-2) on/off
hl.bind(mainMod .. " + F12", hl.dsp.exec_cmd("/home/exhahe/.local/bin/hypr-capture-toggle"))


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    -- Ignore maximize requests from all apps.
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Kali toolbox windows (/mnt/vault/Projects/kali-box): solid red border, focused
-- or not, so Kali apps are never mistaken for Arch ones (Arch = light purple).
-- Detection is by PROCESS, not window name: any window whose process runs inside
-- a Docker container (only the Kali box shows windows) gets tagged "kali". So an
-- Arch Burp/Wireshark/Firefox stays purple even though its class is identical.
-- The Kali shell is a host kitty running `docker exec`, so it's matched by class.
local function in_container(pid)
    if type(pid) ~= "number" or pid <= 0 then return false end
    local f = io.open("/proc/" .. pid .. "/cgroup", "r")
    if not f then return false end
    local cg = f:read("*a") or ""
    f:close()
    return cg:find("/docker%-") ~= nil
end

local function tag_if_kali(w)
    if w and in_container(w.pid) then
        hl.dispatch(hl.dsp.window.tag({ tag = "+kali", window = w }))
    end
end

hl.on("window.open", function(w)
    local ok, err = pcall(tag_if_kali, w)
    if not ok then
        hl.exec_cmd("hyprctl notify 3 5000 'rgb(ff5f5f)' 'Kali tag rule failed: " .. tostring(err):gsub("'", "") .. "'")
    end
end)

-- Re-tag windows that are already open whenever the config is (re)loaded.
for _, w in ipairs(hl.get_windows() or {}) do pcall(tag_if_kali, w) end

hl.window_rule({
    name  = "kali-red-border",
    match = { tag = "kali" },
    border_color = "rgba(FF2D2Dff) rgba(B31B1Bcc)",
})

hl.window_rule({
    name  = "kali-red-border-shell",
    match = { class = "^kali-.*" },
    border_color = "rgba(FF2D2Dff) rgba(B31B1Bcc)",
})

-- Now Playing (Super+Shift+A): always a quarter of the 1080p monitor (960x540),
-- floating so tiling never resizes it, bottom-right corner of HDMI-A-1.
hl.window_rule({
    name    = "nowplaying-quarter",
    match   = { class = "^nowplaying$" },
    float   = true,
    monitor = "HDMI-A-1",
    size    = "960 540",
    move    = "monitor_w-980 monitor_h-560",
})

-- Steam: floating, minimum size (no fixed workspace)
hl.window_rule({
    name  = "steam-workspace",
    match = { class = "^(steam|Steam)$" },
    float = true,
    size  = "1024 600",
})

-- World of Warcraft: fullscreen, no fixed workspace
hl.window_rule({
    name  = "wow-workspace",
    match = { class = "^(steam_app_default)$", title = "^(World of Warcraft)$" },
    fullscreen = true,
})

-- Capture card: only OBS projectors go to workspace 9 (HDMI-A-2), fullscreen.
-- When the output goes away (2nd PC off / toggled off), stash its windows in a
-- hidden special workspace instead of letting them land on the LG/Asus;
-- bring them back when it returns.
local CAPTURE_OUT, CAPTURE_WS, CAPTURE_STASH = "HDMI-A-2", "9", "special:capture"

local function is_obs_projector(w)
    return w and type(w.class) == "string" and w.class:find("obs", 1, true) ~= nil
        and type(w.title) == "string" and w.title:find("Projector", 1, true) ~= nil
end

local function move_win(w, ws)
    local ok = pcall(hl.dispatch, hl.dsp.window.move({ workspace = ws, window = w, follow = false }))
    if not ok then
        hl.dispatch(hl.dsp.focus({ window = w }))
        hl.dispatch(hl.dsp.window.move({ workspace = ws }))
    end
end

local function capture_present()
    for _, m in ipairs(hl.get_monitors() or {}) do
        if m.name == CAPTURE_OUT then return true end
    end
    return false
end

local function capture_notify_err(err)
    hl.exec_cmd("hyprctl notify 3 5000 'rgb(ff5f5f)' 'Capture rule failed: " .. tostring(err):gsub("'", "") .. "'")
end

hl.on("window.open", function(w)
    local ok, err = pcall(function()
        if not is_obs_projector(w) then return end
        move_win(w, capture_present() and CAPTURE_WS or CAPTURE_STASH)
        hl.dispatch(hl.dsp.window.fullscreen({ window = w }))
    end)
    if not ok then capture_notify_err(err) end
end)

hl.on("monitor.removed", function()
    local ok, err = pcall(function()
        if capture_present() then return end
        for _, w in ipairs(hl.get_windows({ workspace = CAPTURE_WS }) or {}) do
            move_win(w, CAPTURE_STASH)
        end
    end)
    if not ok then capture_notify_err(err) end
end)

hl.on("monitor.added", function()
    local ok, err = pcall(function()
        if not capture_present() then return end
        for _, w in ipairs(hl.get_windows({ workspace = CAPTURE_STASH }) or {}) do
            move_win(w, CAPTURE_WS)
        end
        -- don't let the hotplug steal focus/cursor
        hl.dispatch(hl.dsp.focus({ monitor = "DP-1" }))
    end)
    if not ok then capture_notify_err(err) end
end)

-- WoW multiboxing: send each account's client to its own monitor/workspace.
-- Both clients share class+title, so tell them apart by Wine prefix
-- (read from the process environment):
--   /mnt/warp/battlenet   (Lutris "Battle.net",   main acct) -> ws 2 (LG, DP-1)
--   /mnt/warp/battlenet-2 (Lutris "Battle.net 2", alt acct)  -> ws 4 (Asus, HDMI-A-1)
-- Fallback if the prefix can't be read: first WoW window -> 2, second -> 4.
local WOW_MAIN_WS, WOW_ALT_WS = "2", "4"

local function wow_prefix_ws(pid)
    if not pid or pid <= 0 then return nil end
    local f = io.open("/proc/" .. pid .. "/environ", "rb")
    if not f then return nil end
    local env = f:read("a") or ""
    f:close()
    if env:find("/mnt/warp/battlenet%-2", 1) then return WOW_ALT_WS end
    if env:find("/mnt/warp/battlenet", 1, true) then return WOW_MAIN_WS end
    return nil
end

local function is_wow(w)
    return w and w.class == "steam_app_default"
        and type(w.title) == "string" and w.title:find("^World of Warcraft") ~= nil
end

hl.on("window.open", function(w)
    local ok, err = pcall(function()
        if not is_wow(w) then return end
        local ws = wow_prefix_ws(w.pid)
        if not ws then
            -- fallback: is there already another WoW window on the main workspace?
            ws = WOW_MAIN_WS
            for _, o in ipairs(hl.get_windows({ workspace = WOW_MAIN_WS }) or {}) do
                if o.address ~= w.address and is_wow(o) then ws = WOW_ALT_WS end
            end
        end
        local target = w  -- HL.WindowSelector accepts the window object itself
        local moved = pcall(hl.dispatch, hl.dsp.window.move({ workspace = ws, window = target, follow = false }))
        if not moved then
            -- fallback: focus it, then move the active window
            hl.dispatch(hl.dsp.focus({ window = target }))
            hl.dispatch(hl.dsp.window.move({ workspace = ws }))
        end
    end)
    if not ok then
        hl.exec_cmd("hyprctl notify 3 5000 'rgb(ff5f5f)' 'WoW workspace rule failed: " .. tostring(err):gsub("'", "") .. "'")
    end
end)

-- Battle.net: no fixed workspace. (The old config had an empty rule here as a
-- placeholder; Battle.net runs under a Steam Proton wrapper, so its real class
-- is steam_app_default — match on title ^(Battle\.net)$ if you add effects.)

-- Spotify always on workspace 8
hl.window_rule({
    name  = "spotify-workspace",
    match = { class = "^(Spotify|spotify)$" },
    workspace = "8",
})

-- virt-manager always fully opaque
hl.window_rule({
    name  = "virt-manager-opaque",
    match = { class = "^(virt-manager)$" },
    opacity = "1.0 1.0",
})

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- Blender: floating (tiling fights its popups/N-panel)
hl.window_rule({
    name  = "blender-float",
    match = { class = "^(Blender)$" },
    float = true,
})
