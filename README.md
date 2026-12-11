# ⚡︎ BoxLang Quick Installer

> A next generation multi-runtime dynamic programming language for the JVM. InvokeDynamic is our first name!

```
██████   ██████  ██   ██ ██       █████  ███    ██  ██████
██   ██ ██    ██  ██ ██  ██      ██   ██ ████   ██ ██
██████  ██    ██   ███   ██      ███████ ██ ██  ██ ██   ███
██   ██ ██    ██  ██ ██  ██      ██   ██ ██  ██ ██ ██    ██
██████   ██████  ██   ██ ███████ ██   ██ ██   ████  ██████
```

----

Because of God's grace, this project exists. If you don't like this, then don't read it, it's not for you.

>"Therefore being justified by faith, we have peace with God through our Lord Jesus Christ:
By whom also we have access by faith into this grace wherein we stand, and rejoice in hope of the glory of God.
And not only so, but we glory in tribulations also: knowing that tribulation worketh patience;
And patience, experience; and experience, hope:
And hope maketh not ashamed; because the love of God is shed abroad in our hearts by the
Holy Ghost which is given unto us. ." Romans 5:5

----

The BoxLang Quick Installer provides convenient installation scripts for Mac, Linux, and Windows systems to get BoxLang up and running in minutes. Choose between a single-version installer for simplicity or BVM (BoxLang Version Manager) for advanced version management.

## 🚀 Quick Start

Pick one. Use the **Quick Installer** for a single BoxLang version, or **BVM** to manage several.

### Quick Installer: one BoxLang version

**macOS / Linux**

```sh
curl -fsSL https://install.boxlang.io | sh
```

**Windows (PowerShell)**

```powershell
powershell -NoExit -Command "iex ((New-Object System.Net.WebClient).DownloadString('https://install-windows.boxlang.io'))"
```

With a terminal attached it opens a Recommended / Custom menu. Add flags after `sh -s --`, for example `curl -fsSL https://install.boxlang.io | sh -s -- --with-jre`.

| Flag | Effect |
|------|--------|
| `--non-interactive` | No prompts, for CI and containers. Upgrades an existing install. |
| `--with-jre` | Install Java 21 if it is missing |
| `--without-commandbox` | Skip the CommandBox module |
| `--keep-existing` | Leave an existing BoxLang alone and exit |

On Windows, set `$env:BOXLANG_INSTALL_HOME = "D:\Tools\BoxLang"` first to change the location (default `C:\boxlang`). All flags are listed under Command Options below.

### BVM: many BoxLang versions

**macOS / Linux**

```sh
curl -fsSL https://install-bvm.boxlang.io | bash
```

**Windows (PowerShell)**

```powershell
iwr -useb https://install-bvm-windows.boxlang.io | iex
```

Then install and switch versions:

```sh
bvm install latest
bvm use latest
```

See [BVM-README.md](BVM-README.md) for every BVM command and option.

### Verify Installation

```sh
boxlang --version
boxlang-miniserver --port 8080
```

## 📋 Prerequisites

The installer will attempt to install any missing prerequisites automatically, but there are some that will need to be installed manually depending on your platform.

- **POSIX-compatible `sh`** - Required shell execution environment
- **curl** - For downloading releases
- **PowerShell 5.1+** - Required for Windows installations

**Alpine Linux** includes a compatible `sh`; install `curl` before using the remote installer.

```sh
apk add --no-cache curl
```

### Requirements

The following are automatically installed for you, but you can install them manually if you prefer.

- **Java 21+** - JRE or JDK
- **unzip** - For extracting downloaded files
- **jq** - For parsing JSON (BVM only)

### Manual Installation

Remember, we do this automatically for you, but if you want to do it manually, here are the commands:

**macOS (with Homebrew):**

```bash
brew install curl unzip jq openjdk@21
```

**Ubuntu/Debian:**

```bash
sudo apt update && sudo apt install curl unzip jq default-jdk
```

**RHEL/CentOS/Fedora:**

```bash
sudo dnf install curl unzip jq java-21-openjdk
```

**Alpine Linux:**

```bash
# Prerequisites automatically installed by installer
apk add --no-cache curl unzip jq openjdk21
# Java 21 automatically installed with --with-jre option
```

## 📦 Installation Options

### Option 1: Single-Version Installer (Recommended for Most Users)

**Choose this if you:**

- 📌 Need one BoxLang version system-wide
- 🎯 Want the simplest possible installation
- 🏢 Are setting up production servers
- ⚡ Want the fastest installation with minimal overhead

**Features:**

- ✅ Installs latest stable BoxLang version
- ✅ Sets up BoxLang runtime and MiniServer
- ✅ Includes all helper scripts
- ✅ Automatic PATH configuration
- ✅ User or system-wide installation options

### Option 2: BVM (BoxLang Version Manager)

**Choose this if you:**

- 🔄 Work on multiple projects needing different BoxLang versions
- 🧪 Want to test code against different BoxLang releases
- 🚀 Need to switch between stable and snapshot versions
- 📦 Want centralized management of BoxLang installations
- 🛠️ Are a BoxLang developer or advanced user

**Features:**

- ✅ Install and manage multiple BoxLang versions
- ✅ Switch between versions with one command
- ✅ List local and remote versions
- ✅ Clean uninstall capabilities
- ✅ Health check and diagnostics
- ✅ Updated installer UI with Recommended/Custom setup, automatic prerequisites, and `--verbose` details

To install it, see [Quick Start](#-quick-start) and [BVM-README.md](BVM-README.md).

## ⚙️ Command Options

Here are the available options for the install command.

| Option | Short | Description |
|--------|-------|-------------|
| `--help` | `-h` | Show this help message |
| `--uninstall` | | Remove BoxLang from the system |
| `--check-update` | | Check if a newer version is available |
| `--system` | | Force system-wide installation (requires sudo) |
| `--force` | | Force reinstallation even if already installed |
| `--with-commandbox` | | Install the CommandBox module (default) |
| `--without-commandbox` | | Skip the CommandBox module |
| `--boxlang-path <path>` | | Use a local BoxLang JAR or ZIP instead of downloading it |
| `--miniserver-path <path>` | | Use a local MiniServer JAR or ZIP instead of downloading it |
| `--installer-scripts-path <path>` | | Use a local installer scripts ZIP or directory instead of downloading it |
| `--non-interactive` | | Never prompt for input; automatically enabled when input is redirected |
| `--with-jre` | | ✨ Automatically install Java 21 JRE if not found |
| `--without-jre` | | ✨ Skip Java installation (manual installation required) |
| `--yes` | `-y` | Answer yes to all prompts and automatically install CommandBox and Java |

### Notes

- Use `--system` when you want to install BoxLang for all users on the system
- The `--force` option is useful when you need to reinstall or update an existing installation
- `--yes` answers yes to all prompts and automatically installs CommandBox and Java when needed
- CommandBox is installed by default through `bx-module bx-cli`, which places it in the user's BoxLang home.
- `--with-commandbox` and `--without-commandbox` give you explicit control over CommandBox installation
- `--boxlang-path`, `--miniserver-path`, and `--installer-scripts-path` accept local artifacts; JARs are copied directly and ZIPs are extracted
- `--non-interactive` skips all prompts and uses each prompt's existing default answer; it is also enabled automatically when standard input is redirected
- ✨ `--with-jre` automatically installs OpenJDK 21 JRE if Java 21+ is not found
- ✨ `--without-jre` skips Java installation entirely (you must install Java manually)
- ✨ The installer can detect your OS (macOS/Linux/Alpine) and architecture (x64/ARM64) for Java installation
- 🐋 **Container-friendly** - Works in Docker containers with minimal base images

## 🛠️ What Gets Installed

### Core Components

- **BoxLang Runtime** (`boxlang`, `bx`) - The main BoxLang Runtime Engine
- **BoxLang MiniServer** (`boxlang-miniserver`, `bx-miniserver`) - Lightweight web application server

### Helper Scripts

- **bx-module** - Install and manage BoxLang modules from ForgeBox (`bx-module install|remove|list|outdated|update`). The previous `install-bx-module` command still works: it prints a deprecation notice and forwards to `bx-module`.
- **install-boxlang** - Single-version BoxLang installer, so you can reinstall, install specific versions, uninstall and more.
- **install-bx-site** - Site-template installer script currently in development.

### Directory Structure

```
~/.local/boxlang/           # BoxLang home directory
├── bin/              # Executable binaries
├── lib/              # Core libraries
├── scripts/          # Installed scripts

# System installation locations:
System Wide: /usr/local/bin/       # Binaries (Linux/Mac)
Local User: ~/.local/bin/          # Binaries (Linux/Mac)

C:\BoxLang\  # Installation directory (Windows)
```

## 📖 Help Command

Always make sure to run the `--help` command to get the latest and greatest command usage.

```bash
📦 BoxLang® Quick Installer v@build.version@

This script installs the BoxLang® runtime, MiniServer and tools on your system.

Usage:
  install-boxlang [version] [options]
  install-boxlang --help

Arguments:
  [version]         (Optional) Specify which version to install
                    - 'latest' (default): Install the latest stable release
                    - 'snapshot': Install the latest development snapshot
                    - '1.2.0': Install a specific version number

Options:
  --help, -h            Show this help message
  --uninstall           Remove BoxLang from the system
  --check-update        Check if a newer version is available
  --system              Force system-wide installation (requires sudo)
  --force               Force reinstallation even if already installed
  --with-commandbox     Install the CommandBox module (default)
  --without-commandbox  Skip the CommandBox module
  --non-interactive     Never prompt for input (also enabled when input is redirected)
  --with-jre            ✨ Automatically install Java 21 JRE if not found
  --without-jre         ✨ Skip Java installation (manual installation required)
  --yes, -y             Answer yes to all prompts and install CommandBox and Java

Examples:
  install-boxlang
  install-boxlang latest
  install-boxlang snapshot
  install-boxlang 1.2.0
  install-boxlang --force
  install-boxlang --with-commandbox
  install-boxlang --without-commandbox
  install-boxlang --non-interactive
  install-boxlang --with-jre
  install-boxlang --without-jre
  install-boxlang --with-commandbox --with-jre
  install-boxlang --yes
  install-boxlang --uninstall
  install-boxlang --check-update
  sudo install-boxlang --system

Non-Interactive Usage:
  🌐 Install with CommandBox: curl -fsSL https://boxlang.io/install.sh | sh -s -- --with-commandbox --non-interactive
  🌐 Install without CommandBox: curl -fsSL https://boxlang.io/install.sh | sh -s -- --without-commandbox --non-interactive
  🌐 Install with Java auto-install: curl -fsSL https://boxlang.io/install.sh | sh -s -- --with-jre --non-interactive
  🌐 Full auto-install (Java + CommandBox): curl -fsSL https://boxlang.io/install.sh | sh -s -- --yes
  🌐 Install with existing prompt defaults: curl -fsSL https://boxlang.io/install.sh | sh -s -- --non-interactive
```

## 🎯 Detailed Usage

### Single-Version Installer Commands

```bash
# Install latest stable version
install-boxlang

# Install specific version
install-boxlang 1.2.0

# Install snapshot version
install-boxlang snapshot

# ✨ NEW: Auto-install with Java (if not found)
install-boxlang --with-jre

# ✨ NEW: Skip Java installation entirely
install-boxlang --without-jre

# ✨ NEW: Full automation (Java + CommandBox)
install-boxlang --yes

# ✨ NEW: Combine options for specific setup
install-boxlang --with-commandbox --with-jre

# System-wide installation (requires sudo)
sudo install-boxlang --system

# Uninstall BoxLang
install-boxlang --uninstall

# Get help
install-boxlang --help
```

### Module Management

`bx-module` takes a command (`install`, `remove`, `list`, `outdated`, `update`, `help`) followed by its arguments and options.

```bash
# Install a module globally
bx-module install bx-orm

# Install multiple modules
bx-module install bx-orm,bx-mail,bx-db

# Install to the local boxlang_modules directory
bx-module install bx-orm --local

# Install specific version
bx-module install bx-orm@1.0.0

# Remove a module (add --force to skip the confirmation)
bx-module remove bx-orm

# List installed modules
bx-module list

# Check for outdated modules
bx-module outdated

# Update all outdated modules
bx-module update

# Update only specific modules
bx-module update bx-sites bx-orm

# Update without confirmation
bx-module update --force

# Use the local boxlang_modules directory
bx-module outdated --local
bx-module update --force --local

# Install a project's dependencies (reads ./box.json, like `npm install`)
bx-module install

# Same, but into the local boxlang_modules folder instead of BoxLang HOME
bx-module install --local

# Get help, or help for one command
bx-module help
bx-module help update
```

#### Migrating from `install-bx-module`

`install-bx-module` is the previous name of this tool. It is kept as an alias that prints a deprecation notice (to stderr in bash, as a warning in PowerShell) and forwards to `bx-module`, so existing scripts keep working:

| Previous | Now |
|---|---|
| `install-bx-module bx-orm --local` | `bx-module install bx-orm --local` |
| `install-bx-module` (reads `./box.json`) | `bx-module install` |
| `install-bx-module --list` | `bx-module list` |
| `install-bx-module --outdated` | `bx-module outdated` |
| `install-bx-module --update [--force]` | `bx-module update [--force]` |
| `install-bx-module --remove bx-orm [--force]` | `bx-module remove bx-orm [--force]` |
| `install-bx-module --help` | `bx-module help` |

`bx-module` itself does not accept the old flag style: `bx-module --list` fails with a hint to use `bx-module list`.

Module installations are tracked in a `box.json` dependencies manifest. Global modules use `~/.boxlang/modules/box.json`, while `--local` modules use `./boxlang_modules/box.json`. Installing and removing modules updates the manifest, and `--list` can generate a missing manifest from modules that were installed previously.

If an installed module's own `box.json` declares a `dependencies` entry, those dependencies are installed automatically right after it: a `"*"` (or empty/null) version installs the latest ForgeBox version, while any other value — an exact version, `be`, or `snapshot` — is installed as specified. Circular dependency chains are detected and skipped.

Dependencies are installed as **nested modules** inside the parent module's own `modules/` folder, which the BoxLang runtime loads before the parent. For example, installing `bx-sites` produces:

```
~/.boxlang/modules/
  box.json                  # manifest: only top-level modules (bx-sites)
  bx-sites/
    box.json
    modules/
      bx-markdown/
      bx-esapi/
      bx-yaml/
      ...
```

- Nesting is recursive: a dependency's own dependencies nest inside it.
- Each module is self-contained, so the same dependency is nested again under every module that needs it. A warning is printed when a nested dependency is already installed elsewhere.
- Nested modules are not added to the shared manifest. Their parent's `box.json` declares them.
- `--list`, `--outdated` and `--update` show nested modules indented under their parent, and `--update` reinstalls outdated nested modules in place.
- Removing a module removes its nested dependencies with it.
- A project `box.json` installed with no module names is not nested: its dependencies go to BoxLang HOME (or `./boxlang_modules` with `--local`).

Running `bx-module install` with no module names checks the current directory for its own `box.json`. If one is found, its declared `dependencies` are installed the same way, so a project's dependencies can be installed with a single command, similar to running `npm install` with no arguments. This works both with no arguments at all (installs to BoxLang HOME) and with `--local` alone (installs into `./boxlang_modules`). If no `box.json` is present, the usual usage help is shown instead.

#### Shipping Bash Completions With a Module

A module can ship its own bash completion script and have it installed and auto-loaded automatically. In the module's `box.json`, point `boxlang.completions` at the completion script's path relative to the module root:

```json
{
    "name": "bx-orm",
    "boxlang": {
        "completions": "completions/bx-orm.bash"
    }
}
```

The script itself (`completions/bx-orm.bash` in the example above) ships inside the module's zip like any other file, and is a normal bash completion script that registers itself, e.g.:

```bash
#!/usr/bin/env bash
_bx_orm_complete() {
    local current_word="${COMP_WORDS[COMP_CWORD]}"
    COMPREPLY=($(compgen -W "migrate seed generate" -- "$current_word"))
}
complete -F _bx_orm_complete bx-orm
```

On install, `bx-module` copies that file to `~/.boxlang/completions/<module-name>.sh` (or `./boxlang_modules/.completions/<module-name>.sh` with `--local`); removing the module deletes it again. Files in that directory are sourced automatically by `bvm-init.sh` in any new Bash or Zsh session, so no extra setup is needed beyond having BVM's shell initialization installed (see [Shell Initialization](BVM-README.md#-shell-initialization) in the BVM guide). To pick up completions for a module installed in the current terminal session without opening a new one, run `source ~/.bvm/scripts/bvm-init.sh` (or `source ~/.bashrc` / `source ~/.zshrc`).

## 🌐 Running Applications

### BoxLang Runtime

```bash
# Start REPL
boxlang

# Run a class
boxlang Task.bx

# Run a script
boxlang myscript.bxs

# Execute inline code
boxlang -c "println('Hello BoxLang!')"

# Compile to bytecode
boxlang compile myscript.bx

# Show version
boxlang --version
```

### BoxLang MiniServer

```bash
# Start with default settings
boxlang-miniserver

# Specify port
boxlang-miniserver --port 8080

# Set web root
boxlang-miniserver --webroot ./public

# Enable development mode
boxlang-miniserver --dev

# Show all options
boxlang-miniserver --help
```

## ⌨️ Shell Completions

Tab completion is installed for `bvm`, `install-boxlang`, `bx-module` (and the legacy `install-bx-module`) in Bash, Zsh, Fish and PowerShell. It completes commands, flags, installed BoxLang versions and installed modules.

| Shell | Source | Loaded by |
|---|---|---|
| Bash / Zsh | `completions/{bash,zsh}/<command>.{bash,zsh}` | `completions/load.sh` |
| Fish | `completions/fish/<command>.fish` | `completions/load.fish` |
| PowerShell | `completions/powershell/<command>.ps1` | `completions/load.ps1` (added to `$PROFILE`) |

- **BVM** installs them to `~/.bvm/scripts/completions/` and `bvm-init.sh` / `bvm-init.fish` load them.
- **The single-version installer** copies them to `~/.boxlang/completions/` and adds a loader line to your shell profile.

Open a new terminal, or source your profile, after installing.

## 🔧 Configuration

### Environment Variables

```bash
# Where BoxLang is installed, and the BoxLang home holding user state and modules
export BOXLANG_INSTALL_HOME=/usr/local/boxlang
export BOXLANG_HOME=~/.boxlang

# Java options for BoxLang
export BOXLANG_OPTS="-Xmx2g -Xms512m"

# Extra module directories, matching the modulesDirectory setting in boxlang.json.
# Any setting can be overridden this way; list settings take a comma-separated value.
export BOXLANG_MODULESDIRECTORY="./modules,~/.boxlang/modules"
```

`BOXLANG_INSTALL_HOME` is what the installer and every launcher it writes use to find the runtime. A launcher created for a module's `boxlang.executable` checks `BOXLANG_INSTALL_HOME/bin/boxlang` first when it runs, so setting it in a service, cron job or CI step points that command at the install you want. The path resolved at install time is what the launcher uses when `BOXLANG_INSTALL_HOME` is not set.

`BOXLANG_OPTS`, `BOXLANG_PROPS`, `<LAUNCHER>_OPTS` and `<LAUNCHER>_PROPS` apply JVM options to the launchers, least specific first. For a module launcher such as `box`, the process layer is `BOX_OPTS` and `BOX_PROPS`. See [Launcher JVM Configuration](https://boxlang.ortusbooks.com/getting-started/running-boxlang/cli-scripting#launcher-jvm-configuration).

## 🐛 Troubleshooting

### Common Issues

**BoxLang not found after installation:**

```bash
# Restart terminal or reload profile
source ~/.bashrc  # or ~/.zshrc

# Check PATH
echo $PATH | grep boxlang
```

**Java not found:**

```bash
# ✨ NEW: Let BoxLang installer handle Java automatically
install-boxlang --with-jre

# Or check Java installation manually
java -version

# Manual Java installation options:
# Install Java 21 (Ubuntu/Debian)
sudo apt install default-jdk

# Install Java 21 (macOS)
brew install openjdk@21

# Download from Adoptium (cross-platform)
# https://adoptium.net/temurin/releases/
```

**Permission denied errors:**

```bash
# Fix permissions for user installation
chmod +x ~/.boxlang/bin/*

# Or use system installation
sudo install-boxlang --system
```

**Module installation fails:**

```bash
# Check network connectivity
curl -I https://forgebox.io

# Clear module cache
rm -rf ~/.boxlang/modules/.cache

```

### Getting Help

```bash
# Command-specific help
install-boxlang --help
bx-module help
bvm help

# Health check (BVM only)
bvm doctor

# Verbose output for debugging
install-boxlang --verbose
```

## 📚 Resources

### Documentation

- 📖 [Official Documentation](https://boxlang.io/docs)
- 🚀 [Getting Started Guide](https://boxlang.io/docs/getting-started)
- 📋 [Language Reference](https://boxlang.io/docs/reference)
- 🔧 [Module Development](https://boxlang.io/docs/modules)

### Community

- 💬 [Discord Community](https://boxlang.io/discord)
- 📧 [Mailing List](https://boxlang.io/mailing-list)
- 🐛 [Issue Tracker](https://github.com/ortus-boxlang/boxlang/issues)
- 💡 [Feature Requests](https://github.com/ortus-boxlang/boxlang/discussions)

### Examples

- 🧑‍💻 [Interactive Playground](https://try.boxlang.io)
- 📁 [Sample Applications](https://github.com/ortus-boxlang/bx-demos)
- 🎓 [Tutorials](https://learn.boxlang.io)

### Testing

Help test new features and releases:

```bash
# Install snapshot for testing
bvm install snapshot
bvm use snapshot

# Report any issues found
```

## 📄 License

This project is licensed under the [Apache License, Version 2.0](license.txt).

## 🆘 Support

### Community Support (Free)

- 🌐 Website: https://boxlang.io
- 📖 Documentation: https://boxlang.ortusbooks.com
- 💾 GitHub: https://github.com/ortus-boxlang/boxlang
- 💬 Community: https://community.ortussolutions.com/
- 🧑‍💻 Try: https://try.boxlang.io
- 📧 Mailing List: https://newsletter.boxlang.io

### Professional Support

- 🫶 Enterprise Support: https://boxlang.io/plans
- 🎓 Training: https://learn.boxlang.io
- 🔧 Consulting: https://www.ortussolutions.com/services/development
- 📞 Priority Support: [Available with enterprise plans](https://boxlang.io/plans)


----

Made with ♥️ in USA 🇺🇸, El Salvador 🇸🇻 and Spain 🇪🇸
