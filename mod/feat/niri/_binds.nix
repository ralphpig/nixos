# niri keybinds, as the KDL `binds` section. Imported by ./default.nix.
#
# Actions: https://yalter.github.io/niri/Configuration:-Key-Bindings
# The shell's binds (launcher, quick settings, media keys...) come from the
# running shell, `shell` ("dux" or "noctalia"): ../dux/_binds.nix or
# ../noctalia/_binds.nix, shared with other compositors and rendered here.
# With dux, Super+Shift+/ shows them all in the shell's cheat sheet; with
# noctalia it's niri's own hotkey overlay.
#
# niri lays windows out in columns on an endless horizontal strip, one strip
# per workspace; workspaces stack vertically, with an empty one always at the
# bottom. Super+drag moves a window, Super+right-drag resizes (built in).
{ lib, shell }:
let
  shellBinds =
    if shell == null then
      {
        commands = { };
        media = { };
      }
    else
      import (../. + "/${shell}/_binds.nix");

  spawn = cmd: "spawn-sh ${builtins.toJSON cmd};";

  binds =
    lib.mapAttrs (_: spawn) shellBinds.commands
    // {
      "Super+Tab" = "toggle-overview;";
      "Super+Shift+slash" =
        if shell == "dux" then spawn "dms ipc call keybinds toggle niri" else "show-hotkey-overlay;";

      # Windows
      "Super+Q" = "close-window;";
      "Super+Shift+Q" = "close-window;"; # GNOME's
      "Super+F" = "maximize-column;";
      "Super+Shift+F" = "fullscreen-window;";
      "Super+Shift+T" = "toggle-window-floating;";
      "Super+Ctrl+T" = "switch-focus-between-floating-and-tiling;";

      # Columns: cycle preset widths (1/3, 1/2, 2/3), nudge width, center
      "Super+R" = "switch-preset-column-width;";
      "Super+Shift+R" = "switch-preset-window-height;";
      "Super+minus" = ''set-column-width "-10%";'';
      "Super+equal" = ''set-column-width "+10%";'';
      "Super+Ctrl+C" = "center-column;";

      # Stack windows into a column / back out, and show a column as tabs
      "Super+bracketleft" = "consume-or-expel-window-left;";
      "Super+bracketright" = "consume-or-expel-window-right;";
      "Super+T" = "toggle-column-tabbed-display;";

      # Focus
      "Super+W" = "focus-workspace-up;";
      "Super+S" = "focus-workspace-down;";
      "Super+A" = "focus-column-or-monitor-left;";
      "Super+D" = "focus-column-or-monitor-right;";
      "Super+k" = "focus-workspace-up;";
      "Super+j" = "focus-workspace-down;";
      "Super+h" = "focus-column-or-monitor-left;";
      "Super+l" = "focus-column-or-monitor-right;";

      "Super+WheelScrollUp cooldown-ms=150" = "focus-workspace-up;";
      "Super+WheelScrollDown cooldown-ms=150" = "focus-workspace-down;";
      "Super+Shift+WheelScrollUp" = "focus-column-or-monitor-left;";
      "Super+Shift+WheelScrollDown" = "focus-column-or-monitor-right;";

      # Move
      "Super+Shift+W" = "move-column-to-workspace-up;";
      "Super+Shift+S" = "move-column-to-workspace-down;";
      "Super+Shift+A" = "move-column-left-or-to-monitor-left;";
      "Super+Shift+D" = "move-column-right-or-to-monitor-right;";
      "Super+Shift+k" = "move-column-to-workspace-up;";
      "Super+Shift+j" = "move-column-to-workspace-down;";
      "Super+Shift+h" = "move-column-left-or-to-monitor-left;";
      "Super+Shift+l" = "move-column-right-or-to-monitor-right;";
    }

    # Workspaces "1"-"10" (key 0 is 10), by name (./default.nix): go (Super) and
    # send column (Super+Shift)
    // lib.concatMapAttrs (key: n: {
      "Super+${key}" = "focus-workspace ${n};";
      "Super+Shift+${key}" = "move-column-to-workspace ${n};";
    }) (lib.genAttrs (map toString (lib.range 1 9)) lib.id // { "0" = "10"; });

  # Media keys: also on the lock screen. niri repeats held keys by default.
  mediaBinds = lib.mapAttrs' (
    key: v:
    lib.nameValuePair "${key} allow-when-locked=true${lib.optionalString (!v.repeat) " repeat=false"}" (
      spawn v.command
    )
  ) shellBinds.media;
in
''
  binds {
  ${lib.concatStrings (lib.mapAttrsToList (k: a: "    ${k} { ${a} }\n") (binds // mediaBinds))}}
''
