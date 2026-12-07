{ lib, src, buildNpmPackage, fetchNpmDeps, makeWrapper, bash, coreutils
, cjs, electron, file, freetype, git, gtk3, libsoup_3, nodejs, pkg-config
, python3, webkitgtk_4_1, xdg-utils
}:

buildNpmPackage (finalAttrs: {
  pname = "yhwh";
  version = "0.3.0";
  inherit src nodejs;
  npmRoot = "src";

  npmDeps = fetchNpmDeps {
    inherit src;
    name = "${finalAttrs.pname}-${finalAttrs.version}-npm-deps";
    postPatch = "cd src";
    hash = "sha256-zchuksyAICuryEUKIhxMsSkGAolgH1G7717yNneVB0c=";
  };

  env.ELECTRON_SKIP_BINARY_DOWNLOAD = "1";
  nativeBuildInputs = [ makeWrapper pkg-config ];
  buildInputs = [ bash freetype python3 ];

  buildPhase = ''
    runHook preBuild
    node src/tools/build.cjs three
    node -e 'require("./src/tools/gtk/build.cjs").build(process.env.TMPDIR + "/sinammon").then(path => require("node:fs").cpSync(path, "var/tmp/yhwh/sinammon/ui", { recursive: true }))'
    make -C lib/shdi SHDI_RASTER=1
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    npm --prefix src prune --omit=dev --ignore-scripts --no-audit --no-fund

    root="$out/lib/yhwh"
    mkdir -p "$out/bin" "$root/var/tmp" "$out/share/applications" "$out/share/icons"
    cp -r bin etc include lib mnt share src usr "$root/"
    cp -r var/declarative "$root/var/"
    cp -r var/tmp/yhwh "$root/var/tmp/"
    install -m755 var/tmp/yhwh/shdi/shdi "$root/lib/shdi/workspace"
    rm -r "$root/var/tmp/yhwh/shdi"
    patchShebangs "$root/bin" "$root/lib" "$root/src/tools"

    for command in "$root/bin/"*; do
      [ -x "$command" ] || continue
      name=$(basename -- "$command")
      makeWrapper "$command" "$out/bin/$name" \
        --set-default YHWH_NODE "${nodejs}/bin/node" \
        --set-default YHWH_ELECTRON "${electron}/bin/electron" \
        --set-default SINAMMON_CJS "${cjs}/bin/cjs" \
        --prefix GI_TYPELIB_PATH : "${lib.makeSearchPath "lib/girepository-1.0" [ gtk3 libsoup_3 webkitgtk_4_1 ]}" \
        --prefix PATH : "${lib.makeBinPath [ bash coreutils file git nodejs python3 xdg-utils ]}"
    done

    cp -r usr/share/man "$out/share/man"
    cp -r share/icons/hicolor "$out/share/icons/"
    substitute share/applications/yhwh.desktop "$out/share/applications/yhwh.desktop" \
      --replace-fail '@EXEC@' "$out/bin/yhwh-default --desktop-launch" \
      --replace-fail '@NODE@' "$out/bin/yhwh-default" \
      --replace-fail '@ICON@' yhwh
    runHook postInstall
  '';

  meta = {
    description = "YHWH desktop, terminal, and command-line workspace";
    homepage = "https://github.com/the-third-mountain/YHWH";
    mainProgram = "yhwh";
    platforms = lib.platforms.linux;
  };
})
