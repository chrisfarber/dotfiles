-- Migrated Rex configuration

-- User choice: Clear Terminal on cmd+k, Session Picker on cmd+p
rex.bind("cmd+k", "com.superlogical.terminal.clear")
rex.bind("cmd+p", "session.switch")

-- Helper action for zellij bindings that run an action and return to base mode
rex.action{
  name  = "then_normal",
  title = "Run an action and return to normal mode",
  args  = { action = "string", args = "object?" },
  run   = function(ctx, args)
    rex.client.queue(args.action, args.args or {})
    rex.client.queue("client.mode.exit_all")
  end,
}

-- zellij modes (default_mode = "locked" is Rex with no mode active;
-- zellij's "normal" mode is mapped to "unlocked")
local all_modes = { "unlocked", "pane", "tab", "resize", "move", "scroll", "session" }
for _, name in ipairs(all_modes) do
  rex.mode(name, { exclusive = true })
end

-- zellij: locked (base state, no mode active)
rex.bind("ctrl+g", "client.mode.enter", { name = "unlocked" })

-- zellij: shared_among "normal" "locked"
rex.bind("alt+[", "client.tab.previous")
rex.bind("alt+]", "client.tab.next")
rex.bind("alt+shift+[", "client.tab.move.backward")
rex.bind("alt+shift+]", "client.tab.move.forward")
rex.bind("alt+h", "pane.focus.left")
rex.bind("alt+j", "pane.focus.down")
rex.bind("alt+k", "pane.focus.up")
rex.bind("alt+l", "pane.focus.right")
rex.bind("alt+n", "pane.split.auto")
for i = 1, 9 do
  rex.bind("alt+" .. i, "client.tab.goto", { index = i })
end

rex.bind("unlocked/alt+[", "client.tab.previous")
rex.bind("unlocked/alt+]", "client.tab.next")
rex.bind("unlocked/alt+shift+[", "client.tab.move.backward")
rex.bind("unlocked/alt+shift+]", "client.tab.move.forward")
rex.bind("unlocked/alt+h", "pane.focus.left")
rex.bind("unlocked/alt+j", "pane.focus.down")
rex.bind("unlocked/alt+k", "pane.focus.up")
rex.bind("unlocked/alt+l", "pane.focus.right")
rex.bind("unlocked/alt+n", "pane.split.auto")
for i = 1, 9 do
  rex.bind("unlocked/alt+" .. i, "then_normal", { action = "client.tab.goto", args = { index = i } })
end

-- zellij: pane mode
rex.bind("pane/left", "pane.focus.left")
rex.bind("pane/down", "pane.focus.down")
rex.bind("pane/up", "pane.focus.up")
rex.bind("pane/right", "pane.focus.right")
rex.bind("pane/c", "then_normal", { action = "pane.rename" })
rex.bind("pane/d", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("pane/f", "then_normal", { action = "pane.zoom" })
rex.bind("pane/h", "pane.focus.left")
rex.bind("pane/j", "pane.focus.down")
rex.bind("pane/k", "pane.focus.up")
rex.bind("pane/l", "pane.focus.right")
rex.bind("pane/n", "then_normal", { action = "pane.split", args = { direction = "auto" } })
rex.bind("pane/p", "client.mode.enter", { name = "unlocked" })
rex.bind("pane/r", "then_normal", { action = "pane.split", args = { direction = "right" } })
rex.bind("pane/x", "then_normal", { action = "pane.close" })
rex.bind("pane/tab", "pane.focus_next")

-- zellij: tab mode
rex.bind("tab/left", "client.tab.previous")
rex.bind("tab/down", "client.tab.next")
rex.bind("tab/up", "client.tab.previous")
rex.bind("tab/right", "client.tab.next")
for i = 1, 9 do
  rex.bind("tab/" .. i, "then_normal", { action = "client.tab.goto", args = { index = i } })
end
rex.bind("tab/b", "then_normal", { action = "pane.move_to_new_tab" })
rex.bind("tab/h", "client.tab.previous")
rex.bind("tab/j", "client.tab.next")
rex.bind("tab/k", "client.tab.previous")
rex.bind("tab/l", "client.tab.next")
rex.bind("tab/n", "then_normal", { action = "client.tab.new" })
rex.bind("tab/r", "then_normal", { action = "client.tab.rename" })
rex.bind("tab/t", "client.mode.enter", { name = "unlocked" })
rex.bind("tab/x", "then_normal", { action = "client.tab.close" })

-- zellij: resize mode
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })
rex.bind("resize/shift+h", "pane.resize", { direction = "right" })
rex.bind("resize/shift+j", "pane.resize", { direction = "up" })
rex.bind("resize/shift+k", "pane.resize", { direction = "down" })
rex.bind("resize/shift+l", "pane.resize", { direction = "left" })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/r", "client.mode.enter", { name = "unlocked" })

-- zellij: move mode
rex.bind("move/left", "pane.move.left")
rex.bind("move/down", "pane.move.down")
rex.bind("move/up", "pane.move.up")
rex.bind("move/right", "pane.move.right")
rex.bind("move/h", "pane.move.left")
rex.bind("move/j", "pane.move.down")
rex.bind("move/k", "pane.move.up")
rex.bind("move/l", "pane.move.right")
rex.bind("move/m", "client.mode.enter", { name = "unlocked" })

-- zellij: scroll mode
rex.bind("scroll/alt+left", "then_normal", { action = "pane.focus.left" })
rex.bind("scroll/alt+down", "then_normal", { action = "pane.focus.down" })
rex.bind("scroll/alt+up", "then_normal", { action = "pane.focus.up" })
rex.bind("scroll/alt+right", "then_normal", { action = "pane.focus.right" })
rex.bind("scroll/alt+h", "then_normal", { action = "pane.focus.left" })
rex.bind("scroll/alt+j", "then_normal", { action = "pane.focus.down" })
rex.bind("scroll/alt+k", "then_normal", { action = "pane.focus.up" })
rex.bind("scroll/alt+l", "then_normal", { action = "pane.focus.right" })
rex.bind("scroll/s", "client.mode.enter", { name = "unlocked" })

-- zellij: shared_among "scroll" "search" (scroll mode)
rex.bind("scroll/pagedown", "client.scroll.page_down")
rex.bind("scroll/pageup", "client.scroll.page_up")
rex.bind("scroll/left", "client.scroll.page_up")
rex.bind("scroll/down", "client.scroll.lines", { count = 1 })
rex.bind("scroll/up", "client.scroll.lines", { count = -1 })
rex.bind("scroll/right", "client.scroll.page_down")
rex.bind("scroll/ctrl+b", "client.scroll.page_up")
rex.bind("scroll/ctrl+c", "then_normal", { action = "client.scroll.bottom" })
rex.bind("scroll/d", "client.scroll.pages", { count = 0.5 })
rex.bind("scroll/ctrl+f", "client.scroll.page_down")
rex.bind("scroll/h", "client.scroll.page_up")
rex.bind("scroll/j", "client.scroll.lines", { count = 1 })
rex.bind("scroll/k", "client.scroll.lines", { count = -1 })
rex.bind("scroll/l", "client.scroll.page_down")
rex.bind("scroll/u", "client.scroll.pages", { count = -0.5 })

-- zellij: session mode
rex.bind("session/o", "client.mode.enter", { name = "unlocked" })

-- zellij: shared_except / shared_among mode transitions and exits
for _, m in ipairs(all_modes) do
  rex.bind(m .. "/ctrl+g", "client.mode.exit_all")
  rex.bind(m .. "/enter", "client.mode.exit_all")
  rex.bind(m .. "/esc", "client.mode.exit_all")
end

for _, m in ipairs({ "unlocked", "pane", "tab", "resize", "scroll", "session" }) do
  rex.bind(m .. "/m", "client.mode.enter", { name = "move" })
end

for _, m in ipairs({ "unlocked", "pane", "tab", "resize", "move", "scroll" }) do
  rex.bind(m .. "/o", "client.mode.enter", { name = "session" })
end

for _, m in ipairs({ "unlocked", "pane", "resize", "move", "scroll", "session" }) do
  rex.bind(m .. "/t", "client.mode.enter", { name = "tab" })
end

for _, m in ipairs({ "unlocked", "resize", "tab", "scroll" }) do
  rex.bind(m .. "/p", "client.mode.enter", { name = "pane" })
end

for _, m in ipairs({ "unlocked", "resize", "move" }) do
  rex.bind(m .. "/s", "client.mode.enter", { name = "scroll" })
end

for _, m in ipairs({ "unlocked", "move", "scroll", "session" }) do
  rex.bind(m .. "/r", "client.mode.enter", { name = "resize" })
end
