# Noctalia (v5), a desktop shell for niri (../niri): bar, launcher,
# notifications, control center, OSD, lock screen, idle and polkit agent.
# An alternative to ../dux; import one shell per host and user. Features don't
# import each other, so list noctalia next to the compositor in the host and
# user. The system half also brings the login screen (./greeter.nix).
#
# Who owns what:
# - Nix: the shell's package and service, and ~/.config/noctalia/config.toml
#   (programs.noctalia.settings, below). Checked with `noctalia config
#   validate` at build time. Stylix themes it (colors, font, wallpaper) through
#   its own noctalia target, no extra code here.
# - Dotfile in ./config, symlinked live (the shell's Settings app edits it;
#   changes show up in `git diff`, no rebuild):
#     ./config/settings.toml -> ~/.local/state/noctalia/settings.toml
#   Loaded after config.toml, so what's set there wins (including a wallpaper
#   picked in the shell over Stylix's). The shell saves through the symlink
#   (temp file next to the target, renamed over it), so one file can be
#   linked; the rest of ~/.local/state/noctalia is runtime state.
#   All keys and their defaults: example.toml in the shell's source, or
#   https://docs.noctalia.dev/noctalia/configuration/
#
# Starting it: the service is wanted by noctalia-shell.target, which the
# compositor pulls into its own session (not graphical-session.target, which
# GNOME reaches too).
{ inputs, ... }:
{
  flake.modules.nixos.noctalia =
    { lib, pkgs, ... }:
    {
      # Prebuilt shell (see the input in flake.nix). Only used once this is
      # switched to; the first build compiles it.
      nix.settings = {
        extra-substituters = [ "https://noctalia.cachix.org" ];
        extra-trusted-public-keys = [
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        ];
      };

      # The compositors' portals only do screen sharing/screenshots; the GTK one
      # covers file pickers and the rest.
      xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

      # What the shell's widgets talk to. GNOME already enables these; listed so
      # the shell doesn't depend on it.
      services.gnome.gnome-keyring.enable = true; # Secret Service: clipboard/notification history
      services.power-profiles-daemon.enable = lib.mkDefault true; # off on desktop hosts
      services.accounts-daemon.enable = true;
      services.upower.enable = true;

      # Electron/Chromium apps (Edge, Spotify, Zed...) run natively on Wayland
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    };

  flake.modules.homeManager.noctalia =
    { config, lib, ... }:
    {
      imports = [ inputs.noctalia.homeModules.default ];

      xdg.stateFile."noctalia/settings.toml".source =
        config.lib.file.mkOutOfStoreSymlink "${config.my.repoDir}/mod/feat/noctalia/config/settings.toml";

      programs.noctalia = {
        enable = true;
        systemd.enable = true;

        settings = {
          shell = {
            # No other polkit agent runs under niri
            polkit_agent = true;
            # Apps started from the launcher/dock survive a shell restart
            # (recommended with the systemd service)
            launch_apps_as_systemd_services = true;
          };

          # The dock's pinned apps, same as GNOME's dash. Desktop file names
          # without .desktop.
          dock = {
            enabled = true;
            pinned = map (lib.removeSuffix ".desktop") (import ../_favorite-apps.nix);
          };
        };
      };

      # Started by the compositor's session: it adds its session unit to
      # Install.WantedBy. Stops with the graphical session on logout.
      systemd.user.targets.noctalia-shell.Unit = {
        Description = "Noctalia session";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      systemd.user.services.noctalia = {
        Unit = {
          PartOf = lib.mkForce [ "noctalia-shell.target" ];
          After = lib.mkForce [ "noctalia-shell.target" ];
        };
        Install.WantedBy = lib.mkForce [ "noctalia-shell.target" ];
      };
    };
}
