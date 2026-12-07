import json
import os
import re
import subprocess
import sys


def search(term):
    result = subprocess.run(
        ["nix", "--quiet", "--quiet", "search", "nixpkgs", "--", term],
        capture_output=True,
        text=True,
        errors="replace",
        timeout=90,
        env={**os.environ, "NO_COLOR": "1"},
    )
    if result.returncode:
        if "no results for the given search term" in result.stderr:
            return []
        raise RuntimeError(result.stderr.strip() or "Nixpkgs search failed.")

    lines = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout)
    filtered = subprocess.run(
        ["grep", "-e", term],
        input="\n".join(line for line in lines.splitlines() if "legacyPackages" in line),
        capture_output=True,
        text=True,
        timeout=10,
    )
    if filtered.returncode > 1:
        raise RuntimeError(filtered.stderr.strip() or "The search pattern is invalid.")

    results = []
    for line in filtered.stdout.splitlines():
        match = re.fullmatch(r"\* legacyPackages\.[^. ]+\.([a-zA-Z0-9_.+-]+)(?: \((.*)\))?", line)
        if match:
            name, version = match.groups()
            results.append({"name": name, "version": version or ""})
    return results


if __name__ == "__main__":
    try:
        print(json.dumps(search(sys.argv[1])))
    except subprocess.TimeoutExpired:
        sys.exit("Nixpkgs took too long to reply. Try your search again.")
    except (OSError, RuntimeError) as error:
        sys.exit(str(error))
