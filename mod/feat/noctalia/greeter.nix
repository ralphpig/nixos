# Noctalia's login screen (noctalia-greeter on greetd, in its own bundled
# compositor). Part of the noctalia module: a host importing noctalia gets this
# login screen too, so it can't also import ../gdm.nix or another shell (../dux
# brings its own greeter). Lists every session the host's desktops register.
#
# Autologin is the host's: services.displayManager.autoLogin and defaultSession,
# turned into greetd's initial_session below. Logging out lands on the greeter.
#
# Its look: Stylix's palette, font, cursor and wallpaper when the host has it
# (below). Monitor layout/refresh rate: the shell's Settings → Greeter → Sync
# copies them (and its appearance) over; the autologin user can do that
# without a password.
#
# The greeter and its module are nixpkgs'.
{
  flake.modules.nixos.noctalia =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      inherit (config.services.displayManager) autoLogin sessionData;
      hasStylix = options ? stylix;
      keyboard = import ../_keyboard.nix; # shared with the desktops

      # The default session's command, from its desktop file (niri-session for
      # niri)
      autoLoginCommand = pkgs.writeShellScript "autologin-session" ''
        exec $(${lib.getExe pkgs.gnused} -n 's/^Exec=//p' \
          ${sessionData.desktops}/share/wayland-sessions/${sessionData.autologinSession}.desktop)
      '';
    in
    {
      services.displayManager.noctalia-greeter = {
        enable = true;
        passwordlessSyncUsers = lib.optional (autoLogin.user != null) autoLogin.user;

        settings = lib.mkMerge [
          {
            session.default = lib.mkIf (config.services.displayManager.defaultSession != null) config.services.displayManager.defaultSession;
            user.default = lib.mkIf (autoLogin.user != null) autoLogin.user;
            keyboard.layout = keyboard.layout;
          }
          (lib.optionalAttrs hasStylix {
            cursor = {
              theme = config.stylix.cursor.name;
              size = config.stylix.cursor.size;
              path = "${config.stylix.cursor.package}";
            };
            appearance = {
              scheme = "Synced";
              theme_mode = config.stylix.polarity;
              font_family = config.stylix.fonts.sansSerif.name;
              wallpaper = {
                path = "${config.stylix.image}";
                fill_mode = "crop";
              };
              # Same mapping as Stylix's noctalia target uses for the shell
              palette = with config.lib.stylix.colors.withHashtag; {
                primary = base0D;
                on_primary = base00;
                secondary = base0E;
                on_secondary = base00;
                tertiary = base0C;
                on_tertiary = base00;
                error = base08;
                on_error = base00;
                surface = base00;
                on_surface = base05;
                surface_variant = base01;
                on_surface_variant = base04;
                outline = base03;
                shadow = base00;
                hover = base0C;
                on_hover = base00;
              };
            };
          })
        ];
      };

      # The sessions aren't linked into /run/current-system/sw/share, where the
      # greeter looks by default
      services.greetd.settings.default_session.command = lib.mkForce (
        lib.concatStringsSep " " [
          "${lib.getExe' pkgs.coreutils "env"}"
          "XDG_DATA_DIRS=${sessionData.desktops}/share"
          "${lib.getExe' config.services.displayManager.noctalia-greeter.package "noctalia-greeter-session"}"
        ]
      );

      services.greetd.settings.initial_session = lib.mkIf (autoLogin.enable && autoLogin.user != null) {
        inherit (autoLogin) user;
        command = "${autoLoginCommand}";
      };

      # Type=idle holds greetd back until other boot jobs finish (up to 5s),
      # leaving a blank console between the boot splash and the greeter
      systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";

      assertions = [
        {
          assertion = !config.services.displayManager.gdm.enable;
          message = "noctalia (which brings noctalia-greeter) and gdm are both enabled; import only one login screen.";
        }
        {
          assertion = !(autoLogin.enable && autoLogin.user != null) || sessionData.autologinSession != null;
          message = "noctalia-greeter autologin needs services.displayManager.defaultSession set.";
        }
      ];
    };
}
