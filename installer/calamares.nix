{ pkgs, ... }:

{
  environment.etc."wnix/calamares".source = pkgs.calamares-nixos-extensions;

  nixpkgs.overlays = [
    (final: prev:
      let
        packageCatalog = prev.writeText "package-groups.js" ''
          .pragma library
          var groups = ${builtins.toJSON (builtins.fromJSON (builtins.readFile ../template/package-groups.json))}
        '';
        packageSearch = prev.writeShellApplication {
          name = "wnix-package-search";
          runtimeInputs = [ prev.nix prev.python3 prev.gnugrep ];
          text = ''
            exec python3 ${./calamares/search.py} "$@"
          '';
        };
      in
      {
        # Reuse the executable when the installer settings or template change.
        calamares-nixos = (prev.calamares.override {
          extraWrapperArgs = [
            "--prefix XDG_DATA_DIRS : /etc/wnix/calamares/share"
            "--prefix XDG_CONFIG_DIRS : /etc/wnix/calamares/etc"
            "--add-flag --xdg-config"
          ];
        }).overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./calamares/notesqml.patch ];
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/modules/notesqml/NotesQmlViewStep.cpp \
              --replace-fail @packageSearch@ ${packageSearch}/bin/wnix-package-search
          '';
        });

        calamares-nixos-extensions = prev.calamares-nixos-extensions.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            settings="$out/etc/calamares"
            branding="$out/share/calamares/branding/nixos"
            module="$out/lib/calamares/modules/nixos/main.py"

            cp ${./calamares/settings.conf} "$settings/settings.conf"
            substituteInPlace "$settings/settings.conf" --replace-fail @out@ "$out"
            cp ${./calamares/preflight.conf} "$settings/modules/preflight.conf"
            substituteInPlace "$settings/modules/users.conf" \
              --replace-fail 'setRootPassword: true' 'setRootPassword: false'

            for screen in prophecy desktop packages gods strange-gods personal; do
              cp ${./calamares}/"$screen.conf" "$settings/modules/$screen.conf"
              cp ${./calamares}/"$screen.qml" "$branding/notesqml@$screen.qml"
            done
            cp ${./calamares/PageFrame.qml} "$branding/PageFrame.qml"
            cp ${packageCatalog} "$branding/package-groups.js"
            cp ${./yhwh.png} "$branding/ark.png"
            sed -i -E 's/^([[:space:]]*(productName|shortProductName|versionedName|shortVersionedName|bootloaderEntryName)):.*/\1: wnix/; s/"(nixos-logomark-default-flat-none.svg|white.png)"/"ark.png"/' "$branding/branding.desc"

            grep -q '^def run():' "$module"
            sed '/^def run():/,$d' "$module" > "$module.wnix"
            cat ${./calamares/install.py} >> "$module.wnix"
            substituteInPlace "$module.wnix" --replace-fail @git@ ${prev.gitMinimal}
            mv "$module.wnix" "$module"
          '';
        });
      })
  ];
}
