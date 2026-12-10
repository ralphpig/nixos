# niri. The shell is a separate feature that must be enabled too: ../dux,
# ../noctalia or both (picked up from which home halves are imported). Each
# shell's system half adds a "Niri (<Shell>)" session to the login screen's
# menu (./_session.nix), which runs niri with that shell's config. The stock
# "Niri" session runs the default one (noctalia's if it's there).
#
# Who owns what:
# - Nix: ~/.config/niri/config-<shell>.kdl (base config, below; it starts the
#   shell) and binds-<shell>.kdl (./_binds.nix), per shell; config.kdl is the
#   default shell's. Checked with `niri validate` at build time, so a broken
#   config fails the rebuild instead of the session. niri reloads them live.
# - Dotfiles in ./config, symlinked live (dux's Settings app edits them;
#   changes show up in `git diff`, no rebuild):
#     ./config/niri-dms -> ~/.config/niri/dms  (monitors, input, layout,
#                                               window rules, binds, cursor)
#   The whole directory is linked; ../dux says why.
#   Included after the base config, so what's set there wins (including
#   binds made in the shell's keybinds editor, which go to dms/binds.kdl).
#   Noctalia doesn't write niri config: under it only the plain niri
#   fragments (monitors, input, layout) are included, edited by hand.
#
# Full config reference: https://yalter.github.io/niri/Configuration:-Introduction
{
  flake.modules.nixos.niri =
    { pkgs, ... }:
    {
      # Session file for the login screen (niri-session, which runs
      # niri.service; that starts the shell, see the home half),
      # xdg-desktop-portal-gnome for screen sharing, gnome-keyring, polkit,
      # dconf.
      programs.niri.enable = true;

      # X11 apps (Steam, some games, older Electron): niri starts it on demand
      # when it's on PATH
      environment.systemPackages = [ pkgs.xwayland-satellite ];
    };

  flake.modules.homeManager.niri =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      keyboard = import ../_keyboard.nix;

      # The desktop shells whose home halves are imported. Each gets its own
      # config (config-<shell>.kdl), run by its own login-screen session
      # (./_session.nix, registered by the shell's system half). Noctalia's is
      # also the default config.kdl (the plain "Niri" session), if it's there.
      shells = map (s: s.name) (
        lib.filter (s: s.enable) [
          {
            name = "noctalia";
            enable = config.programs.noctalia.enable or false;
          }
          {
            name = "dux";
            enable = config.programs.dank-material-shell.enable or false;
          }
        ]
      );
      defaultShell = lib.head shells;

      # niri's defaults apply without Stylix
      hasStylix = options ? stylix;
      cursor = if hasStylix then config.stylix.cursor else null;
      focusRingColors = lib.optionalString hasStylix (
        with config.lib.stylix.colors.withHashtag;
        ''
          active-color "${base0D}"
          inactive-color "${base03}"
          urgent-color "${base08}"
        ''
      );

      # Fragments dux writes into ~/.config/niri/dms/, in its stock order.
      # Missing ones are skipped (most don't exist until set in Settings).
      # Under another shell, only the plain niri ones (monitors, input, layout)
      # are kept, read-only: nothing edits them then.
      dmsFragments = isDux: lib.filter (f: isDux || !lib.elem f dmsOnlyFragments) [
        "colors"
        "layout"
        "alttab"
        "binds"
        "outputs"
        "cursor"
        "input"
        "windowrules"
        "wpblur"
      ];
      # Ones that call or style dux itself
      dmsOnlyFragments = [
        "colors"
        "binds"
        "windowrules"
        "wpblur"
      ];

      # # Fixed workspaces "1"-"10", always there even when empty (like GNOME's
      # # static workspaces); more appear below them as needed. Super+1-0 go to
      # # them by name (./_binds.nix), so moving one in the overview doesn't
      # # change its key.
      # workspaces = map toString (lib.range 1 10);

      # Apps with a home workspace: started at login, and their windows open
      # there at full width (like Super+F). `startupOnly`: only windows opened in
      # niri's first minute (so a terminal or browser window opened later stays
      # where you are, at the default width).
      # None of them take focus in that first minute, so login stays on workspace
      # 1, where the keyring prompt opens.
      # `background`: never take focus on opening. Find app ids with
      # `niri msg windows` or `niri msg pick-window`.

      monitor_left = "DP-3";
      monitor_right = "DP-1";

      workspaces = [
        {
          name = "dev";
          output = monitor_right;
        }
        {
          name = "term";
          output = monitor_right;
        }
        {
          name = "browser";
          output = monitor_right;
        }
        {
          name = "chat";
          output = monitor_right;
        }
        {
          name = "notes";
          output = monitor_right;
        }
        {
          name = "media";
          output = monitor_left;
        }
      ];

      workspace_kdl = lib.concatMapStrings ({ name, output }: ''
        workspace "${name}" {
          open-on-output "${output}"
        }
      '') workspaces;

      startup_apps = [
        {
          workspace = "dev";
          appId = ''^dev\.zed\.Zed$'';
          command = "zeditor";
        }
        {
          workspace = "dev";
          appId = "^sublime_merge$";
          command = "sublime_merge";
        }
        {
          workspace = "term";
          appId = ''^com\.mitchellh\.ghostty$'';
          command = "ghostty";
          startupOnly = true;
        }
        {
          workspace = "browser";
          appId = "^microsoft-edge$"; # not its PWAs (msedge-<id>-Default)
          command = "microsoft-edge";
          startupOnly = true;
        }
        {
          # Teams PWA: the id is per install, see ../_favorite-apps.nix
          workspace = "chat";
          appId = "^msedge-ompifgpmddkgmclendfeacglnodjjndh-Default$";
          command = "microsoft-edge --profile-directory=Default --app-id=ompifgpmddkgmclendfeacglnodjjndh";
        }
        {
          # Workflowy PWA: the id is per install, see ../_favorite-apps.nix
          workspace = "notes";
          appId = "^msedge-ifpboanaelncmlfhjbnnloipmogocahb-Default$";
          command = "microsoft-edge --profile-directory=Default --app-id=ifpboanaelncmlfhjbnnloipmogocahb";
        }
        {
          workspace = "media";
          appId = "^spotifast$";
          command = "spotifast";
        }
      ];

      startup_apps_kdl = lib.concatMapStrings (
        {
          workspace,
          appId,
          command,
          startupOnly ? false,
        }:
        ''
          spawn-sh-at-startup ${builtins.toJSON command}
          window-rule {
              match app-id=r#"${appId}"#${lib.optionalString startupOnly " at-startup=true"}
              open-on-workspace "${workspace}"
              open-maximized true
              open-focused false
          }
        ''
      ) startup_apps;

      config_kdl =
        shell:
        let
          isDux = shell == "dux";
          isNoctalia = shell == "noctalia";
        in
        ''
        // Start this config's shell (../${shell}); the other one's session
        // starts the other
        spawn-at-startup "systemctl" "--user" "start" "${shell}-shell.target"

        input {
            keyboard {
                xkb {
                    layout "${keyboard.layout}"
                }
                // Shared with GNOME and the greeter (../_keyboard.nix)
                repeat-delay ${toString keyboard.repeatDelay}
                repeat-rate ${toString (1000 / keyboard.repeatInterval)}
            }
            // Sloppy focus, but don't scroll the strip to a window the pointer
            // only grazes
            focus-follows-mouse max-scroll-amount="0%"
        }

        layout {
            // The shell draws the wallpaper (also behind the overview)
            background-color "transparent"
            center-focused-column "never"
            preset-column-widths {
                proportion 0.33333
                proportion 0.5
                proportion 0.66667
            }
            default-column-width { proportion 0.5; }
            // Widths come from the shell's layout.kdl; colors from Stylix
            focus-ring {
                ${focusRingColors}
            }
            border {
                off
            }
        }

        ${lib.optionalString (cursor != null) ''
          cursor {
              xcursor-theme "${cursor.name}"
              xcursor-size ${toString cursor.size}
          }
        ''}

        // Windows have no title bars
        prefer-no-csd

        // The shell's wallpaper layer stays put while workspaces zoom out
        layer-rule {
            ${lib.optionalString isDux ''match namespace="^quickshell$"''}
            ${lib.optionalString isNoctalia ''match namespace="^noctalia-wallpaper"''}
            place-within-backdrop true
        }
        overview {
            workspace-shadow {
                off
            }
        }

        hotkey-overlay {
            skip-at-startup
        }

        // Let apps bring their window forward (switching workspace) when they
        // ask, like GNOME's "is ready" flow: Zed opening a file from Sublime
        // Merge's "open in editor", or Ghostty when a Claude notification is
        // clicked. Their activation tokens aren't tied to a recent click in the
        // focused window, so niri would otherwise only mark them urgent.
        debug {
            honor-xdg-activation-with-invalid-serial
        }

        // Alt+Tab window switcher. Listed to drop niri's default Super+Tab,
        // which is the overview here (./_binds.nix).
        recent-windows {
            binds {
                Alt+Tab         { next-window scope="output"; }
                Alt+Shift+Tab   { previous-window scope="output"; }
                Alt+grave       { next-window filter="app-id"; }
                Alt+Shift+grave { previous-window filter="app-id"; }
            }
        }

        // Blur behind every window. Only shows where an app draws a
        // translucent background (its own opacity setting); niri does the
        // blur, so apps don't need to ask for it.
        window-rule {
            background-effect {
                blur true
            }
        }

        window-rule {
            match app-id=r#"^org\.gnome\.Calculator$"#
            match app-id=r#"^xdg-desktop-portal"#
            match app-id=r#"^nm-connection-editor$"#
            match app-id=r#"firefox$"# title="^Picture-in-Picture$"
            open-floating true
        }

        ${lib.optionalString isNoctalia ''
          // The shell's Settings window
          window-rule {
              match app-id="dev.noctalia.Noctalia"
              open-floating true
              default-column-width { fixed 1080; }
              default-window-height { fixed 920; }
          }
        ''}

        ${startup_apps_kdl}
        ${workspace_kdl}
        include "binds-${shell}.kdl"

        ${lib.concatMapStringsSep "\n" (f: ''include optional=true "dms/${f}.kdl"'') (dmsFragments isDux)}
      '';

      # config-<shell>.kdl and binds-<shell>.kdl for each shell, all validated
      niriConfig = pkgs.runCommand "niri-config" { nativeBuildInputs = [ pkgs.niri ]; } ''
        mkdir $out
        ${lib.concatMapStrings (shell: ''
          cp ${pkgs.writeText "config-${shell}.kdl" (config_kdl shell)} $out/config-${shell}.kdl
          cp ${
            pkgs.writeText "binds-${shell}.kdl" (import ./_binds.nix { inherit lib shell; })
          } $out/binds-${shell}.kdl
          niri validate -c $out/config-${shell}.kdl
        '') shells}
      '';
    in
    {
      assertions = [
        {
          assertion = shells != [ ];
          message = "niri needs a desktop shell's home module (dux and/or noctalia).";
        }
      ];

      xdg.configFile = lib.mkMerge [
        {
          # The plain "Niri" session (and niri's commands) read config.kdl
          "niri/config.kdl".source = "${niriConfig}/config-${defaultShell}.kdl";
          "niri/dms".source =
            config.lib.file.mkOutOfStoreSymlink "${config.my.repoDir}/mod/feat/niri/config/niri-dms";

          # The per-shell sessions set NIRI_CONFIG, which niri-session imports
          # into the user manager, where it would outlive the session: a later
          # plain "Niri" login would still read the last shell's config.
          # A drop-in, since a home-manager unit would replace the package's.
          "systemd/user/niri.service.d/unset-config.conf".text = ''
            [Service]
            ExecStopPost=${lib.getExe' pkgs.systemd "systemctl"} --user unset-environment NIRI_CONFIG
          '';

          # niri.service starts XDG autostart entries, including GNOME's
          # ibus-daemon one (NotShowIn=GNOME;KDE), which then warns in a
          # notification that it wasn't started by the compositor. No input
          # method is used under niri, so hide it (GNOME starts IBus its own
          # way).
          "autostart/ibus-daemon.desktop".text = ''
            [Desktop Entry]
            Type=Application
            Name=IBus
            Hidden=true
          '';
        }
        (lib.genAttrs' shells (shell: {
          name = "niri/config-${shell}.kdl";
          value.source = "${niriConfig}/config-${shell}.kdl";
        }))
        (lib.genAttrs' shells (shell: {
          name = "niri/binds-${shell}.kdl";
          value.source = "${niriConfig}/binds-${shell}.kdl";
        }))
      ];

      # X11 apps can't scale per monitor, and xwayland-satellite tells them
      # scale 1 (96 DPI), so they're tiny on the 4K monitor (scale 1.5).
      # Chromium-based ones (Steam, Electron) take their scale from XSETTINGS,
      # so advertise 144 DPI (1.5 × 96, in 1024ths) over xwayland-satellite's
      # own. Oversized on the 1080p monitor (scale 1). Only under niri: GNOME
      # runs its own XSETTINGS daemon.
      services.xsettingsd = {
        enable = true;
        settings."Xft/DPI" = 144 * 1024;
      };
      systemd.user.services.xsettingsd = {
        Unit = {
          After = lib.mkForce [ "niri.service" ];
          PartOf = lib.mkForce [ "niri.service" ];
        };
        # Exits when xwayland-satellite (its X server) restarts
        Service.Restart = lib.mkForce "always";
        Service.RestartSec = 2;
        Install.WantedBy = lib.mkForce [ "niri.service" ];
      };
    };
}
