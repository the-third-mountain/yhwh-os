final: prev:

let
  repos = import ./repos.nix;

  source = owner: repo: hash: final.fetchFromGitHub {
    inherit owner repo hash;
    rev = repos.${owner}.${repo};
  };

  repoPackages = final.lib.mapAttrs (owner: repositories:
    final.lib.mapAttrs (repo: rev:
      final.callPackage ./pkgs/source.nix {
        inherit owner repo rev;
        src = (builtins.fetchTree {
          type = "github";
          inherit owner repo rev;
        }).outPath;
      }
    ) repositories
  ) repos;

  tools = final.callPackage ./pkgs/tools.nix {
    inherit source;
  };
in
{
  inherit (tools) grug lord radicalize root-exec root-man vision;
  root-repos = repoPackages;

  YHWH = final.callPackage ./pkgs/yhwh.nix {
    src = source "the-third-mountain" "YHWH"
      "sha256-RHshdrMfo/awvopQAW9+hOTLAB6EvwyMrnjFMqzK2xU=";
  };

  benammon = final.callPackage ./pkgs/benammon.nix {
    inherit (final) YHWH;
    src = source "the-third-mountain" "benammon"
      "sha256-Fgt01KS5AFp7i+k6/rESP2sV7SB3MBXAVLQYzieF6Ao=";
  };

  # Existing installed configurations may still use the old package name.
  binnamon = final.benammon;

  noelf = final.callPackage ./pkgs/noelf.nix {
    src = source "worse-is-better" "noelf"
      "sha256-JrMa5kKPZvzlAsXP4X9eb52VYUNYTIT3BjStPIP3Oog=";
  };

  root-assure = final.python3Packages.buildPythonPackage {
    pname = "assure";
    version = "0.0.6";
    pyproject = true;
    src = source "yhwhs-sacred-landfill" "assure"
      "sha256-2+8swEzpawC/CwuBTSCA0D1SaZ8J3e6iPVCzMJORA6s=";
    build-system = [ final.python3Packages.setuptools ];
    dependencies = [ final.python3Packages.numpy ];
    nativeCheckInputs = [ final.python3Packages.pytestCheckHook ];
    pythonImportsCheck = [ "assure" ];
  };
}
