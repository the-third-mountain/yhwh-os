{ lib, pkgs }:

let
  configuredRoot = builtins.getEnv "WNIX_ROOT_ENTERPRISE";
  root = if configuredRoot == "" then ../../.. else /. + configuredRoot;
  prefix = "${toString root}/";
  source = builtins.path {
    path = root;
    name = "root-enterprise-source";
    filter = path: type:
      let relative = lib.removePrefix prefix path;
      in type != "symlink" && (
        builtins.elem relative [ "bin" "etc" "lib" "var" "var/yamr" ]
        || lib.hasPrefix "bin/" relative
        || lib.hasPrefix "etc/" relative
        || lib.hasPrefix "lib/" relative
        || lib.hasPrefix "var/yamr/" relative
      );
  };
in
pkgs.runCommand "root-enterprise" {
  nativeBuildInputs = [ pkgs.bash pkgs.python3 ];
  meta.priority = 4;
} ''
  mkdir -p "$out/var" "$out/share"
  cp -R ${source}/{bin,etc,lib} "$out/"
  cp -R ${source}/var/yamr "$out/var/"
  chmod -R u+w "$out"
  if [ ! -f "$out/lib/bash/project-dirs.sh" ]; then
    cp ${./lib/bash/project-dirs.sh} "$out/lib/bash/project-dirs.sh"
  fi
  patchShebangs "$out/bin" "$out/lib"
  ln -s ../etc/man "$out/share/man"
''
