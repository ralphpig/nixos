# GDM login screen. Lists every session the host's desktops register (gear
# icon). Import one login screen per host: this, dux-greeter
# (./dux/greeter.nix) or noctalia-greeter (./noctalia/greeter.nix).
#
# Autologin is the host's: services.displayManager.autoLogin and defaultSession.
{
  flake.modules.nixos.gdm =
    { config, lib, ... }:
    {
      services.displayManager.gdm.enable = true;

      # Autologin Workaround: https://github.com/NixOS/nixpkgs/issues/103746#issuecomment-945091229
      systemd.services = lib.mkIf config.services.displayManager.autoLogin.enable {
        "getty@tty1".enable = false;
        "autovt@tty1".enable = false;
      };
    };
}
