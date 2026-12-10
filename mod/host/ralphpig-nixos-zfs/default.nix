# Desktop workstation: Intel CPU, AMD RX 9070 XT, ZFS on a single NVMe.
{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.nixosConfigurations.ralphpig-nixos-zfs = inputs.nixpkgs.lib.nixosSystem {
    modules = with nixos; [
      base # mod/sys, except the optional boot
      boot

      user-ralphpig
      user-root

      # The system half of features. Their home half, and features with only
      # that, are picked per user in mod/user.
      #
      # All desktops are installed; switch by logging out and picking one from
      # the login screen's session menu.
      gnome
      # hyprland # only set up for dux
      niri

      # Desktop shells for niri/hyprland: dux, noctalia or both. Under niri
      # each is its own session ("Niri (Dux)", "Niri (Noctalia)").
      dux
      noctalia

      # Login screen, one of: gdm, dux-greeter, noctalia-greeter
      noctalia-greeter

      docker
      game
      ghostty
      spotifast
      stylix
      sublime

      # ollama

      ./_hardware-configuration.nix
      ./_storage.nix

      {
        networking.hostName = "ralphpig-nixos-zfs";

        programs.nh.flake = "/home/ralphpig/nixos";

        services.displayManager = {
          autoLogin.enable = true;
          autoLogin.user = "ralphpig";

          # Session autologged into at boot ("gnome", "hyprland", "niri",
          # "niri-dux" or "niri-noctalia"). The shells' greeters need one set;
          # with gdm, null autologins into whichever session was used last
          # instead.
          defaultSession = "niri-noctalia";
        };

        # Desktop: always run at full performance, no profiles to switch. The
        # daemon would also hold up the shell at boot: it only starts after
        # multi-user.target, and the shell waits for it.
        services.power-profiles-daemon.enable = false;
        powerManagement.cpuFreqGovernor = "performance";

        # Dual boot with Windows, which expects local time
        boot.loader.grub.useOSProber = true;
        time.hardwareClockInLocalTime = true;

        # Don't change ever
        # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
        system.stateVersion = "24.11";
      }
    ];
  };
}
