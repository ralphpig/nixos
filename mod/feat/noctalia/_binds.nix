# Keybinds that drive the shell rather than the compositor. Same shape (and
# keys) as ../dux/_binds.nix, so a compositor renders whichever shell it runs
# (../niri/_binds.nix).
#
# Commands: run through `sh -c`. Shell actions go through `noctalia msg ...`
# (list them with `noctalia msg --help`).
let
  msg = args: "noctalia msg ${args}";
in
{
  # Plain binds
  commands = {
    "Super+Return" = "ghostty";
    "Super+space" = msg "panel-toggle launcher";
    "Super+C" = msg "panel-toggle control-center"; # quick settings
    "Super+X" = msg "panel-toggle session"; # power menu
    "Super+V" = msg "panel-toggle clipboard";
    "Super+N" = msg "panel-toggle control-center notifications";
    "Super+comma" = msg "settings-toggle";
    "Super+Alt+L" = msg "session lock";
    "Print" = msg "screenshot-region";
    "Ctrl+Print" = msg "screenshot-fullscreen";
    "Alt+Print" = msg "screenshot-window";
  };

  # Media keys: work on the lock screen; `repeat` ones repeat while held
  media = {
    "XF86AudioRaiseVolume" = {
      command = msg "volume-up";
      repeat = true;
    };
    "XF86AudioLowerVolume" = {
      command = msg "volume-down";
      repeat = true;
    };
    "XF86AudioMute" = {
      command = msg "volume-mute";
      repeat = false;
    };
    "XF86AudioMicMute" = {
      command = msg "mic-mute";
      repeat = false;
    };
    "XF86AudioPlay" = {
      command = msg "media toggle";
      repeat = false;
    };
    "XF86AudioPause" = {
      command = msg "media toggle";
      repeat = false;
    };
    "XF86AudioNext" = {
      command = msg "media next";
      repeat = false;
    };
    "XF86AudioPrev" = {
      command = msg "media previous";
      repeat = false;
    };
  };
}
