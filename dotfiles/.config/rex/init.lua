-- Rex configuration: https://www.superlogical.com/rex/docs
-- App settings (theme, font, tabs) aren't configurable here, see
-- up/tasks/defaults_gib.yaml.

-- Bind a key, first removing anything else on it (including Rex's defaults).
local function bind(key, action, args)
  rex.unbind(key)
  rex.bind(key, action, args)
end

-- cmd+r renames the session instead of refreshing it.
bind("cmd+r", "session.rename")
bind("shift+cmd+r", "client.tab.rename")

-- Mirrors kitty.conf, cmux.json and ghostty/config. Needs "Hide Rex" moved
-- off cmd+h, see up/tasks/defaults.yaml.

-- Tabs.
bind("cmd+h", "client.tab.previous")
bind("cmd+i", "client.tab.next")
bind("cmd+a", "client.tab.move.backward")
bind("cmd+s", "client.tab.move.forward")
-- Select all moves off cmd+a.
bind("shift+cmd+a", "pane.select_all")

-- Panes.
bind("cmd+left", "pane.focus.left")
bind("cmd+right", "pane.focus.right")
bind("cmd+up", "pane.focus.up")
bind("cmd+down", "pane.focus.down")
bind("shift+cmd+h", "pane.focus_previous")
bind("shift+cmd+i", "pane.focus_next")
bind("cmd+d", "pane.split", { direction = "right" })
bind("shift+cmd+d", "pane.split", { direction = "down" })
