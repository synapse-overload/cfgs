#!/usr/bin/env python3
"""Install what this Neovim configuration needs.

    python3 install_prereqs.py             show the plan, ask, install what is missing
    python3 install_prereqs.py --dry-run   show the plan only
    python3 install_prereqs.py --yes       do not ask

Debian-based Linux uses apt, Red Hat-based Linux dnf (or yum), Windows winget.
Where the distribution's package is too old for this config (Neovim, Node, Go)
or does not exist (PowerShell), the official release goes into ~/.local.

Language servers, debuggers and formatters are not handled here: mason installs
them when Neovim first starts.
"""

# Kept runnable on Python 3.6 so that it works on the older yum distributions.

import argparse
import hashlib
import importlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

WINDOWS = platform.system() == "Windows"
HOME = os.path.expanduser("~")
BIN = os.path.join(HOME, ".local", "bin")
OPT = os.path.join(HOME, ".local", "opt")
CARGO_BIN = os.path.join(HOME, ".cargo", "bin")


# --- running things ---------------------------------------------------------


def run(command, **kwargs):
    """Run a command, showing it. True if it succeeded."""
    print("    $ " + " ".join(command))
    command = [shutil.which(command[0]) or command[0]] + command[1:]
    try:
        return subprocess.call(command, **kwargs) == 0
    except OSError as error:
        print("    " + str(error))
        return False


def output(command):
    """What a command prints, or "" if it is missing or fails."""
    program = shutil.which(command[0])
    if not program:
        return ""
    try:
        done = subprocess.run(
            [program] + command[1:],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            universal_newlines=True,
            timeout=120,
        )
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return done.stdout.strip() if done.returncode == 0 else ""


def version(command):
    found = re.search(r"(\d+)\.(\d+)", output(command))
    return (int(found.group(1)), int(found.group(2))) if found else (0, 0)


def has(*commands):
    """Every command is on PATH; "a|b" means either one."""
    return all(any(shutil.which(c) for c in item.split("|")) for item in commands)


def sudo():
    if os.geteuid() == 0:
        return []
    if not shutil.which("sudo"):
        sys.exit("Installing packages needs root: run as root or install sudo.")
    return ["sudo"]


def add_to_path(directory):
    if directory not in os.environ["PATH"].split(os.pathsep):
        os.environ["PATH"] = directory + os.pathsep + os.environ["PATH"]


def reload_windows_path():
    """Installers change PATH in the registry, not in this running process."""
    import winreg

    keys = [
        (winreg.HKEY_LOCAL_MACHINE, r"SYSTEM\CurrentControlSet\Control\Session Manager\Environment"),
        (winreg.HKEY_CURRENT_USER, "Environment"),
    ]
    for root, key in keys:
        try:
            with winreg.OpenKey(root, key) as handle:
                value = winreg.QueryValueEx(handle, "Path")[0]
        except OSError:
            continue
        for directory in os.path.expandvars(value).split(os.pathsep):
            if directory and directory not in os.environ["PATH"].split(os.pathsep):
                os.environ["PATH"] += os.pathsep + directory


# --- which installer --------------------------------------------------------


def os_release():
    """/etc/os-release as a dict (the fallback when `distro` is unavailable)."""
    fields = {}
    try:
        with open("/etc/os-release") as handle:
            for line in handle:
                key, _, value = line.strip().partition("=")
                fields[key] = value.strip("\"'")
    except OSError:
        pass
    return fields


def load_distro(dry_run):
    """The `distro` package tells the Linux families apart. Install it if missing."""
    try:
        return importlib.import_module("distro")
    except ImportError:
        pass
    if dry_run:
        print("The Python package 'distro' is missing (a real run installs it).")
        return None
    print("Installing the Python package 'distro' (to identify this Linux)...")
    # The system package first: Debian and others forbid pip outside a venv.
    for manager in ("apt-get", "dnf", "yum"):
        if shutil.which(manager):
            if manager == "apt-get":
                run(sudo() + [manager, "update", "-q"])
            run(sudo() + [manager, "install", "-y", "-q", "python3-distro"])
            break
    importlib.invalidate_caches()
    try:
        return importlib.import_module("distro")
    except ImportError:
        run([sys.executable, "-m", "pip", "install", "--user", "distro"])
    importlib.invalidate_caches()
    try:
        return importlib.import_module("distro")
    except ImportError:
        print("Could not install 'distro'; reading /etc/os-release instead.")
        return None


def linux_manager(families, which=shutil.which):
    """apt, dnf or yum, from the distribution's ID and the ones it is like."""
    if families & {"debian", "ubuntu"} and which("apt-get"):
        return "apt"
    if families & {"rhel", "fedora", "centos", "amzn"}:
        if which("dnf"):
            return "dnf"
        if which("yum"):
            return "yum"
    sys.exit("Unsupported distribution: {}".format(", ".join(sorted(families)) or "unknown"))


def detect(dry_run):
    """("winget" | "apt" | "dnf" | "yum", distribution ID)."""
    if WINDOWS:
        if not shutil.which("winget"):
            sys.exit("winget is missing: install 'App Installer' from the Microsoft Store.")
        return "winget", "windows"
    if platform.system() != "Linux":
        sys.exit("Only Windows and Linux are supported.")
    distro = load_distro(dry_run)
    if distro:
        name, like = distro.id(), distro.like()
    else:
        fields = os_release()
        name, like = fields.get("ID", ""), fields.get("ID_LIKE", "")
    return linux_manager(set([name]) | set(like.split())), name


def install_packages(manager, packages):
    if manager == "winget":
        arguments = ["winget", "install", "--exact", "--source", "winget", "--silent"]
        arguments += ["--accept-source-agreements", "--accept-package-agreements"]
        package, extra = packages[0], list(packages[1:])
        run(arguments + ["--id", package] + extra)
        reload_windows_path()
        return
    command = sudo() + ["apt-get" if manager == "apt" else manager, "install", "-y", "-q"]
    if manager == "apt":
        command = sudo() + ["env", "DEBIAN_FRONTEND=noninteractive", "apt-get", "install", "-y", "-q"]
    run(command + list(packages))


# --- official releases (Linux) ----------------------------------------------


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "nvim-prereqs"})
    with urllib.request.urlopen(request, timeout=600) as response:
        return response.read()


def arch(x86, arm):
    machine = platform.machine()
    if machine in ("x86_64", "AMD64"):
        return x86
    if machine in ("aarch64", "arm64"):
        return arm
    raise RuntimeError("no release for " + machine)


def unpack_release(name, release, url, sha256, links):
    """Download into ~/.local/opt/<name>-<release> and link into ~/.local/bin.

    Nothing is ever deleted: a new release gets a new directory.
    """
    target = os.path.join(OPT, "{}-{}".format(name, release))
    if not os.path.isdir(target):
        print("    downloading " + url)
        data = fetch(url)
        if sha256 and hashlib.sha256(data).hexdigest() != sha256:
            raise RuntimeError("checksum mismatch for " + url)
        os.makedirs(OPT, exist_ok=True)
        staging = tempfile.mkdtemp(dir=OPT)
        archive = os.path.join(staging, "archive")
        unpacked = os.path.join(staging, "files")
        with open(archive, "wb") as handle:
            handle.write(data)
        with tarfile.open(archive) as tar:
            if hasattr(tarfile, "data_filter"):
                tar.extractall(unpacked, filter="data")
            else:
                tar.extractall(unpacked)
        entries = os.listdir(unpacked)
        single = len(entries) == 1 and os.path.isdir(os.path.join(unpacked, entries[0]))
        os.rename(os.path.join(unpacked, entries[0]) if single else unpacked, target)
        shutil.rmtree(staging)
    os.makedirs(BIN, exist_ok=True)
    for link in links:
        source = os.path.join(target, link)
        os.chmod(source, 0o755)
        destination = os.path.join(BIN, os.path.basename(link))
        if os.path.islink(destination):
            os.remove(destination)
        elif os.path.exists(destination):
            print("    {} exists and is not a link: left alone".format(destination))
            continue
        os.symlink(source, destination)
        print("    linked " + destination)


def github_asset(repository, tag, pattern):
    """(release tag, download URL, sha256) of the matching release file."""
    path = "latest" if tag == "latest" else "tags/" + tag
    data = json.loads(fetch("https://api.github.com/repos/{}/releases/{}".format(repository, path)))
    for asset in data["assets"]:
        if re.fullmatch(pattern, asset["name"]):
            digest = (asset.get("digest") or "").replace("sha256:", "")
            return data["tag_name"], asset["browser_download_url"], digest
    raise RuntimeError("no file matching {} in {}".format(pattern, repository))


def release_neovim(manager):
    name = "nvim-linux-{}".format(arch("x86_64", "arm64"))
    _, url, digest = github_asset("neovim/neovim", "stable", name + r"\.tar\.gz")
    # "stable" moves, so name the directory after the content
    unpack_release("nvim", digest[:12] or "stable", url, digest, ["bin/nvim"])


def release_node(manager):
    releases = json.loads(fetch("https://nodejs.org/dist/index.json"))
    release = next(r["version"] for r in releases if r["lts"])
    name = "node-{}-linux-{}.tar.xz".format(release, arch("x64", "arm64"))
    base = "https://nodejs.org/dist/{}/".format(release)
    sums = dict(line.split()[::-1] for line in fetch(base + "SHASUMS256.txt").decode().splitlines())
    unpack_release("node", release, base + name, sums.get(name), ["bin/node", "bin/npm", "bin/npx"])


def release_go(manager):
    releases = json.loads(fetch("https://go.dev/dl/?mode=json"))
    release = next(r for r in releases if r["stable"])
    wanted = arch("amd64", "arm64")
    item = next(
        f for f in release["files"] if f["os"] == "linux" and f["arch"] == wanted and f["kind"] == "archive"
    )
    url = "https://go.dev/dl/" + item["filename"]
    unpack_release("go", release["version"], url, item["sha256"], ["bin/go", "bin/gofmt"])


def release_powershell(manager):
    install_packages(manager, ["libicu-dev" if manager == "apt" else "libicu"])
    pattern = r"powershell-[\d.]+-linux-{}\.tar\.gz".format(arch("x64", "arm64"))
    release, url, digest = github_asset("PowerShell/PowerShell", "latest", pattern)
    unpack_release("powershell", release, url, digest, ["pwsh"])


def release_dotnet(manager):
    script = os.path.join(tempfile.mkdtemp(), "dotnet-install.sh")
    with open(script, "wb") as handle:
        handle.write(fetch("https://dot.net/v1/dotnet-install.sh"))
    root = os.path.join(HOME, ".dotnet")
    if run(["bash", script, "--channel", "10.0", "--install-dir", root]):
        os.makedirs(BIN, exist_ok=True)
        link = os.path.join(BIN, "dotnet")
        if not os.path.exists(link):
            os.symlink(os.path.join(root, "dotnet"), link)


# --- Rust -------------------------------------------------------------------


def rust_ready():
    tools = [["cargo"], ["rustc"], ["rust-analyzer"], ["rustfmt"], ["cargo", "clippy"]]
    return all(output(tool + ["--version"]) for tool in tools)


def setup_rust(manager):
    """rustup on every system: the config wants rust-analyzer and clippy to match."""
    if not shutil.which("rustup"):
        if manager == "winget":
            install_packages(manager, ["Rustlang.Rustup"])
        else:
            script = os.path.join(tempfile.mkdtemp(), "rustup.sh")
            with open(script, "wb") as handle:
                handle.write(fetch("https://sh.rustup.rs"))
            run(["sh", script, "-y"])
        add_to_path(CARGO_BIN)
    run(["rustup", "default", "stable"])
    run(["rustup", "component", "add", "rust-analyzer", "clippy", "rustfmt", "rust-src"])


# --- what is needed ---------------------------------------------------------


def dotnet_ready():
    lines = output(["dotnet", "--list-sdks"]).splitlines()
    return any(int(line.split(".")[0]) >= 10 for line in lines if line[:1].isdigit())


def msvc_ready():
    vswhere = os.path.expandvars(r"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe")
    if not os.path.exists(vswhere):
        return False
    component = "Microsoft.VisualStudio.Component.VC.Tools.x86.x64"
    return bool(output([vswhere, "-products", "*", "-requires", component, "-property", "installationPath"]))


def go_ready():
    # Distributions pin Go (GOTOOLCHAIN=local); gopls and delve then fail to build.
    return output(["go", "env", "GOTOOLCHAIN"]) not in ("", "local")


def python_ready():
    if WINDOWS:
        return has("python|python3|py")
    return bool(output(["python3", "-c", "import venv, ensurepip; print('yes')"]))


def tool(name, ready, apt=(), dnf=(), winget=(), release=None, only=None, setup=None):
    """One requirement.

    ready     () -> bool: already good enough?
    apt, dnf  package names (yum takes the dnf ones)
    winget    package ID, then any extra arguments for winget
    release   Linux fallback when there is no package or it is too old
    setup     replaces all of the above
    """
    return dict(
        name=name, ready=ready, apt=apt, dnf=dnf, winget=winget, release=release, only=only, setup=setup
    )


def command(*names):
    return lambda: has(*names)


# In installation order: later entries may rely on earlier ones.
TOOLS = [
    tool("git", command("git"), ["git"], ["git"], ["Git.Git"]),
    tool("curl", command("curl"), ["curl", "ca-certificates"], ["curl"]),
    tool(
        "tar, gzip, unzip",
        command("tar", "gzip", "unzip"),
        ["tar", "gzip", "unzip"],
        ["tar", "gzip", "unzip"],
        only="linux",
    ),
    tool(
        "C/C++ compiler",
        lambda: msvc_ready() if WINDOWS else has("gcc", "g++", "make"),
        ["build-essential"],
        ["gcc", "gcc-c++", "make"],
        [
            "Microsoft.VisualStudio.BuildTools",
            "--override",
            "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended",
        ],
    ),
    tool("CMake", command("cmake"), ["cmake"], ["cmake"], ["Kitware.CMake", "--custom", "ADD_CMAKE_TO_PATH=System"]),
    tool("Ninja", command("ninja"), ["ninja-build"], ["ninja-build"], ["Ninja-build.Ninja"]),
    tool("clangd", command("clangd"), ["clangd"], ["clang-tools-extra"], ["LLVM.clangd"]),
    tool("gdb", command("gdb"), ["gdb"], ["gdb"], only="linux"),
    tool(
        "OpenSSL headers (to build asm-lsp)",
        lambda: bool(output(["pkg-config", "--modversion", "openssl"])),
        ["pkg-config", "libssl-dev"],
        ["pkgconf-pkg-config", "openssl-devel"],
        only="linux",
    ),
    tool("ripgrep", command("rg"), ["ripgrep"], ["ripgrep"], ["BurntSushi.ripgrep.MSVC"]),
    tool("fd", command("fd|fdfind"), ["fd-find"], ["fd-find"], ["sharkdp.fd"]),
    tool(
        "clipboard",
        command("wl-copy|xclip|xsel"),
        ["wl-clipboard", "xclip"],
        ["wl-clipboard", "xclip"],
        only="linux",
    ),
    tool(
        "Python 3 with venv",
        python_ready,
        ["python3", "python3-venv", "python3-pip"],
        ["python3", "python3-pip"],
        ["Python.Python.3.14", "--custom", "PrependPath=1"],
    ),
    tool(
        "Node.js 22.18+ with npm",
        lambda: version(["node", "--version"]) >= (22, 18) and has("npm"),
        dnf=["nodejs", "npm"],
        winget=["OpenJS.NodeJS.LTS"],
        release=release_node,
    ),
    tool("Go", go_ready, winget=["GoLang.Go"], release=release_go),
    tool("Rust (rustup, rust-analyzer, clippy, rustfmt)", rust_ready, setup=setup_rust),
    tool(
        ".NET SDK 10+",
        dotnet_ready,
        ["dotnet-sdk-10.0"],
        ["dotnet-sdk-10.0"],
        ["Microsoft.DotNet.SDK.10"],
        release=release_dotnet,
    ),
    tool("PowerShell 7", command("pwsh"), winget=["Microsoft.PowerShell"], release=release_powershell),
    tool(
        "Neovim 0.12+",
        lambda: version(["nvim", "--version"]) >= (0, 12),
        winget=["Neovim.Neovim"],
        release=release_neovim,
    ),
]


def how(item, manager):
    """A short description of the way `item` would be installed, or None."""
    if item["setup"]:
        return "rustup"
    packages = item["winget" if manager == "winget" else "apt" if manager == "apt" else "dnf"]
    parts = []
    if packages:
        parts.append("{}: {}".format(manager, packages[0] if manager == "winget" else " ".join(packages)))
    if item["release"] and manager != "winget":
        parts.append("official release into ~/.local" + (" if that is too old" if packages else ""))
    return ", else ".join(parts) or None


def install(item, manager):
    if item["setup"]:
        item["setup"](manager)
        return
    packages = item["winget" if manager == "winget" else "apt" if manager == "apt" else "dnf"]
    if packages:
        install_packages(manager, packages)
    if item["release"] and manager != "winget" and not item["ready"]():
        item["release"](manager)


def main():
    parser = argparse.ArgumentParser(description="Install what this Neovim configuration needs.")
    parser.add_argument("--dry-run", action="store_true", help="show the plan and change nothing")
    parser.add_argument("-y", "--yes", action="store_true", help="do not ask before installing")
    options = parser.parse_args()

    original_path = os.environ["PATH"].split(os.pathsep)
    if not WINDOWS:
        if "microsoft" in platform.release().lower():
            # WSL also lists the Windows PATH; a Windows npm or go does not count.
            os.environ["PATH"] = os.pathsep.join(d for d in original_path if not d.startswith("/mnt/"))
        add_to_path(CARGO_BIN)
        add_to_path(BIN)
    manager, distribution = detect(options.dry_run)
    print("\n{}: installing with {}\n".format(distribution, manager))

    system = "windows" if WINDOWS else "linux"
    missing = []
    for item in TOOLS:
        if item["only"] and item["only"] != system:
            continue
        if item["ready"]():
            print("  have     " + item["name"])
        else:
            missing.append(item)
            print("  MISSING  {}  ->  {}".format(item["name"], how(item, manager) or "install it by hand"))

    if not missing:
        print("\nEverything is already here.")
    if not missing or options.dry_run:
        return 0
    if not options.yes and input("\nInstall the missing ones? [y/N] ").strip().lower() != "y":
        return 1

    if manager == "apt":
        run(sudo() + ["apt-get", "update", "-q"])
    elif manager in ("dnf", "yum") and distribution in ("rhel", "centos", "rocky", "almalinux", "ol"):
        install_packages(manager, ["epel-release"])  # ripgrep, fd and ninja live there

    failed = []
    for item in missing:
        print("\n== " + item["name"])
        try:
            install(item, manager)
        except Exception as error:  # one failure must not stop the rest
            print("    {}".format(error))
        if not item["ready"]():
            failed.append(item["name"])

    print("")
    if failed:
        print("Not installed, please look at the output above: " + ", ".join(failed))
    if not WINDOWS:
        unlisted = [d for d in (BIN, CARGO_BIN) if os.path.isdir(d) and d not in original_path]
        if unlisted:
            print("Add to your PATH (in ~/.profile): " + os.pathsep.join(unlisted))
    print("Open a new terminal, then start nvim: mason installs the language tools.")
    print("For icons, use a Nerd Font in your terminal (https://www.nerdfonts.com).")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
