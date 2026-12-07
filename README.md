# ιχ

```sh
make          # Graphical ISO
make minimal  # Standalone terminal ISO
make both     # Both images
```

The graphical image is in `result/iso/` and the smaller terminal image is in
`result-minimal/iso/`. Both are hybrid images for BIOS and UEFI. Use `lsblk`
to identify the USB, then replace `/dev/sdX` with its whole-device path.
Writing the image erases the selected USB drive.

```sh
sudo dd if=result/iso/ix-graphical-x86_64-linux.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Boot the graphical image to open the Calamares installer. It guides you
through disk setup and opens the `configuration.nix` that you will keep.
Use the **Minimal shell** boot entry on that USB or boot the standalone
terminal image for a manual install.

On the terminal image, connect to the network and mount the target
filesystems at `/mnt` as in the [NixOS manual](https://nixos.org/manual/nixos/stable/).
On UEFI machines, mount the EFI system partition at `/mnt/boot`.
To dual-boot with an existing systemd-boot NixOS install, reuse its EFI system
partition without formatting it. The systemd-boot menu lists Ark as `ιχ`.
Run `sudo ix-install` to detect the hardware and edit `configuration.nix`.

After reboot, sign in and run `cd ~/ix`. The edited configuration, detected
hardware, and overlays are in that Git repo. Edit `configuration.nix` and
run `make` to switch to the new system. Use `make check` to evaluate it first.

Ark checks out [upstream Nixpkgs](https://github.com/NixOS/nixpkgs/tree/nixos-unstable)
under `src`. `make pull` updates the source checkouts using `bin/gits`.
When advancing Nixpkgs for a release, run
`nix flake update nixpkgs --flake path:./template` to refresh the installed
configuration's pin.

`nix shell ix#YHWH` exposes YHWH on the ISO or the installed system. Use
`root-repos.the-third-mountain.benammon` in the package list to install the
Benammon source tree. Add personal recipes to `~/ix/overlay/default.nix`.
