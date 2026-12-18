local Pinnacle = require("pinnacle")
local Input = require("pinnacle.input")
local Devices = require("pinnacle.input.libinput")
local Process = require("pinnacle.process")
local Output = require("pinnacle.output")
local Tag = require("pinnacle.tag")
local Window = require("pinnacle.window")
local Layout = require("pinnacle.layout")
local Snowcap = require("pinnacle.snowcap")
local clock = require("cqueues").monotime
local primaryPanel, secondaryPanel = arg[1], arg[2]

Pinnacle.setup(function()
    local super, shift, alt, ctrl = {"super"}, {"super","shift"}, {"super","alt"}, {"super","ctrl"}
    local bind, mouse = Input.keybind, Input.mousebind
    local function shell(cmd) return function() Process.spawn("sh", "-c", cmd) end end
    local function focused(action)
        return function()
            local w = Window.get_focused()
            if w then action(w) end
        end
    end
    Input.set_xkb_config({layout = "us,ru"})
    Input.set_repeat_rate(25, 600)
    Input.set_xcursor_size(24)
    Devices.for_each_device(function(d)
        local kind = d:device_type()
        if kind == "touchpad" or kind == "mouse" then
            d:set_natural_scroll(false)
            d:set_left_handed(false)
            d:set_middle_emulation(false)
            d:set_accel_profile("adaptive")
            d:set_accel_speed(0)
        end
        if kind == "touchpad" then
            d:set_tap(true)
            d:set_tap_drag(true)
            d:set_tap_drag_lock(true)
            d:set_disable_while_typing(true)
        end
    end)

    local tags, overview, half = {}, {}, {}
    local names = {"1","2","3","4","5","6","7","8","9","parked"}
    local grid = Layout.builtin.fair({outer_gaps=27.5, inner_gaps=2.5})
    local function tile(factor)
        -- Pinnacle adds the margins of adjacent leaves.
        return Layout.builtin.master_stack({
            master_count=1, master_factor=factor, outer_gaps=7.5, inner_gaps=2.5,
        })
    end
    local normal, equal = tile(0.55), tile(0.50)
    local requester = Layout.manage(function(a)
        local t = a.tags[1]
        local view = overview[a.output.name]
        local split = t and half[t.id]
        local layout = view and grid or (split and equal or normal)
        return {root_node=layout:layout(a.window_count),
                tree_id=(t and t.id or 0)*3 + (view and 2 or (split and 1 or 0))}
    end)

    local function connectors()
        local outputs = Output.get_all_enabled()
        table.sort(outputs, function(a,b) return a.name < b.name end)
        local dp, hdmi, internal
        for _,o in ipairs(outputs) do
            if o.name:match("^DP%-") then dp = dp or o
            elseif o.name:match("^HDMI%-") then hdmi = hdmi or o
            elseif o.name:match("^eDP%-") then internal = internal or o end
        end
        return dp or internal, hdmi, outputs[1]
    end
    local function panels()
        local dp, hdmi = connectors()
        if dp and primaryPanel then Process.spawn_once(primaryPanel, dp.name) end
        if hdmi and secondaryPanel then Process.spawn_once(secondaryPanel, hdmi.name) end
    end
    local ready, startup = false, nil
    Output.for_each_output(function(o)
        tags[o.name] = Tag.add(o, names)
        if #o:active_tags() == 0 then tags[o.name][1]:set_active(true) end
        if ready then panels() elseif startup then startup() end
    end)
    Output.connect_signal({pointer_enter=function(o) o:focus() end})
    Window.connect_signal({pointer_enter=function(w) w:set_focused(true) end})

    local function current()
        local o = Output.get_focused()
        if o then return o, tags[o.name] end
    end
    local function selectTag(o, t)
        overview[o.name] = nil
        t:switch_to()
    end
    for i=1,9 do
        bind(super, tostring(i), function()
            local o, ts = current()
            if ts then selectTag(o,ts[i]) end
        end)
        bind(alt, tostring(i), focused(function(w)
            local _,ts = current()
            if ts then w:move_to_tag(ts[i]) end
        end))
        bind(shift, tostring(i), function()
            local o,ts = current()
            if ts and (not ts[i]:active() or #o:active_tags()>1) then ts[i]:toggle_active() end
        end)
    end
    for key,step in pairs({Left=-1,Right=1}) do
        bind(super,key,function()
            local o,ts = current()
            if not ts then return end
            for i=1,9 do
                if ts[i]:active() then selectTag(o,ts[(i-1+step)%9+1]) return end
            end
        end)
    end
    bind(super,"0",function()
        local o,ts = current()
        if not ts then return end
        local saved = overview[o.name]
        if saved then
            selectTag(o,saved[1] or ts[1])
            for i=2,#saved do saved[i]:set_active(true) end
        else
            overview[o.name] = o:active_tags()
            for i=1,9 do ts[i]:set_active(true) end
        end
        requester:request_layout(o)
    end)

    local function direction(dir, swap)
        return focused(function(w)
            local o = w:output()
            for _,v in ipairs(w:in_direction(dir)) do
                local other = v:output()
                if o and other and o.name==other.name and v:is_on_active_tag() then
                    if swap then w:swap(v) else v:set_focused(true) end
                    return
                end
            end
        end)
    end
    for key,dir in pairs({h="left",j="down",k="up",l="right"}) do
        bind(super,key,direction(dir,false))
        bind(shift,key,direction(dir,true))
        bind(alt,key,focused(function(w)
            local dx = key=="h" and -50 or key=="l" and 50 or 0
            local dy = key=="k" and -50 or key=="j" and 50 or 0
            if w:floating() then
                local s = w:size()
                if s then w:set_geometry({width=math.max(50,s.width+dx),height=math.max(50,s.height+dy)}) end
            elseif dx~=0 then
                if #w:in_direction("right")>0 then w:resize_tile({right=dx})
                else w:resize_tile({left=-dx}) end
            elseif #w:in_direction("down")>0 then w:resize_tile({bottom=dy})
            else w:resize_tile({top=-dy}) end
        end))
    end
    local close = focused(function(w) w:close() end)
    bind(super,"Return",function() Process.spawn("walker") end)
    bind(shift,"r",function() Process.spawn("wofi","--show","drun") end)
    bind({mods=super,key="r",reload_config=true})
    bind(super,"c",close)
    bind(super,"f",focused(function(w) w:toggle_floating() w:raise() end))
    mouse(super,"btn_left",function() Window.begin_move("btn_left") end)
    mouse(super,"btn_right",function() Window.begin_resize("btn_right") end)
    mouse({"alt"},"btn_middle",function()
        local o = current()
        local t = o and o:active_tags()[1]
        if t then half[t.id]=true requester:request_layout(o) end
    end)
    mouse(ctrl,"btn_right",close)
    mouse(ctrl,"btn_middle",focused(function(w) w:toggle_fullscreen() end))
    local function padKey(id)
        if id=="py-calculator" then return "p" end
        if id=="notes" or id:find("zennotes",1,true) then return "n" end
    end
    local minimized = {}
    mouse(ctrl,"btn_left",focused(function(w)
        local o,ts = current()
        if ts then
            minimized[#minimized+1] = {win=w, tags=w:tags(), output=o.name}
            w:move_to_tag(ts[10])
        end
    end))
    bind(ctrl,"m",function()
        local o,ts = current()
        if not ts then return end
        for i=#minimized,1,-1 do
            if minimized[i].output==o.name then
                local item=table.remove(minimized,i)
                item.win:set_tags(item.tags)
                return
            end
        end
        for _,w in ipairs(ts[10]:windows()) do
            if not padKey(w:app_id():lower()) then w:move_to_tag(o:active_tags()[1]) return end
        end
    end)

    local audio = "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume "
    for key,cmd in pairs({
        XF86AudioRaiseVolume=audio.."-l 1 @DEFAULT_AUDIO_SINK@ 5%+",
        XF86AudioLowerVolume=audio.."@DEFAULT_AUDIO_SINK@ 5%-",
        XF86AudioMute="wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",
        XF86MonBrightnessUp="brightnessctl s +10%",
        XF86MonBrightnessDown="brightnessctl s 10%-",
        XF86AudioNext="playerhelper -f", XF86AudioPause="playerhelper -p", XF86AudioPrev="playerhelper -b",
        Print='mkdir -p ~/Pictures/Screenshots && area=$(slurp) && grim -g "$area" ~/Pictures/Screenshots/screenshot$(date +%s).png',
    }) do bind({},key,shell(cmd)) end

    local pads = {
        p={cmd={"nix-shell",os.getenv("HOME").."/.config/pinnacle/py-calculator.nix"}},
        n={cmd={"zennotes-desktop"}},
    }
    local function center(w,o)
        local s,p = o:logical_size(),o:loc()
        if not s or not p then return end
        local width,height = math.min(s.width-20,1380),math.min(s.height-20,820)
        w:set_floating(true)
        w:set_geometry({x=p.x+(s.width-width)//2,y=p.y+(s.height-height)//2,width=width,height=height})
    end
    for key,pad in pairs(pads) do
        bind(super,key,function()
            local o,ts = current()
            if not ts then return end
            for _,w in ipairs(Window.get_all()) do
                if padKey(w:app_id():lower())==key then pad.win=w end
            end
            for _,other in pairs(pads) do
                if other.win and other.win:is_on_active_tag() then
                    other.win:move_to_tag(ts[10])
                    if other==pad then return end
                end
            end
            if pad.win then
                pad.win:move_to_tag(o:active_tags()[1])
                center(pad.win,o)
                pad.win:raise()
                pad.win:set_focused(true)
            elseif not pad.untilTime or clock()>pad.untilTime then
                pad.untilTime=clock()+10
                Process.spawn(pad.cmd)
            end
        end)
    end
    Window.connect_signal({destroyed=function(w)
        for _,pad in pairs(pads) do
            if pad.win and pad.win.id==w.id then pad.win=nil pad.untilTime=nil end
        end
        for i=#minimized,1,-1 do
            if minimized[i].win.id==w.id then table.remove(minimized,i) end
        end
    end})
    local function decorate(w)
        if not Snowcap then return end
        local color = require("snowcap.widget").color
        w:set_decoration_mode("server_side")
        local border = Snowcap.integration.focus_border(w)
        border.thickness = 4
        border.focused_color = color.from_rgba(23/255,23/255,23/255)
        border.unfocused_color = color.from_rgba(63/255,63/255,63/255)
        border:decorate()
    end
    for _,w in ipairs(Window.get_all()) do decorate(w) end

    -- One matching initial window per launch. Later launches follow the current tag.
    local apps = {
        {"neovide","neovide"}, {"brave-origin","brave"}, {"thunar","thunar"},
        {"wezterm","wezterm"}, {"foliate","foliate"},
    }
    local pending = {}
    local function route(w)
        local id = w:app_id():lower()
        local key = padKey(id)
        if key then
            pads[key].win=w
            local o = current()
            if o then center(w,o) end
        else
            for i,app in ipairs(apps) do
                local req = pending[i]
                if req and clock()<req.expires and id:find(app[2],1,true) then
                    pending[i]=nil
                    w:move_to_tag(req.tag)
                    w:set_focused(i==1 and req.tag:active())
                    break
                end
            end
        end
    end
    -- Always return control to the rule stream, even if Snowcap disconnects.
    Window.add_window_rule(function(w)
        local ok, err = pcall(route,w)
        if not ok then print("Window rule failed",err) end
        ok,err = pcall(decorate,w)
        if not ok then print("Border failed",err) end
    end)

    startup = function()
        local dp,hdmi,first = connectors()
        local primary = dp or hdmi or first
        if not primary or not tags[primary.name] then return end
        ready=true
        primary:focus()
        Process.spawn_once("sh","-c","systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP && systemctl --user start wallpaper.service")
        panels()
        Process.spawn_once("elephant")
        Process.spawn_once("walker","-gapplication-service")
        for i,app in ipairs(apps) do
            local t=tags[primary.name][i]
            if #t:windows()==0 then
                pending[i]={tag=t,expires=clock()+45}
                if not Process.spawn_once(app[1]) then pending[i]=nil end
            end
        end
    end
    startup()
end)
