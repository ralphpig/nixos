# Dux Shell's login screen (dux-greeter on greetd), run inside niri. Part of the
# dux module: a host importing dux gets this login screen too, so it can't also
# import ../gdm.nix or another shell (../noctalia brings its own greeter).
# Lists every session the host's desktops register.
#
# Autologin is the host's: services.displayManager.autoLogin and defaultSession,
# which the greeter module turns into greetd's initial_session. Logging out
# lands on the greeter.
#
# Its look comes from the shell's Greeter settings tab: the autologin user's
# dms settings.json/session.json are copied in each time greetd starts.
#
# The greeter's niri has its own built-in config; /etc/greetd/niri_overrides.kdl
# (below) is included after it.
{ inputs, ... }:
{
  flake.modules.nixos.dux =
    {
      config,
      lib,
      options,
      ...
    }:
    let
      inherit (config.services.displayManager) autoLogin;
      compositor = config.programs.dms-greeter.compositor.name;
      cursor = if options ? stylix then config.stylix.cursor else null;
      keyboard = import ../_keyboard.nix; # shared with the desktops
    in
    {
      imports = [ inputs.dux-greeter.nixosModules.default ];

      programs.dms-greeter = {
        enable = true;
        compositor.name = "niri";
        configHome = lib.mkIf (autoLogin.user != null) config.users.users.${autoLogin.user}.home;
      };

      environment.etc."greetd/niri_overrides.kdl".text = ''
        // Same monitor modes as the session (otherwise niri picks the
        // monitor's preferred mode, which can be 60 Hz). A copy taken at
        // rebuild: changes made in the shell's settings reach the greeter
        // on the next rebuild.
        ${builtins.readFile ../niri/config/niri-dms/outputs.kdl}

        input {
            keyboard {
                xkb {
                    layout "${keyboard.layout}"
                }
                repeat-delay ${toString keyboard.repeatDelay}
                repeat-rate ${toString (1000 / keyboard.repeatInterval)}
            }
        }
        ${lib.optionalString (cursor != null) ''
          // The greeter only sets a cursor theme when settings.json names
          // one; without one niri falls back to its oversized built-in cursor
          cursor {
              xcursor-theme "${cursor.name}"
              xcursor-size ${toString cursor.size}
          }
        ''}
      '';

      # Type=idle holds greetd back until other boot jobs finish (up to 5s),
      # leaving a blank console between the boot splash and the greeter
      systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";

      assertions = [
        {
          assertion = !config.services.displayManager.gdm.enable;
          message = "dux (which brings dux-greeter) and gdm are both enabled; import only one login screen.";
        }
        {
          # Otherwise the greeter still builds with pkgs.<compositor>, but
          # without what the compositor's module sets up (graphics, polkit...)
          assertion = config.programs.${compositor}.enable or false;
          message = "dux-greeter runs inside ${compositor}, but programs.${compositor} isn't enabled; import the ${compositor} module on this host or change compositor.name.";
        }
      ];
    };
}
