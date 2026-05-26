# package.nix
#
# Builds hypr-kdeconnect-fix from source.
#
{ lib
, stdenv
, cmake
, pkg-config
, qt6
, wayland
, wayland-scanner
, libxkbcommon
, libei
, xdg-desktop-portal
, src
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "hypr-kdeconnect-fix";
  version = "0-unstable-2025";

  inherit src;

  nativeBuildInputs = [
    cmake
    pkg-config
    wayland-scanner
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    wayland
    libxkbcommon
    libei
    xdg-desktop-portal
  ];

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
    "-DHKCF_PORTAL_USE_IN=wlroots;Hyprland;sway;Wayfire;river;phosh;niri;labwc"
  ];

  postInstall = ''
    substituteInPlace \
      $out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.hypr_kdeconnect.service \
      --replace-warn 'Exec=' "Exec=$out/"
  '';

  meta = {
    description = "xdg-desktop-portal RemoteDesktop bridge for KDE Connect on Wayland";
    longDescription = ''
      hypr-kdeconnect-fix is a small user-level xdg-desktop-portal RemoteDesktop
      backend that makes KDE Connect remote input work on Hyprland and other
      wlroots-compatible Wayland compositors. It injects events through
      zwp_virtual_keyboard_manager_v1 and zwlr_virtual_pointer_manager_v1.
    '';
    homepage    = "https://github.com/gfhdhytghd/hypr-kdeconnect-fix";
    license     = lib.licenses.mit;
    platforms   = lib.platforms.linux;
    maintainers = [ ];
    mainProgram = "hypr-kdeconnect-portal";
  };
})
