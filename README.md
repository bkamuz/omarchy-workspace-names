# Workspace names

An Omarchy bar widget that shows the current workspace name beside the stock
workspace numbers, and lets you rename it in place.

The numbers stay numbers, so `Super+1` … `Super+0` keep working. Until you give
a workspace its own name, the bar shows `Space 1`, `Space 2`, and so on. Click
the name, type, and press Enter. Escape cancels. An empty name restores the
default label.

Names are stored separately from Hyprland, keyed by workspace id, in
`$XDG_STATE_HOME/omarchy/workspace-names.json` (usually
`~/.local/state/omarchy/workspace-names.json`). The file is watched, so a
manual edit shows up without restarting the shell.

On a vertical bar the name does not fit, so the widget shows a tag icon and
puts the name in the tooltip. Click the icon to rename.

## Install

```bash
omarchy plugin add https://github.com/bkamuz/omarchy-workspace-names.git --enable
omarchy bar put kamuz.workspace-names --after omarchy.workspaces
```

The widget belongs on the left, immediately after `omarchy.workspaces`.

## Usage

- The bar shows the focused workspace name on that monitor.
- Left-click the name to edit it in place.
- Enter saves. Escape cancels.
- Clear the field and press Enter to return to `Space N`.

Names are plain text, trimmed, and limited to 32 characters.

## Dependencies

Omarchy with `omarchy-shell` and Hyprland. No extra packages.

## Removal

```bash
omarchy plugin remove kamuz.workspace-names
rm -f ~/.local/state/omarchy/workspace-names.json
```

Removing the plugin leaves the names file in place until you delete it.

## License

MIT
