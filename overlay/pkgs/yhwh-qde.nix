{ lib, stdenv, src, cmake, makeWrapper, pkg-config
, coreutils, electron, glib, python3, yhwh-el, kdePackages }:
let
  inherit (kdePackages) wrapQtAppsHook qtbase qtwayland kwin dolphin
    plasma-workspace kpipewire layer-shell-qt plasma-wayland-protocols;
  python = python3.withPackages (ps: [ ps.pygobject3 ]);
in stdenv.mkDerivation {
  pname = "yhwh-qde";
  version = "0.1.0";
  inherit src;
  nativeBuildInputs = [ cmake makeWrapper pkg-config wrapQtAppsHook ];
  buildInputs = [ qtbase qtwayland kpipewire layer-shell-qt plasma-wayland-protocols ];
  dontWrapQtApps = true;

  postInstall = ''
    patchShebangs "$out/lib/yhwh-qde/session" "$out/bin"
    wrapQtApp "$out/bin/qde-recorder"
    wrapProgram "$out/bin/yhwh-qde" \
      --set-default QDE_PYTHON ${python}/bin/python3 \
      --set-default YHWH_ELECTRON ${electron}/bin/electron \
      --prefix PATH : "${lib.makeBinPath [ coreutils kwin dolphin plasma-workspace glib yhwh-el ]}"
  '';

  passthru.providedSessions = [ "qde" ];
  meta = {
    description = "YHWH workspace with KWin and Dolphin";
    homepage = "https://github.com/the-third-mountain/yhwh-qde";
    mainProgram = "yhwh-qde";
    platforms = lib.platforms.linux;
  };
}
