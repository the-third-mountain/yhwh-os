{ pkgs, ... }:

{
  environment.etc."ix/calamares".source = pkgs.calamares-nixos-extensions;

  nixpkgs.overlays = [
    (final: prev:
      let
        editorTemplate = prev.writeText "configuration.js" ''
          .pragma library
          var text = ${builtins.toJSON (builtins.readFile ../template/configuration.nix)}
        '';
      in
      {
        # Reuse the executable when the installer settings or template change.
        calamares-nixos = prev.calamares.override {
          extraWrapperArgs = [
            "--prefix XDG_DATA_DIRS : /etc/ix/calamares/share"
            "--prefix XDG_CONFIG_DIRS : /etc/ix/calamares/etc"
            "--add-flag --xdg-config"
          ];
        };

        calamares-nixos-extensions = prev.calamares-nixos-extensions.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            settings="$out/etc/calamares"
            branding="$out/share/calamares/branding/nixos"
            module="$out/lib/calamares/modules/nixos/main.py"

            cp ${./calamares/settings.conf} "$settings/settings.conf"
            substituteInPlace "$settings/settings.conf" --replace-fail @out@ "$out"
            cp ${./calamares/configuration.conf} "$settings/modules/configuration.conf"
            cp ${./calamares/preflight.conf} "$settings/modules/preflight.conf"
            substituteInPlace "$settings/modules/users.conf" \
              --replace-fail 'setRootPassword: true' 'setRootPassword: false'

            cp ${./calamares/configuration.qml} "$branding/notesqml@configuration.qml"
            cp ${editorTemplate} "$branding/configuration.js"
            cp ${./yhwh.png} "$branding/ark.png"
            sed -i -E 's/(shortProductName|versionedName|shortVersionedName|bootloaderEntryName):[[:space:]]+NixOS/\1: ιχ/; s/"(nixos-logomark-default-flat-none.svg|white.png)"/"ark.png"/' "$branding/branding.desc"

            grep -q '^def run():' "$module"
            sed '/^def run():/,$d' "$module" > "$module.ix"
            cat ${./calamares/install.py} >> "$module.ix"
            substituteInPlace "$module.ix" --replace-fail @git@ ${prev.gitMinimal}
            mv "$module.ix" "$module"
          '';
        });
      })
  ];
}
