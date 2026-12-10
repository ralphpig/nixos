# A login-screen session that runs niri with one desktop shell: niri-session
# with NIRI_CONFIG pointed at that shell's config (written by ./default.nix's
# home half as ~/.config/niri/config-<shell>.kdl, which starts the shell).
# niri-session imports the login environment into systemd, so niri.service
# sees NIRI_CONFIG. Imported by each shell's system half (../dux,
# ../noctalia), which registers it when niri is enabled:
#
#   services.displayManager.sessionPackages = [
#     (import ../niri/_session.nix { inherit pkgs; shell = "dux"; label = "Dux"; })
#   ];
{
  pkgs,
  shell,
  label,
}:
let
  name = "niri-${shell}";
  start = pkgs.writeShellScript "${name}-session" ''
    export NIRI_CONFIG="$HOME/.config/niri/config-${shell}.kdl"
    exec niri-session "$@"
  '';
in
(pkgs.writeTextDir "share/wayland-sessions/${name}.desktop" ''
  [Desktop Entry]
  Name=Niri (${label})
  Comment=niri with the ${label} shell
  Exec=${start}
  Type=Application
  DesktopNames=niri
'').overrideAttrs
  { passthru.providedSessions = [ name ]; }
