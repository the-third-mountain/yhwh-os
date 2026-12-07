{ lib, modulesPath, ... }:

let
  upstreamModule = "system/boot/loader/systemd-boot/systemd-boot.nix";
  upstreamBuilder = "system/boot/loader/systemd-boot/systemd-boot-builder.py";

  adaptSource = relativePath: replacements:
    let
      source = builtins.readFile (modulesPath + "/${relativePath}");
      patterns = builtins.attrNames replacements;
    in
    assert lib.assertMsg (lib.all (pattern: lib.hasInfix pattern source) patterns)
      "Ark's shared-ESP support needs updating for ${relativePath}.";
    lib.replaceStrings patterns (map (pattern: replacements.${pattern}) patterns) source;

  # The upstream builder owns both nixos-* entries and the files in EFI/nixos.
  # Give Ark its own paths so either installation can clean up its generations.
  builder = builtins.toFile "wnix-systemd-boot-builder.py" (adaptSource upstreamBuilder {
    "f\"nixos-{contents_hash}\"" = ''f"wnix-{contents_hash}"'';
    "default nixos-*" = "default wnix-*";
    ".glob(\"nixos*\")" = ''.glob("wnix-*.conf")'';
    "r\"nixos-.+\\.conf\"" = ''r"wnix-.+\.conf"'';

    # Reuse the common boot manager and menu settings when NixOS owns them.
    "    if os.getenv(\"NIXOS_INSTALL_BOOTLOADER\") == \"1\":" =
      "    " + lib.replaceStrings [ "\n" ] [ "\n    " ] (lib.removeSuffix "\n" ''
        nixos_entries = (EFI_SYS_MOUNT_POINT / "loader" / "entries").glob("nixos-*.conf")
        uses_nixos_boot_manager = (
            any((EFI_SYS_MOUNT_POINT / "EFI" / "systemd").glob("systemd-boot*.efi"))
            and any(
                not entry.read_text(encoding="utf-8", errors="replace").startswith(f"title {DISTRO_NAME} ")
                for entry in nixos_entries if entry.is_file()
            )
        )
        if uses_nixos_boot_manager:
            print("Using the existing NixOS systemd-boot installation.")
        elif os.getenv("NIXOS_INSTALL_BOOTLOADER") == "1":
      '');
    "    write_loader_conf(default_entry_id)" =
      "    if not uses_nixos_boot_manager:\n        write_loader_conf(default_entry_id)";
  });

  bootModule = builtins.toFile "wnix-systemd-boot.nix" (adaptSource upstreamModule {
    "\${./systemd-boot-builder.py}" = "\${${builder}}";
    "nixosDir = \"/EFI/nixos\";" = ''nixosDir = "/EFI/wnix";'';
    "nixos/.extra-files" = "wnix/.extra-files";
  });
in
{
  disabledModules = [ upstreamModule ];
  imports = [ bootModule ];

  boot.loader.systemd-boot.sortKey = lib.mkDefault "wnix";
}
