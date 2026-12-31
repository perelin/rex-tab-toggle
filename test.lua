-- Runs init.lua against a simulated navigation history. It doesn't touch the
-- running app. Usage, from this directory: rex do ./test.lua
--
-- Pane names are <tab><pane>. Tabs A-C are local, R and S are on a remote host.

local HOST = { R = "remote", S = "remote" }
local fails = 0

local function world(client_actions)
  client_actions = client_actions or { { name = "client.navigate.back" } }
  local W = { hist = { "A1" }, pos = 1 }
  local actions, queue = {}, {}

  local function session(tabs)
    return { view = function()
      local windows = {}
      for _, t in ipairs(tabs) do
        windows[#windows + 1] = { window_id = t, layout = { { id = t .. "1" }, { id = t .. "2" } } }
      end
      return { active_window_id = tabs[1], windows = windows }
    end }
  end

  local fake = {
    action = function(a) actions[a.name] = a end,
    session = session{ "A", "B", "C" },
    server = function() return { session = session{ "R", "S" } } end,
    call = function(method)
      assert(method == "client.inspect")
      return { actions = client_actions }
    end,
    client = { queue = function(name, args) queue[#queue + 1] = { name, args } end },
  }

  function W.go(pane)
    for i = #W.hist, W.pos + 1, -1 do W.hist[i] = nil end
    W.hist[#W.hist + 1] = pane
    W.pos = #W.hist
  end

  local function perform(name, args)
    if name == "client.navigate.back" then
      W.pos = math.max(1, W.pos - 1)
    elseif name == "client.navigate.forward" then
      W.pos = math.min(#W.hist, W.pos + 1)
    elseif name == "session.select" then
      assert(not HOST[args.window_id], "session.select cannot reach remote sessions")
      W.go(args.window_id .. "1")
    elseif name == "client.tab.next" then
      W.go("C1")
    else
      error("unexpected action " .. name)
    end
  end

  function W.press(want, label)
    local pane = W.hist[W.pos]
    local host = HOST[pane:sub(1, 1)]
    actions.tab_toggle.run({ session_id = host or "local", block_id = pane, server = host, client_id = "app" }, {})
    local todo = queue
    queue = {}
    for _, q in ipairs(todo) do perform(q[1], q[2]) end
    local got = W.hist[W.pos]:sub(1, 1)
    if got ~= want then fails = fails + 1 end
    print(string.format("%-4s %s: %s (want %s)", got == want and "ok" or "FAIL", label, got, want))
  end

  local chunk = assert(loadfile("init.lua"))
  setfenv(chunk, setmetatable({ rex = fake }, { __index = _G }))
  chunk()
  return W
end

local function ping_pong(label, visits, first, second)
  local W = world()
  for _, pane in ipairs(visits) do W.go(pane) end
  for _ = 1, 3 do
    W.press(first, label)
    W.press(second, label)
  end
end

ping_pong("both local", { "B1" }, "A", "B")
ping_pong("local and remote, start remote", { "R1" }, "A", "R")
ping_pong("local and remote, start local", { "R1", "A1" }, "R", "A")
ping_pong("both remote", { "R1", "S1" }, "R", "S")

local W = world()
W.go("B1"); W.press("A", "manual switch"); W.press("B", "manual switch")
W.go("C1"); W.press("B", "manual switch, after"); W.press("C", "manual switch, return")

W = world()
W.go("R1"); W.press("A", "manual remote switch"); W.press("R", "manual remote switch")
W.go("S1"); W.press("R", "manual remote switch, after"); W.press("S", "manual remote switch, return")

W = world()
W.go("B1"); W.press("A", "pane change after jump")
W.go("A2"); W.press("B", "pane change after jump, return")

W = world()
W.press("A", "only one tab")

W = world{ { name = "client.tab.next" } }
W.go("B1"); W.press("C", "app without Navigate Back shows the next tab")

-- Known limits, pinned so that a change in behavior is noticed (see README).
W = world()
W.go("B1"); W.press("A", "limit: manual switch after a single jump")
W.go("C1"); W.press("B", "limit: goes to the origin, not to A")

W = world()
W.go("R1"); W.press("A", "limit: same with a remote origin")
W.go("S1"); W.press("S", "limit: first press does nothing"); W.press("A", "limit: second press works")

W = world()
W.go("B1"); W.go("B2"); W.press("B", "limit: split, first press only changes the pane")
W.press("A", "limit: split, second press changes the tab")

print("fails: " .. fails)
if fails > 0 then error("test failed", 0) end
