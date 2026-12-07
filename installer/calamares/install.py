

from collections import deque
from pathlib import Path
import shutil


def quote_nix(value):
    return json.dumps(str(value), ensure_ascii=False).replace("${", "\\${")


def host_command(*args, input_text=None):
    completed = subprocess.run(
        args,
        input=input_text,
        capture_output=True,
        encoding="utf-8",
        errors="replace",
    )
    if completed.returncode:
        details = "\n".join(line for line in (completed.stdout.strip(), completed.stderr.strip()) if line)
        raise RuntimeError(details or f"{args[0]} exited with status {completed.returncode}")
    return completed.stdout


def boot_settings(root, firmware, loader, partitions):
    bootdev = (loader or {}).get("installPath", "nodev")
    root_is_btrfs = any(part.get("mountPoint") == "/" and part.get("fs") == "btrfs" for part in partitions)
    if firmware == "efi":
        result = cfgbootefi
    elif bootdev == "nodev":
        result = cfgbootnone
    else:
        result = cfgbootbiosbtrfs if root_is_btrfs else cfgbootbios
        result = result.replace('"@@bootdev@@"', quote_nix(bootdev))

    encrypted = [part for part in partitions if part.get("fsName") in ("luks", "luks2")]
    for part in encrypted:
        if part.get("claimed") and part.get("device") and part.get("fs") == "linuxswap":
            name = quote_nix(part["luksMapperName"])
            device = quote_nix("/dev/disk/by-uuid/" + part["uuid"])
            result += f"  boot.initrd.luks.devices.{name}.device = {device};\n"

    encrypted_mounts = {part.get("mountPoint") for part in encrypted}
    separate_boot = any(part.get("mountPoint") == "/boot" for part in partitions)
    encrypted_boot = "/boot" in encrypted_mounts or ("/" in encrypted_mounts and not separate_boot)
    if firmware != "efi" and encrypted_boot:
        result += cfgbootgrubcrypt
        boot = root / "boot"
        boot.mkdir(exist_ok=True)
        boot.chmod(0o700)
        keyfile = boot / "crypto_keyfile.bin"
        fd = os.open(keyfile, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as key:
            key.write(os.urandom(2048))

        for part in encrypted:
            if part.get("mountPoint") not in ("/", "/boot"):
                continue
            name = quote_nix(part["luksMapperName"])
            result += f'  boot.initrd.luks.devices.{name}.keyFile = "/boot/crypto_keyfile.bin";\n'
            device = part["device"]
            passphrase = part["luksPassphrase"]
            host_command("cryptsetup", "luksConvertKey", "--hash", "sha256", device,
                         input_text=passphrase)
            host_command("cryptsetup", "luksAddKey", "--hash", "sha256", device, str(keyfile),
                         input_text=passphrase)

    return "{ ... }:\n{\n" + result + "}\n"


def run_nixos_install(root, flake):
    global status
    status = "Installing ιχ"
    libcalamares.job.setprogress(0.1)
    progress = NixProgress()
    log = deque(maxlen=100)
    command = [
        "nixos-install", "--root", str(root), "--flake", flake,
        "--no-root-passwd", "--no-channel-copy", "--log-format", "internal-json",
        "--option", "build-dir", "/nix/var/nix/builds",
    ]
    with subprocess.Popen(
        command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf-8", errors="replace",
    ) as process:
        for line in process.stdout:
            if not progress.handle(line):
                log.append(line.strip())
                libcalamares.utils.debug("nixos-install: " + line.strip())
            for message in progress.log_messages:
                log.append(message)
                libcalamares.utils.debug("nixos-install: " + message)
            progress.log_messages.clear()
            libcalamares.job.setprogress(0.1 + 0.88 * progress.fraction)
        if process.wait():
            raise RuntimeError("\n".join(log) or "nixos-install failed.")


def install(draft_text, gs):
    global status
    status = "Preparing the configuration repository"
    root = Path(gs.value("rootMountPoint")).resolve(strict=True)
    if root == Path("/") or not os.path.ismount(root):
        raise RuntimeError("Calamares has not mounted the installation target.")
    username = gs.value("username")
    if not username:
        raise RuntimeError("Choose a login account on the Users page.")

    partitions = gs.value("partitions")
    draft = root / ".ix-install"
    shutil.copytree("/etc/ix/configuration", draft)
    for parent, _, files in os.walk(draft):
        Path(parent).chmod(0o700 if Path(parent) == draft else 0o755)
        for filename in files:
            path = Path(parent, filename)
            path.chmod(path.stat().st_mode | 0o200)

    (draft / "configuration.nix").write_text(draft_text, encoding="utf-8")
    hardware = host_command("nixos-generate-config", "--root", str(root), "--show-hardware-config")
    (draft / "hardware-configuration.nix").write_text(fix_btrfs_subvolumes(hardware, partitions), encoding="utf-8")
    (draft / "boot.nix").write_text(
        boot_settings(root, gs.value("firmwareType"), gs.value("bootLoader"), partitions),
        encoding="utf-8",
    )

    flake = f"path:{draft}#ix"
    account_home = host_command(
        "nix", "eval", "--raw", f"path:{draft}#nixosConfigurations.ix.config", "--apply",
        "config: let user = config.users.users."
        + quote_nix(username)
        + '; in if config.users.mutableUsers && user.isNormalUser && builtins.elem "wheel" user.extraGroups'
        ' then user.home else throw "Keep the selected login as a mutable user in wheel."',
    )
    home = (root / account_home.lstrip("/")).resolve()
    if not account_home.startswith("/") or root not in home.parents:
        raise RuntimeError("The selected user's home must be an absolute path inside the installed system.")
    repo = home / "ix"
    if repo.exists() or repo.is_symlink():
        raise RuntimeError(f"There is already a configuration repository at {repo}.")

    root.chmod(0o755)
    run_nixos_install(root, flake)

    if not home.is_dir() or home.resolve() != home:
        raise RuntimeError(f"The installed user's home is unavailable at {home}.")
    git = "@git@/bin/git"
    host_command(git, "-C", str(draft), "-c", "init.defaultBranch=master", "init", "--quiet")
    host_command(git, "-C", str(draft), "add", "--all")
    host_command(
        git, "-C", str(draft), "-c", "user.name=ιχ Installer", "-c", "user.email=installer@ix.invalid",
        "-c", "commit.gpgsign=false", "commit", "--quiet", "-m", "Install ιχ",
    )
    owner = home.stat()
    for parent, _, files in os.walk(draft):
        os.chown(parent, owner.st_uid, owner.st_gid)
        for filename in files:
            os.chown(Path(parent, filename), owner.st_uid, owner.st_gid, follow_symlinks=False)
    host_command("mv", "-T", "--no-clobber", str(draft), str(repo))
    if draft.exists():
        raise RuntimeError(f"The repository at {repo} already exists. The edited configuration remains at {draft}.")
    libcalamares.job.setprogress(1.0)


def pretty_name():
    return "Install ιχ"


def run():
    try:
        gs = libcalamares.globalstorage
        draft = gs.value("ix_configuration")
        if not draft or not draft.strip():
            raise RuntimeError("The configuration editor is empty. Return to Configuration and provide configuration.nix.")
        if libcalamares.job.configuration.get("preflight", False):
            host_command("nix-instantiate", "--parse", "-", input_text=draft)
        else:
            install(draft, gs)
    except (OSError, RuntimeError, ValueError) as error:
        return ("ιχ installation could not continue", str(error))
    return None
