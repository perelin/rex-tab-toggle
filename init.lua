-- Defines the action `tab_toggle`: jump back and forth between the two most
-- recently used tabs, across hosts. Bind a key to it in your own init.lua.
--
-- The app's own Navigate Back history knows which tab came before, but it is
-- pane-level and only walks one way. So this remembers its own last jump:
-- still in the tab it landed in -> return to the origin, otherwise -> back.
--
-- Where a plain "back" lands is unknown (queued actions keep the context of
-- the key press), so after one, any other tab counts as the landing tab.

local last_jump = nil -- { from = tab, to = tab or nil, undo = navigate action }

local BACK, FORWARD = "client.navigate.back", "client.navigate.forward"

local navigates = {} -- client ID -> whether that app has Navigate Back

-- Rex for iOS runs the remote server's configuration but has no Navigate Back.
-- With ctx.server set, the client is a desktop app and not known to that server.
local function can_navigate(ctx)
  local id = ctx.client_id
  if ctx.server or not id then return true end
  if navigates[id] == nil then
    local info = rex.call("client.inspect", { client_id = id })
    if not info or not info.actions then return true end
    navigates[id] = false
    for _, a in ipairs(info.actions) do
      if a.name == BACK then navigates[id] = true end
    end
  end
  return navigates[id]
end

local function contains(value, id)
  if value == id then return true end
  if type(value) ~= "table" then return false end
  for _, v in pairs(value) do
    if contains(v, id) then return true end
  end
  return false
end

local function current_tab(ctx)
  if not ctx.session_id then return nil end
  local api = ctx.server and rex.server(ctx.server) or rex
  local view = api.session.view{ session_id = ctx.session_id }
  if not view then return nil end
  local window_id = view.active_window_id
  for _, w in ipairs(view.windows or {}) do
    if ctx.block_id and contains(w, ctx.block_id) then window_id = w.window_id end
  end
  if not window_id then return nil end
  return {
    key = (ctx.server or "local") .. "|" .. window_id,
    server = ctx.server,
    session_id = ctx.session_id,
    window_id = window_id,
    block_id = ctx.block_id,
  }
end

rex.action{
  name = "tab_toggle",
  title = "Toggle Last Used Tab",
  description = "Jump back and forth between the two most recently used tabs, across hosts.",
  category = "Tabs",
  keywords = "mru recent last tab toggle",
  run = function(ctx)
    if not can_navigate(ctx) then
      rex.client.queue("client.tab.next")
      return true
    end

    local here = current_tab(ctx)
    if not here then
      last_jump = nil
      rex.client.queue(BACK)
      return true
    end

    local j = last_jump
    local returning = j and here.key ~= j.from.key and (not j.to or j.to.key == here.key)
    if not returning then
      last_jump = { from = here, undo = FORWARD }
      rex.client.queue(BACK)
      return true
    end

    -- Moving between panes after the jump breaks the way back through the
    -- history. session.select still works then, but only finds local sessions.
    local target = j.from
    local untouched = j.to and j.to.block_id == here.block_id
    if untouched or target.server then
      last_jump = { from = here, to = target, undo = j.undo == BACK and FORWARD or BACK }
      rex.client.queue(j.undo)
    else
      last_jump = { from = here, to = target, undo = BACK }
      rex.client.queue("session.select", { session_id = target.session_id, window_id = target.window_id })
    end
    return true
  end,
}
