-- Rex configuration: https://www.superlogical.com/rex/docs
-- App settings (theme, font, tabs) aren't configurable here, see
-- up/tasks/defaults_gib.yaml.

-- rex.bind replaces anything already on the key, Rex's defaults included.

-- cmd+r renames the session instead of refreshing it.
rex.bind("cmd+r", "session.rename")
rex.bind("shift+cmd+r", "client.tab.rename")

-- Mirrors kitty.conf, cmux.json and ghostty/config. Needs "Hide Rex" moved
-- off cmd+h, see up/tasks/defaults.yaml.

-- Tabs.
rex.bind("cmd+h", "client.tab.previous")
rex.bind("cmd+i", "client.tab.next")
rex.bind("cmd+a", "client.tab.move.backward")
rex.bind("cmd+s", "client.tab.move.forward")
-- Select all moves off cmd+a.
rex.bind("shift+cmd+a", "pane.select_all")

-- Panes.
rex.bind("cmd+left", "pane.focus.left")
rex.bind("cmd+right", "pane.focus.right")
rex.bind("cmd+up", "pane.focus.up")
rex.bind("cmd+down", "pane.focus.down")
rex.bind("shift+cmd+h", "pane.focus_previous")
rex.bind("shift+cmd+i", "pane.focus_next")
rex.bind("cmd+d", "pane.split", { direction = "right" })
rex.bind("shift+cmd+d", "pane.split", { direction = "down" })
-- Swap Rex's defaults: cmd+enter zooms, shift+cmd+enter splits best fit.
rex.bind("cmd+enter", "pane.zoom")
rex.bind("shift+cmd+enter", "pane.split.auto")
