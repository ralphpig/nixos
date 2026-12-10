# Noctalia (v5), a desktop shell for niri (../niri): bar, launcher,
# notifications, control center, OSD, lock screen, idle and polkit agent.
# Can sit next to ../dux: each shell gets its own niri session in the login
# screen's menu, "Niri (Noctalia)" / "Niri (Dux)" (../niri/_session.nix).
# Features don't import each other, so list noctalia next to the compositor in
# the host and user. Its login screen is a separate feature, noctalia-greeter
# (./greeter.nix).
#
# Package and modules are nixpkgs'/home-manager's (pkgs.noctalia, cached on
# cache.nixos.org).
#
# Who owns what:
# - Dotfile in ./config, symlinked live (the shell's Settings app edits it;
#   changes show up in `git diff`, no rebuild):
#     ./config/settings.toml -> ~/.local/state/noctalia/settings.toml
#   Where settings go: change them in the shell and commit the diff. The shell
#   saves through the symlink (temp file next to the target, renamed over
#   it), so one file can be linked; the rest of ~/.local/state/noctalia is
#   runtime state.
#   All keys and their defaults: example.toml in the shell's source, or
#   https://docs.noctalia.dev/noctalia/configuration/
# - Nix: only what comes from elsewhere in this repo, in
#   ~/.config/noctalia/config.toml (programs.noctalia.settings, checked with
#   `noctalia config validate` at build time): Stylix's theme, font and
#   wallpaper (through its own noctalia target, no code here), the dock's
#   pins, and settings this module's setup depends on. settings.toml is
#   loaded after it, so a value changed in the shell wins (including a
#   wallpaper picked there over Stylix's); these are defaults, not enforced.
#
# Starting it: the service is wanted by noctalia-shell.target, which the
# compositor pulls into its own session (not graphical-session.target, which
# GNOME reaches too).
{
  flake.modules.nixos.noctalia =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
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

      # "Niri (Noctalia)" in the login screen's session menu
      services.displayManager.sessionPackages = lib.mkIf config.programs.niri.enable [
        (import ../niri/_session.nix {
          inherit pkgs;
          shell = "noctalia";
          label = "Noctalia";
        })
      ];
    };

  flake.modules.homeManager.noctalia =
    { config, lib, ... }:
    {
      xdg.stateFile."noctalia/settings.toml".source =
        config.lib.file.mkOutOfStoreSymlink "${config.my.repoDir}/mod/feat/noctalia/config/settings.toml";

      programs.noctalia = {
        enable = true;
        systemd.enable = true;

        settings = {
          shell = {
            # Nothing else answers polkit prompts under niri
            polkit_agent = true;
            # Apps started from the shell get their own systemd units, so they
            # survive the service restarting (which a rebuild that changes
            # config.toml does)
            launch_apps_as_systemd_services = true;
          };

          # The dock's pinned apps, same as GNOME's dash (desktop file names
          # without .desktop)
          dock.pinned = map (lib.removeSuffix ".desktop") (import ../_favorite-apps.nix);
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
