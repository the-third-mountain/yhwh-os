#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: sudo wnix-install [--root /mnt] [--bios-disk /dev/DISK] [--esp /boot] [--user NAME] [--prepare]

Mount the installed system at /mnt first. For UEFI, mount its EFI partition
at /mnt/boot or specify another mount relative to the target with --esp.
The installer scans the mounts and opens configuration.nix and selections.nix
for editing.
--prepare generates the draft without opening an editor or installing.
EOF
}

die() {
  printf 'wnix-install: %s\n' "$*" >&2
  exit 1
}

target=/mnt
esp=/boot
bios_disk=
user=
prepare=false
while (( $# )); do
  case "$1" in
    --root|--esp|--bios-disk|--user)
      (( $# >= 2 )) || die "$1 requires an argument."
      case "$1" in
        --root) target=$2 ;;
        --esp) esp=$2 ;;
        --bios-disk) bios_disk=$2 ;;
        --user) user=$2 ;;
      esac
      shift 2
      ;;
    --prepare) prepare=true; shift ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; die "Unknown option $1." ;;
  esac
done

(( EUID == 0 )) || die 'Run with sudo.'
if ! $prepare && [[ ! -t 0 ]]; then
  die 'Run from a terminal to edit the configuration and set a password.'
fi

target=$(realpath -e -- "$target") || die 'Mount the target filesystem first.'
if [[ ! -d "$target" || "$target" == / || ! "$target" =~ ^/[a-zA-Z0-9._/-]+$ ]] ||
  ! mountpoint -q -- "$target" || [[ "$target" -ef / ]]; then
  die "Mount the target filesystem at $target or specify --root."
fi

exec 9>/run/lock/wnix-install.lock
flock -n 9 || die 'Another wnix-install session is open.'

draft="$target/.wnix-install"
[[ ! -L "$draft" ]] || die "The draft path is a symlink: $draft."
if [[ ! -d "$draft" ]]; then
  [[ ! -e "$target/etc/NIXOS" ]] || die "There is already an installation at $target."

  printf '\n[1/3] Scan hardware and mounted filesystems\n'
  if [[ -d /sys/firmware/efi/efivars ]]; then
    [[ -z "$bios_disk" ]] || die 'This session booted in UEFI mode. Use --esp if needed.'
    [[ "$esp" =~ ^/[a-zA-Z0-9._/-]+$ && "$esp" != / && "$(realpath -m -- "$target$esp")" == "$target$esp" ]] ||
      die 'The EFI mount must be an absolute path inside the target.'
    [[ "$(findmnt -n -o FSTYPE -M "$target$esp")" == vfat ]] ||
      die "Mount the FAT EFI system partition at $target$esp first."
  else
    if [[ -z "$bios_disk" && -t 0 ]]; then
      lsblk -d -o PATH,SIZE,MODEL,TYPE
      read -r -p 'BIOS boot disk (whole disk, for example /dev/vda): ' bios_disk
    fi
    [[ "$bios_disk" =~ ^/dev/[a-zA-Z0-9._:+/-]+$ && -b "$bios_disk" &&
      "$(lsblk -dn -o TYPE -- "$bios_disk")" == disk ]] || die 'Specify a whole disk with --bios-disk.'
  fi

  staging=$(mktemp -d -- "$target/.wnix-install.XXXXXXXX")
  trap 'rm -rf -- "$staging"' EXIT
  cp -R -- "${WNIX_TEMPLATE:?}/." "$staging/"
  chmod -R u+rwX -- "$staging"
  nixos-generate-config --root "$target" --show-hardware-config > "$staging/hardware-configuration.nix"
  if [[ -d /sys/firmware/efi/efivars ]]; then
    cat > "$staging/boot.nix" <<EOF
{ ... }:
{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "$esp";
}
EOF
  else
    cat > "$staging/boot.nix" <<EOF
{ ... }:
{
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "$bios_disk";
}
EOF
  fi
  mv -T -- "$staging" "$draft"
  trap - EXIT
fi

printf '\n[2/3] Edit configuration.nix and selections.nix in %s\n' "$draft"
if $prepare; then
  printf 'Run wnix-install again when the configuration is ready.\n'
  exit 0
fi

"${VISUAL:-${EDITOR:-nano}}" "$draft/configuration.nix" "$draft/selections.nix"
read -r -p "Install this configuration on $target? Type install to continue: " answer
if [[ "$answer" != install ]]; then
  printf 'Draft saved at %s.\n' "$draft"
  exit 0
fi

accounts=$(nix eval --json "path:$draft#nixosConfigurations.wnix.config" --apply '
  config:
  let
    users = builtins.attrValues config.users.users;
    wheelUser = user: user.isNormalUser && builtins.elem "wheel" user.extraGroups;
  in
    if config.users.mutableUsers then
      map (user: { inherit (user) name home; }) (builtins.filter wheelUser users)
    else throw "The installer sets the password through a mutable user account."
')
(( $(jq length <<< "$accounts") > 0 )) || die 'Keep a normal user in the wheel group.'
if [[ -z "$user" ]]; then
  user=$(jq -r 'if length == 1 then first.name else "" end' <<< "$accounts")
  if [[ -z "$user" ]]; then
    jq -r '.[].name' <<< "$accounts"
    read -r -p 'Which user should own the configuration repository? ' user
  fi
fi
home=$(jq -er --arg user "$user" '.[] | select(.name == $user) | .home' <<< "$accounts") ||
  die "$user must be a normal user in the wheel group."
[[ "$home" == /* && "$home" != / ]] || die 'The configured user needs an absolute home directory.'
home=$(realpath -m -- "$target$home")
[[ "$home" == "$target/"* ]] || die 'The home directory must be inside the target.'
repo="$home/wnix"
[[ ! -e "$repo" && ! -L "$repo" ]] || die "There is already a repository at $repo."

printf '\n[3/3] Install wnix and set the password for %s\n' "$user"
nixos-install --root "$target" --flake "path:$draft#wnix" --no-root-passwd --no-channel-copy
if ! nixos-enter --root "$target" -- /run/current-system/sw/bin/passwd "$user"; then
  die "Password setup failed for $user. Run wnix-install again to finish."
fi

[[ -d "$home" && "$(realpath -e -- "$home")" == "$home" ]] || die "Installed home not found at $home."
git -C "$draft" -c init.defaultBranch=master init --quiet
git -C "$draft" add --all
if ! git -C "$draft" diff --cached --quiet; then
  git -C "$draft" -c user.name='wnix Installer' -c user.email=installer@wnix.invalid \
    -c commit.gpgsign=false commit --quiet -m 'Install wnix'
fi
chown -R --reference="$home" -- "$draft"
mv -T --no-clobber -- "$draft" "$repo"
[[ ! -e "$draft" ]] || die "Repository already exists at $repo. The draft is at $draft."

printf '\nwnix is installed. Reboot and sign in as %s.\n' "$user"
printf 'Your configuration is at %s/wnix. Run cd ~/wnix && make after editing it.\n' "${home#"$target"}"
