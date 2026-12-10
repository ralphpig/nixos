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
  # The login screen runs this on its VT with stdout/stderr on the console.
  # Between the greeter's compositor exiting and niri taking the screen, that
  # console shows, along with anything printed by the login shell
  # niri-session starts or by its systemctl calls. So: blank the console, hide
  # its cursor, and send the output to the journal (`journalctl -t ${name}`).
  start = pkgs.writeShellScript "${name}-session" ''
    export NIRI_CONFIG="$HOME/.config/niri/config-${shell}.kdl"
    if [ -t 1 ]; then printf '\033[2J\033[H\033[?25l'; fi
    exec ${pkgs.systemd}/bin/systemd-cat -t ${name} niri-session "$@"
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
