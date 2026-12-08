# Gaming: Steam (+ Proton), gamescope, gamemode, MangoHud.
#
# AMD needs nothing extra: Mesa's RADV is the Vulkan driver by default (don't
# add amdvlk), and Steam turns on the 32-bit graphics drivers it needs
# (hardware.graphics.enable32Bit). Steam is X11, so niri runs it through
# xwayland-satellite (mod/feat/niri).
{
  flake.modules.nixos.game = { pkgs, ... }: {
    programs.steam = {
      enable = true;

      # Steam's UI scale under niri comes from xsettingsd (mod/feat/niri);
      # it ignores STEAM_FORCE_DESKTOPUI_SCALING and -forcedesktopscaling.

      # Valve's Proton ships with Steam; this adds GE-Proton, which often fixes
      # games stock Proton doesn't (extra codecs, patches). Pick it per game
      # under Properties → Compatibility.
      extraCompatPackages = [ pkgs.proton-ge-bin ];

      # Winetricks for a Proton game's prefix: `protontricks <appid> ...`.
      protontricks.enable = true;

      # Adds a "Steam" session to the login screen: Steam Big Picture inside
      # gamescope, like a Steam Deck.
      gamescopeSession.enable = true;

      # Streaming to/from other machines and downloading games from them on the LAN.
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
    };

    # Per-game micro-compositor, for upscaling, frame limiting, or a game that
    # misbehaves under niri. Steam launch options: `gamescope -f -- %command%`.
    programs.gamescope = {
      enable = true;
      capSysNice = true; # lets it raise its own priority
    };

    # Launch options: `gamemoderun %command%`. Raises the game's priority and
    # keeps the GPU at full clocks while it runs.
    programs.gamemode.enable = true;

    environment.systemPackages = with pkgs; [
      # FPS / frame time / temps overlay. Launch options: `mangohud %command%`,
      # toggled in-game with Right Shift + F12.
      mangohud
    ];
  };
}
