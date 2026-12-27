class_name ModLua
extends RefCounted

const MEMORY =  64 * 1024 * 1024
const BUDGET =  20000000
const MAX_ERRORS =  20
const MAX_LOG =  200
const LOG_LINE_MAX =  1000
const PRINTS_PER_SEC =  20
const DATA_MAX =  1024 * 1024
const SOURCE_MAX =  1024 * 1024
const API_NAMES =  ["time", "is_host", "players", "local_player", "bodies", "kind", "exists", "name", "display_name", "pos", "eye", 
	"velocity", "mass", "health", "aim", "raycast", "spawn", "remove", "explode", "impulse", "damage", "heal", "kill", 
	"teleport", "give", "hud", "hint", "label", "save", "load", 
	"fx", "sound", "set", "get", "props", "zone", "unzone", "zone_bodies", "set_velocity", "launch", "freeze", 
	"gravity", "joint", "unjoint", "watch", "send", "panel", "close", "image", "bar", "setting", "settings", 
	"score", "win", "match", "npc_go", "npc_attack", "npc_stop", "faction", "say", "move", "god", "shake", "fov", 
	"respawn", "ammo", "take", "timescale", "pause", "sky", "doors", "door", "switch", "blasts", "effects", 
	"spawned_count", "is_client", "yaw", "center", "shoot", 
	"rotate", "rotation", "transform", "look_at", "angular", "place", "to_world", "to_local", "shapes", "set_shapes", "layer", "nocollide", "ghost", 
	"overlap", "shapecast", "bounds", "material", "damping", "color", "scale", "reset", "reset_world", 
	"input", "knockdown", "getup", "ragdoll", "parts", "part", "push_part", "part_velocity", "sever", "decap", "fracture", 
	"limb_hp", "wound", "bandage", "gore", "freeze_part", "muscle", "anim", "anims", "attach", "detach", "hide_part", 
	"camera", "view", "cutscene", "screen", "flash", "fade", "slowmo", "text3d", "light", "decal", "fx_follow", 
	"vehicles", "vehicle", "enter", "exit", "drive", "vehicle_damage", "path", "nav_point", "chat", "team", 
	"time_of_day", "set_setting", "weapon", "camera_look", "progress", "text", "date", "touch", "lang", "sprite", 
	"ui", "ui_set", "ui_add", "ui_remove", "ui_get", "ui_anim", "ui_anim_stop", "ui_draw", "ui_focus", "ui_list", "draw", "hud_hide", "hud_style", "cursor", 
	"safe_area", "screen_size", "mouse", "to_screen", "aim_screen", "weapon_info", "measure", "image_size", "menu_button", "menu_front", "menu_open", 
	"projectile", "projectiles", "sound_stop", "sound_stop_all", "sound_set", "sound_playing", "sound_info", "sounds", "sound_length", "sound_groups", "music", 
	"weapons", "equip", "reload", "ads", "trigger", "fire", "inspect", "drop_weapon", "weapon_anim", "state", "stamina", "look", "pose", 
	"lean", "spawned", "weapon_stats", "armor", "armors", "map", "kick", "projectile_stop", "net_id", "from_net_id", "water", 
	"gunsmith", "gadget", "attachments", "attachment", "headlamp", "grab", "turret", "board", "splash", 
	"weapon_recoil", "weapon_handling", "weapon_scope", "weapon_mount", "weapon_hold", "feel", "zoom", "view_offset", 
	"npc_speed", "fire_mode", "beam", "model_anim", "model_anims", "model_anim_state", "anim_set", "anim_state", "npc_control", "joint_motor", "joint_angle", "force", "usage"] + ModNav.NAMES
const GUI_OK =  ["ui", "ui_set", "ui_add", "ui_remove", "ui_get", "ui_anim", "ui_anim_stop", "ui_draw", "ui_focus", "ui_list", "draw", "hud_hide", "hud_style", "safe_area", 
	"cursor", "screen_size", "mouse", "to_screen", "aim_screen", "weapon_info", "measure", "image_size"]
const CLIENT_OK =  ["time", "is_host", "is_client", "players", "local_player", "bodies", "kind", "exists", "name", "display_name", "pos", 
	"eye", "velocity", "mass", "health", "aim", "raycast", "hud", "hint", "label", "save", "load", "fx", "sound", 
	"panel", "close", "image", "bar", "setting", "settings", "send", "shake", "fov", "get", "doors", "blasts", "effects", 
	"match", "yaw", "center", "rotation", "transform", "to_world", "to_local", "shapes", "overlap", "shapecast", "bounds", "input", "parts", "part", 
	"anims", "camera", "view", "cutscene", "screen", "flash", "fade", "text3d", "light", "decal", "fx_follow", "vehicles", 
	"vehicle", "path", "nav_point", "team", "set_setting", "weapon", "camera_look", "progress", "text", "date", "touch", "lang", "sprite", 
	"sound_stop", "sound_stop_all", "sound_set", "sound_playing", "sound_info", "sounds", "sound_length", "sound_groups", "music", "weapons", "state", "weapon_stats", "armor", "armors", "map", "sky", "time_of_day", "timescale", "faction", 
	"net_id", "from_net_id", "water", "gunsmith", "gadget", "attachments", "attachment", "headlamp", "grab", "turret", "board", 
	"splash", "weapon_recoil", "weapon_handling", "weapon_scope", "weapon_mount", "weapon_hold", "feel", "zoom", "view_offset", 
	"props", "projectiles", "menu_open", "npc_speed", "fire_mode", "beam", "model_anims", "model_anim_state", "anim_state", 
	"nav_below", "nav_distance", "nav_reachable", "nav_random", "nav_line", "nav_ready", "nav_info", "nav_links", "nav_path", "usage", "joint_angle"] + GUI_OK
const BUCKETS =  {"spawn": [60.0, 120.0], "fx": [60.0, 120.0], "net": [60.0, 120.0], "shot": [120.0, 240.0]}
const CLIENT_DIR =  "scripts/client"
const MENU_DIR =  "scripts/menu"
const MENU_OK =  ["time", "is_host", "is_client", "sound", "setting", "settings", "set_setting", "save", "load", "blasts", "effects", 
	"date", "touch", "lang", "ui", "ui_set", "ui_add", "ui_remove", "ui_get", "ui_anim", "ui_anim_stop", "safe_area", "ui_draw", "ui_focus", "ui_list", "draw", 
	"screen_size", "mouse", "measure", "image_size", "menu_button", "menu_front", "menu_open", 
	"sound_stop", "sound_stop_all", "sound_set", "sound_playing", "sound_info", "sounds", "sound_length", "sound_groups", "music"]

enum Side{HOST, CLIENT, MENU}

const PRELUDE =  "\nlocal host, vecmt = ...\nlocal raw_host = host\nlocal raw_create, raw_resume, raw_yield, raw_running = coroutine.create, coroutine.resume, coroutine.yield, coroutine.running\nlocal HOSTCALL = setmetatable({}, {__tostring = function() return \"hostcall\" end})\nlocal raw_next, raw_select, raw_error, raw_type = next, select, error, type\nlocal function weigh(v, depth, left)\n  if raw_type(v) ~= \"table\" or depth > 24 then return left - 1 end\n  left = left - 1\n  for k, x in raw_next, v do\n    left = weigh(x, depth + 1, weigh(k, depth + 1, left))\n    if left < 0 then return left end\n  end\n  return left\nend\nlocal function too_big(...)\n  local left = 200000\n  for i = 1, raw_select(\"#\", ...) do\n    local v = raw_select(i, ...)\n    if raw_type(v) == \"table\" then\n      left = weigh(v, 1, left)\n      if left < 0 then return true end\n    end\n  end\n  return false\nend\nlocal BIG = \"data has too many values or refers to itself (limit 200000)\"\nhost = function(...)\n  if too_big(...) then raw_error(BIG, 3) end\n  local _, main = raw_running()\n  if main then return raw_host(...) end\n  return raw_yield(HOSTCALL, ...)\nend\nlocal function pump(co, ok, first, ...)\n  if ok and first == HOSTCALL then\n    return pump(co, raw_resume(co, host(...)))\n  end\n  return ok, first, ...\nend\ncoroutine.resume = function(co, ...)\n  return pump(co, raw_resume(co, ...))\nend\ncoroutine.wrap = function(fn)\n  local co = raw_create(fn)\n  return function(...)\n    local r = table.pack(coroutine.resume(co, ...))\n    if not r[1] then error(r[2], 2) end\n    return table.unpack(r, 2, r.n)\n  end\nend\nlocal rdb = {}\nlocal handlers = {}\nlocal timers = {}\nlocal timer_n = 0\nlocal timer_seq = 0\nlocal keys = {}\nlocal keys_up = {}\nlocal loaded = {}\nlocal props = {}\n\nlocal function api(name)\n  return function(...)\n    local r, e = host(name, ...)\n    if e ~= nil then error(e, 2) end\n    return r\n  end\nend\n\nlocal V = {}\nlocal function vec(x, y, z)\n  return setmetatable({x = x or 0, y = y or 0, z = z or 0}, vecmt)\nend\nvecmt.__index = V\nvecmt.__metatable = \"vec3\"\nvecmt.__add = function(a, b) return vec(a.x + b.x, a.y + b.y, a.z + b.z) end\nvecmt.__sub = function(a, b) return vec(a.x - b.x, a.y - b.y, a.z - b.z) end\nvecmt.__mul = function(a, b)\n  if type(a) == \"number\" then return vec(a * b.x, a * b.y, a * b.z) end\n  if type(b) == \"number\" then return vec(a.x * b, a.y * b, a.z * b) end\n  return vec(a.x * b.x, a.y * b.y, a.z * b.z)\nend\nvecmt.__div = function(a, b)\n  if type(b) == \"number\" then return vec(a.x / b, a.y / b, a.z / b) end\n  return vec(a.x / b.x, a.y / b.y, a.z / b.z)\nend\nvecmt.__unm = function(a) return vec(-a.x, -a.y, -a.z) end\nvecmt.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end\nvecmt.__tostring = function(a) return string.format(\"(%.2f, %.2f, %.2f)\", a.x, a.y, a.z) end\nfunction V.length(a) return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end\nfunction V.normalized(a)\n  local l = V.length(a)\n  if l < 1e-9 then return vec(0, 0, 0) end\n  return vec(a.x / l, a.y / l, a.z / l)\nend\nfunction V.dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end\nfunction V.cross(a, b) return vec(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) end\nfunction V.distance(a, b) return V.length(vec(a.x - b.x, a.y - b.y, a.z - b.z)) end\nfunction V.lerp(a, b, t) return vec(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t) end\nfunction V.copy(a) return vec(a.x, a.y, a.z) end\nrdb.vec = vec\n\nlocal function report(err) host(\"error\", tostring(err)) end\n\nfunction rdb.on(event, fn)\n  if type(event) ~= \"string\" or type(fn) ~= \"function\" then error(\"rdb.on(event, function)\", 2) end\n  local list = handlers[event]\n  if list == nil then\n    list = {}\n    handlers[event] = list\n    host(\"listen\", event, true)\n  end\n  list[#list + 1] = fn\n  return fn\nend\n\nfunction rdb.off(event, fn)\n  local list = handlers[event]\n  if list == nil then return end\n  for i = #list, 1, -1 do\n    if fn == nil or list[i] == fn then table.remove(list, i) end\n  end\n  if #list == 0 then\n    handlers[event] = nil\n    host(\"listen\", event, false)\n  end\nend\n\nlocal function add_timer(sec, fn, every)\n  if type(sec) ~= \"number\" or type(fn) ~= \"function\" then error(\"rdb.after / rdb.every(seconds, function)\", 3) end\n  if every then sec = math.max(sec, 0.01) end\n  timer_seq = timer_seq + 1\n  timers[timer_seq] = {at = host(\"time\") + math.max(sec, 0), every = every and sec or nil, fn = fn}\n  timer_n = timer_n + 1\n  if timer_n == 1 then host(\"listen\", \"@timer\", true) end\n  return timer_seq\nend\n\nfunction rdb.after(sec, fn) local id = add_timer(sec, fn, false) return id end\nfunction rdb.every(sec, fn) local id = add_timer(sec, fn, true) return id end\nfunction rdb.cancel(id)\n  if timers[id] ~= nil then\n    timers[id] = nil\n    timer_n = timer_n - 1\n    if timer_n == 0 then host(\"listen\", \"@timer\", false) end\n  end\nend\n\nfunction rdb.key(key, label, fn, opts)\n  if type(label) == \"function\" then fn, label, opts = label, nil, fn end\n  if type(key) ~= \"string\" or type(fn) ~= \"function\" or (opts ~= nil and type(opts) ~= \"table\") then\n    error(\"rdb.key(key, [label], function, [{weapon = id}])\", 2)\n  end\n  local up = nil\n  local o = nil\n  if opts ~= nil then\n    up = opts.release\n    if up ~= nil and type(up) ~= \"function\" then error(\"rdb.key: release = function(player) end\", 2) end\n    o = {weapon = opts.weapon, release = up ~= nil}\n  end\n  local r, e = host(\"key\", key, label or key, o)\n  if e ~= nil then error(e, 2) end\n  keys[r] = fn\n  keys_up[r] = up\n  return r\nend\n\nfunction rdb.unkey(key, weapon)\n  if type(key) ~= \"string\" then error(\"rdb.unkey(key, [weapon_id])\", 2) end\n  local r, e = host(\"unkey\", key, weapon)\n  if e ~= nil then error(e, 2) end\n  for _, i in ipairs(r) do keys[i] = nil keys_up[i] = nil end\n  return #r > 0\nend\n\nfunction rdb.prop(kind, h)\n  if type(kind) ~= \"string\" or type(h) ~= \"table\" then error(\"rdb.prop(kind, {use=, hold=, touch=, damage=, tick=})\", 2) end\n  for k, v in pairs(h) do\n    if k == \"hold_time\" then\n      if type(v) ~= \"number\" then error(\"rdb.prop: hold_time = number\", 2) end\n    elseif k == \"hold_text\" then\n      if type(v) ~= \"string\" then error(\"rdb.prop: hold_text = string\", 2) end\n    elseif (k ~= \"use\" and k ~= \"hold\" and k ~= \"touch\" and k ~= \"damage\" and k ~= \"tick\") or type(v) ~= \"function\" then\n      error(\"rdb.prop: \" .. tostring(k) .. \" (use / hold / touch / damage / tick = function)\", 2)\n    end\n  end\n  local r, e = host(\"prop\", kind, h.use ~= nil, h.touch ~= nil, h.damage ~= nil, h.tick ~= nil, h.hold ~= nil,\n    h.hold_time or 0.6, h.hold_text or \"\")\n  if e ~= nil then error(e, 2) end\n  props[kind] = h\nend\n\nlocal function resume(co, ...)\n  local ok, err = coroutine.resume(co, ...)\n  if not ok then report(err) end\nend\n\nlocal function inside(what)\n  local _, main = coroutine.running()\n  if main then error(what .. \" can only be used inside rdb.thread(function() ... end)\", 3) end\n  return (coroutine.running())\nend\n\nfunction rdb.thread(fn, ...)\n  if type(fn) ~= \"function\" then error(\"rdb.thread(function, ...)\", 2) end\n  local co = coroutine.create(fn)\n  resume(co, ...)\n  return co\nend\n\nfunction rdb.wait(sec)\n  local co = inside(\"rdb.wait\")\n  add_timer(math.max(tonumber(sec) or 0, 0), function() resume(co) end, false)\n  return coroutine.yield()\nend\n\nfunction rdb.wait_until(fn, timeout, step)\n  if type(fn) ~= \"function\" then error(\"rdb.wait_until(function, [timeout], [step])\", 2) end\n  inside(\"rdb.wait_until\")\n  local t0 = host(\"time\")\n  while not fn() do\n    if timeout ~= nil and host(\"time\") - t0 >= timeout then return false end\n    rdb.wait(step or 0)\n  end\n  return true\nend\n\nfunction rdb.wait_event(name, timeout, test)\n  if type(name) ~= \"string\" then error(\"rdb.wait_event(event, [timeout], [function(e) return true end])\", 2) end\n  local co = inside(\"rdb.wait_event\")\n  local done, tid = false, nil\n  local handler\n  handler = function(e)\n    if done or (test ~= nil and not test(e)) then return end\n    done = true\n    rdb.off(name, handler)\n    if tid ~= nil then rdb.cancel(tid) end\n    resume(co, e)\n  end\n  rdb.on(name, handler)\n  if timeout ~= nil then\n    tid = add_timer(timeout, function()\n      if done then return end\n      done = true\n      rdb.off(name, handler)\n      resume(co, nil)\n    end, false)\n  end\n  return coroutine.yield()\nend\n\nlocal weapon_hooks = {}\nlocal weapon_keys = {}\nlocal HOOKS = {fire = true, alt = true, tick = true, reload = true, reload_done = true, reload_round = true, aim = true, equip = true, holster = true, empty = true, anim_end = true, event = true, inspect = true, sprint = true, swing = true, hit = true}\nfunction rdb.weapon_script(id, h)\n  if type(id) ~= \"string\" or (h ~= nil and type(h) ~= \"table\") then\n    error(\"rdb.weapon_script(weapon_id, {fire = function(e) end, reload = , aim = , keys = {F = function(e) end}, ...} | nil)\", 2)\n  end\n  for _, k in ipairs(weapon_keys[id] or {}) do host(\"unkey\", k, id) end\n  weapon_keys[id] = nil\n  if h == nil then\n    weapon_hooks[id] = nil\n    local r, e = host(\"weapon_script\", id, nil)\n    if e ~= nil then error(e, 2) end\n    return r\n  end\n  local what = {}\n  local wk = nil\n  for k, v in pairs(h) do\n    if k == \"keys\" then\n      if type(v) ~= \"table\" then error(\"rdb.weapon_script: keys = {F = function(e) end}\", 2) end\n      wk = v\n    elseif HOOKS[k] and type(v) == \"function\" then\n      what[#what + 1] = k\n    else\n      error(\"rdb.weapon_script: \" .. tostring(k) .. \" (fire / alt / tick / reload / reload_done / reload_round / aim / equip / holster / empty / anim_end / event / inspect / sprint / swing / hit = function, keys = table)\", 2)\n    end\n  end\n  local r, e = host(\"weapon_script\", id, what)\n  if e ~= nil then error(e, 2) end\n  weapon_hooks[id] = h\n  if wk ~= nil then\n    local list = {}\n    for key, v in pairs(wk) do\n      local label, fn = nil, v\n      if type(v) == \"table\" then label, fn = v[1] or v.label, v[2] or v.fn end\n      if type(key) ~= \"string\" or type(fn) ~= \"function\" then\n        error(\"rdb.weapon_script: keys = {F = function(e) end} or {F = {\\\"label\\\", function(e) end}}\", 2)\n      end\n      rdb.key(key, label or key, function(player) return fn({player = player, weapon = id, key = key}) end, {weapon = id})\n      list[#list + 1] = key\n    end\n    weapon_keys[id] = list\n  end\n  return r\nend\n\nfor _, name in ipairs(host(\"api_names\")) do\n  if rdb[name] == nil then rdb[name] = api(name) end\nend\nrdb.id = host(\"mod_id\")\nrdb.api = host(\"api_version\")\n\nprint = function(...)\n  local n = select(\"#\", ...)\n  local parts = {}\n  for i = 1, n do parts[i] = tostring((select(i, ...))) end\n  host(\"print\", table.concat(parts, \"  \"))\nend\n\nrequire = function(name)\n  if type(name) ~= \"string\" then error(\"require(name)\", 2) end\n  local key = string.gsub(name, \"%.\", \"/\")\n  if loaded[key] ~= nil then return loaded[key] end\n  local src, e = host(\"source\", key)\n  if e ~= nil then error(e, 2) end\n  local chunk, err = load(src, \"@scripts/\" .. key .. \".lua\", \"t\")\n  if chunk == nil then error(err, 2) end\n  loaded[key] = true\n  local r = chunk(key)\n  if r ~= nil then loaded[key] = r end\n  return loaded[key]\nend\n\nlocal raw_rep, raw_move = string.rep, table.move\nstring.rep = function(s, n, sep)\n  if raw_type(n) == \"number\" and n > 10000000 then raw_error(\"string.rep: count too large\", 2) end\n  return raw_rep(s, n, sep)\nend\ntable.move = function(a1, f, e, t, a2)\n  if raw_type(f) == \"number\" and raw_type(e) == \"number\" and e - f > 10000000 then raw_error(\"table.move: range too large\", 2) end\n  return raw_move(a1, f, e, t, a2)\nend\n\nlocal cg = collectgarbage\ncollectgarbage = function(opt, ...)\n  if opt == nil or opt == \"collect\" or opt == \"count\" or opt == \"step\" or opt == \"isrunning\" then return cg(opt, ...) end\n  error(\"collectgarbage('\" .. tostring(opt) .. \"') is not allowed\", 2)\nend\n\n_G.rdb = rdb\n_G.vec3 = vec\n\nlocal entries = {}\n\nfunction entries.dispatch(event, e)\n  local list = handlers[event]\n  if list == nil then return nil end\n  local result = nil\n  local n = #list\n  local copy = table.move(list, 1, n, 1, {})\n  for i = 1, n do\n    local ok, r = pcall(copy[i], e)\n    if not ok then report(r) elseif r == false then result = false end\n  end\n  return result\nend\n\nfunction entries.filter(event, e, key)\n  local list = handlers[event]\n  if list == nil then return e[key] end\n  local n = #list\n  local copy = table.move(list, 1, n, 1, {})\n  for i = 1, n do\n    local ok, r = pcall(copy[i], e)\n    if not ok then report(r)\n    elseif r == false then e[key] = false return false\n    elseif r ~= nil and r ~= true then\n      if too_big(r) then report(BIG) else e[key] = r end\n    end\n  end\n  return e[key]\nend\n\nfunction entries.prop(kind, what, e)\n  local h = props[kind]\n  if h == nil or h[what] == nil then return nil end\n  local ok, r = pcall(h[what], e)\n  if not ok then report(r) return nil end\n  if too_big(r) then report(BIG) return nil end\n  return r\nend\n\nfunction entries.weapon(id, what, e)\n  local h = weapon_hooks[id]\n  if h == nil or h[what] == nil then return nil end\n  local ok, r = pcall(h[what], e)\n  if not ok then report(r) return nil end\n  if too_big(r) then report(BIG) return nil end\n  return r\nend\n\nfunction entries.props_tick(list, dt)\n  for kind, ids in pairs(list) do\n    local h = props[kind]\n    if h ~= nil and h.tick ~= nil then\n      for i = 1, #ids do\n        local ok, err = pcall(h.tick, {body = ids[i], kind = kind, dt = dt})\n        if not ok then report(err) end\n      end\n    end\n  end\nend\n\nfunction entries.tick(dt, now)\n  if timer_n > 0 then\n    local due = nil\n    for id, t in pairs(timers) do\n      if t.at <= now then\n        due = due or {}\n        due[#due + 1] = id\n      end\n    end\n    if due ~= nil then\n      table.sort(due)\n      for i = 1, #due do\n        local id = due[i]\n        local t = timers[id]\n        if t ~= nil then\n          if t.every ~= nil then\n            t.at = t.at + t.every\n            if t.at <= now then t.at = now + t.every end\n          else\n            timers[id] = nil\n            timer_n = timer_n - 1\n            if timer_n == 0 then host(\"listen\", \"@timer\", false) end\n          end\n          local ok, err = pcall(t.fn)\n          if not ok then report(err) end\n        end\n      end\n    end\n  end\n  if handlers.tick ~= nil then entries.dispatch(\"tick\", {dt = dt, time = now}) end\nend\n\nfunction entries.key(id, player, down)\n  local fn = keys[id]\n  if down == false then fn = keys_up[id] end\n  if fn == nil then return nil end\n  local ok, err = pcall(fn, player)\n  if not ok then report(err) end\n  return nil\nend\n\nreturn entries\n"






























































































































































































































































































































































































































































static var memory =  MEMORY
static var budget =  BUDGET
static var log_max =  MAX_LOG
static var history =  {}
static var last_ms =  {}
static var current: ModLua

var pack: ModPack
var client =  false
var menu =  false
var skip =  {}
var vm: Object
var usec =  0
var usec_frame =  0
var logged =  0
var ms_avg =  0.0
var ms_peak =  0.0
var throttled =  false
var _buckets =  {}
var listens =  {}
var keys: Array = []
var _key_seq =  -1
var data =  {}
var data_dirty =  false
var output =  PackedStringArray()
var error_count =  0
var _seen =  {}
var _print_sec =  0
var _prints =  0


static func supported() -> bool:
	return Native.on and ClassDB.class_exists(&"LuaVM")


static func scripts_of(p: ModPack) -> PackedStringArray:
	return Mods.files(p, "scripts", "lua")


static func entry_scripts(p: ModPack, side: Variant = false) -> PackedStringArray:
	var s: int = (Side.CLIENT if bool(side) else Side.HOST) if side is bool else int(side)
	var out =  PackedStringArray()
	for rel in scripts_of(p):
		match s:
			Side.CLIENT:
				if rel.begins_with(CLIENT_DIR + "/") and rel.count("/") == 2:
					out.append(rel)
			Side.MENU:
				if rel.begins_with(MENU_DIR + "/") and rel.count("/") == 2:
					out.append(rel)
			_:
				if rel.count("/") == 1:
					out.append(rel)
	out.sort()
	var main =  out.find("scripts/main.lua")
	if main > 0:
		out.remove_at(main)
		out.insert(0, "scripts/main.lua")
	return out


static func has_scripts(p: ModPack, side: Variant = false) -> bool:
	if not entry_scripts(p, side).is_empty():
		return true
	for l: Variant in p.layers:
		if not entry_scripts(l as ModPack, side).is_empty():
			return true
	return false


static func read_source(p: ModPack, rel: String) -> Variant:
	var file =  p.path(rel)
	if file == "" or not FileAccess.file_exists(file):
		return null
	var f =  FileAccess.open(file, FileAccess.READ)
	if f == null or f.get_length() > SOURCE_MAX:
		return null
	return f.get_as_text()


static func verify(p: ModPack) -> void :
	var files =  scripts_of(p)
	if files.is_empty():
		return
	var vm_check: Object = Native.make(&"LuaVM")
	if vm_check == null:
		p.warn(Lang.t("当前平台不支持模组脚本，脚本未执行"))
		return
	if not vm_check.call("open", memory, budget):
		p.error(Lang.t("脚本引擎启动失败：%s") % str(vm_check.call("last_error")))
		return
	for rel in files:
		var src: Variant = read_source(p, rel)
		if src == null:
			p.error(Lang.t("无法打开文件或文件过大：%s") % rel)
			continue
		var err =  str(vm_check.call("check", rel, src))
		if err != "":
			p.error(err)
	vm_check.call("close")


func _init(of: ModPack, side_client =  false, side_menu =  false) -> void :
	pack = of
	client = side_client or side_menu
	menu = side_menu


func now() -> float:
	return ModMenu.clock if menu else ModScripts.clock


func start() -> bool:
	vm = Native.make(&"LuaVM")
	if vm == null:
		return false
	var v: Object = vm
	if not v.call("open", memory, budget):
		_fail(Lang.t("脚本引擎启动失败：%s") % str(v.call("last_error")))
		vm = null
		return false
	v.call("set_host", _host)
	_load_data()
	var err =  str(v.call("boot", PRELUDE))
	if err != "":
		_fail("prelude: " + err)
		stop()
		return false
	var side =  Side.MENU if menu else (Side.CLIENT if client else Side.HOST)
	for rel in entry_scripts(pack, side):
		if vm == null:
			return false
		var src: Variant = read_source(pack, rel)
		if src == null:
			_fail(Lang.t("无法打开文件或文件过大：%s") % rel)
			stop()
			return false
		err = str(v.call("run", rel, src))
		if err != "":
			_fail(_explain(v, err))
			stop()
			return false
	for l: Variant in pack.layers:
		var sub =  l as ModPack
		if skip.has(sub.id):
			continue
		for rel in entry_scripts(sub, side):
			if vm == null:
				return false
			var src: Variant = read_source(sub, rel)
			if src == null:
				_fail("%s:%s: %s" % [sub.id, rel, Lang.t("无法打开文件或文件过大")])
				continue
			err = str(v.call("run", sub.id + ":" + rel, src))
			if err != "":
				_fail(_explain(v, err))
				if bool(v.call("killed")) or err.contains("not enough memory"):
					stop()
					return false
	return vm != null


func stop() -> void :
	if vm != null:
		var v: Object = vm
		vm = null
		v.call("close")
		if not client:
			last_ms[pack.id] = ms_avg
	listens.clear()
	ModSound.lua_stopped(self)
	_save_data()
	if not keys.is_empty():
		keys.clear()
		ModScripts.keys_changed()
	ModScripts.listens_changed()


func running() -> bool:
	return vm != null


func wants(event: String) -> bool:
	return vm != null and listens.has(event)


func emit(event: String, payload: Variant) -> Variant:
	if vm == null or not listens.has(event):
		return null
	return _invoke("dispatch", [event, payload])


func tick(dt: float, now: float) -> void :
	if vm != null and (listens.has("@timer") or listens.has("tick")):
		_invoke("tick", [dt, now])


func press(index: int, player_id: Variant, down =  true) -> void :
	if vm != null:
		_invoke("key", [index, player_id, down])


func _invoke(entry: String, args: Array) -> Variant:
	var v: Object = vm
	var t0 =  Time.get_ticks_usec()
	var r: Variant = v.call("invoke", entry, args)
	var spent =  Time.get_ticks_usec() - t0
	usec += spent
	usec_frame += spent
	if vm != v:
		return null
	var err =  str(v.call("last_error"))
	if err != "" and err != "closed":
		_fail(_explain(v, err))
		if bool(v.call("killed")) or err.contains("not enough memory") or int(v.call("calls_deep")) == 0:
			stop()
	return r


func _explain(v: Object, err: String) -> String:
	if bool(v.call("killed")) and err.contains("instruction budget exceeded"):
		var at =  err.get_slice(": instruction budget exceeded", 0)
		if at.contains(": "):
			at = at.get_slice(": ", at.get_slice_count(": ") - 1)
		return (at + ": " if at != err else "") + Lang.t("脚本运行超时（可能存在死循环），已停止")
	if err.contains("not enough memory"):
		return Lang.t("脚本内存超过上限 %d MB，脚本已停止") % int(memory / (1024 * 1024))
	return err


func _fail(text: String) -> void :
	error_count += 1
	if _seen.has(text) or error_count > MAX_ERRORS:
		return
	_seen[text] = true
	pack.error(text)
	for l: Variant in pack.layers:
		if text.begins_with((l as ModPack).id + ":"):
			(l as ModPack).error(text)
	_log("[error] " + text)
	ModScripts.errors_changed(pack, text)


func _log(text: String) -> void :
	if text.length() > LOG_LINE_MAX:
		text = text.left(LOG_LINE_MAX) + "…"
	logged += 1
	output.append(text)
	if output.size() > log_max:
		output = output.slice(output.size() - log_max)
	var h: PackedStringArray = history.get(pack.id, PackedStringArray())
	h.append(("[client] " if client else "") + text)
	if h.size() > MAX_LOG:
		h = h.slice(h.size() - MAX_LOG)
	history[pack.id] = h
	var sec =  Time.get_ticks_msec() / 1000
	if sec != _print_sec:
		_print_sec = sec
		_prints = 0
	_prints += 1
	if _prints <= PRINTS_PER_SEC:
		print("[mod %s] %s" % [pack.id, text])


func _host(name: String, args: Array) -> Variant:
	match name:
		"listen":
			var ev =  str(args[0]) if args.size() > 0 else ""
			if args.size() > 1 and bool(args[1]):
				listens[ev] = true
			else:
				listens.erase(ev)
			ModScripts.listens_changed()
			return null
		"print":
			_log(str(args[0]) if args.size() > 0 else "")
			return null
		"error":
			var msg =  str(args[0]) if args.size() > 0 else "?"
			if vm != null and (bool(vm.call("killed")) or msg.contains("not enough memory")):
				_fail(_explain(vm, msg))
				stop()
			else:
				_fail(msg)
			return null
		"mod_id":
			return pack.id
		"api_version":
			return Mods.API
		"api_names":
			return API_NAMES
		"source":
			return _source(str(args[0]) if args.size() > 0 else "")
		"key":
			return _key(args)
		"prop":
			if client:
				return bad(Lang.t("客户端脚本不能调用 rdb.prop（仅主机脚本可修改世界）"))
			return ModWorld.register_prop(self, str(args[0]) if args.size() > 0 else "", args.slice(1))
		"save":
			return _save(args)
		"weapon_script":
			if args.size() > 1 and args[1] == null:
				return ModArms.unregister(self, str(args[0]) if args.size() > 0 else "")
			return ModArms.register(self, str(args[0]) if args.size() > 0 else "", args[1] if args.size() > 1 and args[1] is Array else [])
		"unkey":
			return _unkey(args)
		"load":
			return data.get(str(args[0]), null) if args.size() > 0 else null
	var was =  current
	current = self
	var r: Variant = ModApi.run(self, name, args)
	current = was
	return r


static func report(text: String) -> void :
	if current != null:
		current._fail(text)


func usage() -> Dictionary:
	var left =  {}
	var t =  now()
	for k: String in BUCKETS:
		var rate: Array = BUCKETS[k]
		var b: Array = _buckets.get(k, [float(rate[1]), t])
		left[k] = {"left": minf(float(rate[1]), float(b[0]) + (t - float(b[1])) * float(rate[0])), "max": float(rate[1]), "per_second": float(rate[0])}
	var mem =  int(vm.call("memory")) if vm != null else 0
	return {"memory": mem, "memory_max": memory, "frame_ms": usec_frame / 1000.0, "rates": left}


func spend(cost: float, bucket =  "spawn") -> bool:
	var now =  now()
	var rate: Array = BUCKETS.get(bucket, BUCKETS.spawn)
	var b: Array = _buckets.get(bucket, [float(rate[1]), now])
	var tokens =  minf(float(rate[1]), float(b[0]) + (now - float(b[1])) * float(rate[0]))
	if tokens < cost:
		_buckets[bucket] = [tokens, now]
		return false
	_buckets[bucket] = [tokens - cost, now]
	return true


func frame_done() -> void :
	var ms =  usec_frame / 1000.0
	usec_frame = 0
	ms_avg = lerpf(ms_avg, ms, 0.05)
	ms_peak = maxf(ms_peak * 0.995, ms)


func invoke(entry: String, args: Array) -> Variant:
	if vm == null:
		return null
	return _invoke(entry, args)


func bad(text: String) -> Variant:
	if vm != null:
		vm.call("fail", text)
	return null


func _source(key: String) -> Variant:
	var rel =  "scripts/%s.lua" % key
	var src: Variant = read_source(pack, rel)
	if src == null:
		return bad(Lang.t("未找到脚本 %s") % rel)
	return src


func _key(args: Array) -> Variant:
	var key =  str(args[0]) if args.size() > 0 else ""
	var label =  str(args[1]) if args.size() > 1 else key
	var action =  ModScripts.action_of(key)
	var code =  OS.find_keycode_from_string(key) if not key.begins_with("@") else KEY_NONE
	if key.begins_with("@") and action == "":
		return bad(Lang.t("未知的内置动作 %s") % key)
	if action == "" and code == KEY_NONE:
		return bad(Lang.t("未知按键 %s") % key)
	var opts: Dictionary = args[2] if args.size() > 2 and args[2] is Dictionary else {}
	var weapon =  str(opts.get("weapon", "")) if opts.get("weapon") != null else ""
	var release =  bool(opts.get("release", false))
	var replace =  bool(opts.get("replace", false))
	for k: Dictionary in keys:
		if _same_key(k, action, code) and str(k.get("weapon", "")) == weapon:
			k.label = label.left(16)
			k.release = release
			k.replace = replace
			ModScripts.keys_changed()
			return int(k.index)
	_key_seq += 1
	var row =  {"index": _key_seq, "key": "@" + action if action != "" else key, "label": label.left(16), "code": int(code), "lua": self, 
		"client": client, "weapon": weapon, "release": release, "replace": replace, "action": action}

	keys.append(row)
	ModScripts.keys_changed()
	return int(row.index)


static func _same_key(k: Dictionary, action: String, code: int) -> bool:
	if action != "":
		return str(k.get("action", "")) == action
	return str(k.get("action", "")) == "" and int(k.code) == code


func _unkey(args: Array) -> Variant:
	var key =  str(args[0]) if args.size() > 0 else ""
	var action =  ModScripts.action_of(key)
	var code =  OS.find_keycode_from_string(key) if not key.begins_with("@") else KEY_NONE
	var weapon: Variant = args[1] if args.size() > 1 else null
	var out =  []
	if action == "" and code == KEY_NONE:
		return out
	for k: Dictionary in keys.duplicate():
		if _same_key(k, action, code) and (weapon == null or str(k.get("weapon", "")) == str(weapon)):
			out.append(int(k.index))
			keys.erase(k)
	if not out.is_empty():
		ModScripts.keys_changed()
	return out


func _save(args: Array) -> Variant:
	if args.is_empty():
		return bad("rdb.save(key, value)")
	var k =  str(args[0])
	var v: Variant = args[1] if args.size() > 1 else null
	var next =  data.duplicate()
	if v == null:
		next.erase(k)
	else:
		next[k] = v
	if JSON.stringify(next).length() > DATA_MAX:
		return bad(Lang.t("存档超过 %d KB") % int(DATA_MAX / 1024))
	data = next
	data_dirty = true
	return true


func _data_file() -> String:
	return Mods.root().path_join("_data").path_join(pack.id + (".menu.json" if menu else (".client.json" if client else ".json")))


func _load_data() -> void :
	data = {}
	var file =  _data_file()
	if menu and not FileAccess.file_exists(file):
		file = file.trim_suffix(".menu.json") + ".client.json"
	var f =  FileAccess.open(file, FileAccess.READ)
	if f == null or f.get_length() > DATA_MAX * 2:
		return
	var v: Variant = JSON.parse_string(f.get_as_text())
	if v is Dictionary:
		data = _ints(v)


static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 9e+15:
		return int(v)
	if v is Array:
		var a: Array = []
		for x: Variant in v:
			a.append(_ints(x))
		return a
	if v is Dictionary:
		var d =  {}
		for k: Variant in v:
			d[k] = _ints((v as Dictionary)[k])
		return d
	return v


func _save_data() -> void :
	if not data_dirty:
		return
	data_dirty = false
	DirAccess.make_dir_recursive_absolute(_data_file().get_base_dir())
	var f =  FileAccess.open(_data_file(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func flush() -> void :
	_save_data()
