# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

* * *

## [Unreleased]

## [1.43.0] - 2026-12-02

### Fixed

- An account that cannot use `sudo` no longer gets stuck on a sudo password prompt when the installer installs Java. On a machine that has `sudo` and a terminal, such an account was asked for a password it could never give, and after three tries the whole install failed. Only accounts in the `sudo`, `wheel` or `admin` group (or with passwordless sudo) are asked now, and if the system Java folder cannot be created for any reason, Java goes in `~/.local/java` instead.
- `install-bvm.sh` downloads its helpers into a private temporary directory instead of a fixed `/tmp/bvm-helpers.sh`. A copy left there by another user, for example root, made `curl -fsSL https://install-bvm.boxlang.io | bash` fail for every other user with `curl: (23) Failure writing output to destination`.

## [1.42.0] - 2026-12-01

### Added

- `install-boxlang --uninstall` removes the shell initialization stanza, and removes the Java the installer installed (the folder it created and the `/usr/local/bin/java` link). A Java that was already on the machine is never removed. Use `--uninstall --keep-java` to keep it.
- Added the Strata-style UI to `install-boxlang.sh` and `install-boxlang.ps1`: branded banner, Recommended/Custom setup, installation plan, task progress, detailed log, and `--verbose` output.
- CommandBox is now installed by default via `bx-module bx-cli`, which installs it into the user's BoxLang home. `bx-module` also accepts `bx-cli` as an alias for installing the `bx-cli` module.
- `install-boxlang.sh` and `install-boxlang.ps1` now detect existing BoxLang installations. Interactive installs ask whether to reinstall, keep, uninstall, or choose another path; non-interactive installs continue with the requested reinstall.
- Added `--non-interactive`, `--verbose`, `--keep-existing`, and `--interactive` to the BoxLang installer. Container builds should use `--non-interactive`.
- Improved BVM installer UI: a branded banner, Recommended/Custom setup menus, a task plan, layered progress, and a `--verbose` mode that streams detailed task output. Normal installs hide background output, keep a log, and surface it only on failure or warnings.
- Recommended installs now install missing command dependencies and Java 21+, then install and activate the latest BoxLang runtime. Custom mode can opt out of shell integration, Java, or the runtime.
- Windows Java auto-install now uses a user-scoped JRE when the installer is not elevated; `install-jre.ps1` accepts `-Scope User|Machine`.
- Added `--non-interactive`, `--verbose`, `--bvm-home`, `--with-runtime`, `--without-runtime`, `--with-shell`, `--without-shell`, and `--upgrade`; existing `--yes`/`-y`, `--with-jre`, `--without-jre`, `--force`, and `--local` remain supported.

### Changed

- The quick installer now keeps everything the shell needs in one file, `<install>/scripts/boxlang-init.sh` (and `boxlang-init.fish`), loaded from a single marked stanza in the profile of whoever ran the installer. It sets `BOXLANG_INSTALL_HOME`, `BOXLANG_HOME` (default `~/.boxlang`) and, when the installer put Java on the machine, `JAVA_HOME`, and adds the BoxLang directories to `PATH` and loads the completions. Reinstalling rewrites the file and replaces the stanza instead of adding more blocks. Blocks left by older installs are not touched.
- On Linux the installer now puts Java in `/usr/local/java/openjdk-21-jre` instead of `/opt/java/openjdk-21-jre`. Existing Java under `/opt/java` is still found.
- A system-wide install links the Java it installed to `/usr/local/bin/java`, next to the `boxlang` launchers, so every user and every terminal finds it. It never replaces an existing `java`, and is never created when Java was already on the machine.
- BVM self-update now invokes `install-bvm --upgrade`, which reinstalls BVM without prompting for a runtime again.
- Documented the Windows BVM installer URL, `https://install-bvm-windows.boxlang.io`, which redirects to `install-bvm.ps1`. `https://install-bvm.boxlang.io` stays the macOS and Linux URL.
- Rewrote the README Quick Start as one short section for the Quick Installer and one for BVM, each with the macOS / Linux and Windows commands.

### Fixed

- `install-bvm.sh` no longer streams the whole `apt` output while installing dependencies unless `--verbose` is set. It still shows live when `sudo` has to ask for a password so the prompt is not hidden, and `apt` now runs non-interactively, which removes the `debconf` noise.
- A check that is allowed to fail, such as "is Java 21 installed?", now prints `Java 21+ not found` and carries on, instead of printing `Failed: Verified Java 21+`. This applies to `install-boxlang.sh` and `install-bvm.sh`. A real failure still prints its output and `Failed:`.
- `install-boxlang.sh` resets its per-task output settings after every task, so a setting for one task can never leak into the next in shells that keep prefix assignments after a function call.
- `bvm` with no arguments shows its help again instead of stopping with `shift: can't shift that many` and "An error occurred. Cleaning up...". This happened on systems where `/bin/sh` is dash, such as Debian and Ubuntu.
- The closing `source ...` instruction now names the profile file the installer actually updated. It used to say `source ~/.bashrc` while `JAVA_HOME` and `PATH` were written to `~/.profile`, so following it left `boxlang --version` failing with "JAVA_HOME is not set". This applies to `install-boxlang.sh` and `install-bvm.sh`.
- Installing Java no longer appends the same `JAVA_HOME` block to your profile on every run, and it writes `set -gx` syntax for fish instead of bash `export` lines.
- The "WSL environment detected" note no longer ends up inside the profile file path.
- The progress bars now follow the real downloads instead of sitting at 0% and jumping to 100%. This covers the BoxLang runtime step and the Java step in `install-boxlang.sh`, and the runtime and Java steps in `install-bvm.sh`.
- The Java install no longer prints its download and install details unless `--verbose` is set. They still show live when `sudo` needs to ask for a password.
- Users without root or working `sudo` can now install. When Java 21 is missing the installer puts it in `~/.local/java` instead of failing on `/opt/java`. Existing Java 21+ installs are still used as before.
- The installer downloads its helpers into a private temporary directory instead of a fixed `/tmp/helpers.sh`, which broke the next user on the machine when another user had left a copy.
- Running the installer with `sudo` no longer leaves `~/.boxlang`, the per-user Java and the shell profile owned by root.
- Snapshot builds of `install-bvm.ps1` now download from `/snapshot`. The Windows BVM snapshot installer used to fetch the stable bundle and `bvm.ps1`, so it did not install the snapshot.
- The Recommended install now installs Java 21 automatically when it is missing, instead of stopping with "Java 21+ is required. Install it and rerun the installer." `--without-jre` still skips it.
- After the installer downloads Java, the same run now finds it. Verification used to fail with "BoxLang installation verification failed" because the new `PATH` was lost in a subshell. This applies to both `install-boxlang.sh` and `install-bvm.sh`.
- The helpers no longer use `$EUID`, which `sh` does not define. That caused `[: Illegal number:` errors and `Running as root (EUID=)`.
- `install-bvm.sh` works again when it is piped to bash (`curl -fsSL https://install-bvm.boxlang.io | bash`). It stopped with `BASH_SOURCE[0]: unbound variable` before doing anything. A piped script has no local copy, so `--local` now says it needs a checkout instead of copying from `/`.
- `install-bvm.ps1` is saved with a UTF-8 BOM again. Without it Windows PowerShell 5.1 read the file as ANSI, so characters such as the check mark became smart quotes and the script did not parse.
- `install-boxlang.sh` and `install-boxlang.ps1` find an existing BoxLang wherever it lives: the install target, the `PATH` (so a BVM install is seen), `/usr/local`, `~/.local` and `BOXLANG_INSTALL_HOME`. They only looked at the install target, so an existing install in any other place was reported as not installed and replaced. The message now names where the existing install was found, and a home directory containing spaces no longer breaks the search.
- `install-boxlang.ps1 --keep-existing` now detects the existing install, so it exits cleanly instead of reinstalling. The detection was skipped whenever the flag was given.
- `install-boxlang.ps1` no longer throws "Cannot find drive" when the install location is on a drive that does not exist.
- The installers no longer fail on Alpine with `mktemp: Invalid argument`. BusyBox `mktemp` only accepts a template that ends in `XXXXXX`, so the log file templates in `install-boxlang.sh` and `install-bvm.sh`, and two temp files in `bvm.sh`, no longer end in `.log` or `.json`.

## [1.41.0] - 2026-11-19

### Added

- Module launchers also record their own full path in `BOXLANG_PROCESS_PATH` before running the module. An existing `BOXLANG_PROCESS_PATH` is never overwritten, so a launcher that starts another launcher keeps the outermost path. This works with POSIX `/bin/sh` only, including Alpine BusyBox ash and dash.

## [1.40.0] - 2026-11-04

### Added

- Module launchers created from a module's `box.json` `boxlang.executable` (and the `.bat` counterpart the PowerShell installer writes) now call BoxLang through an absolute path resolved at install time instead of a bare `boxlang`, so they keep working when BoxLang is not on the caller's `PATH` (for example from a service, cron job, or a shell that never sourced the profile). `BOXLANG_INSTALL_HOME` is honored both when the launcher is created and when it runs, so a process that sets it overrides the pinned interpreter, and the pinned path is baked in as the fallback.

### Fixed

- The `sh` launcher the PowerShell module installer writes is now normalized to LF endings. The here-string that builds it inherited the script's CRLF, and a trailing carriage return makes `if`/`case` tokens invalid under `dash` and BusyBox `ash`.
- `setup_colors()` no longer invokes `tput` unless a terminal is attached and `TERM` is set. It previously ran `tput colors` whenever the `tput` binary existed, and with `TERM` unset the failing substitution aborted the calling installer or BVM run under `set -e`. Colours now fall back to no styling.

## [1.39.0] - 2026-10-27

### Added

- Tab completions for `bvm`, `install-boxlang` and `bx-module` (including the legacy `install-bx-module`) in Bash, Zsh, Fish and PowerShell, under `src/completions/`. They complete commands, flags, installed versions and installed modules.
- `install-boxlang` installs the completions to `~/.boxlang/completions/` and loads them from your shell profile. The PowerShell installers add them to `$PROFILE`.

### Changed

- Replaced `bvm-completions.sh` with per-shell completion files. `bvm-init.sh` and `bvm-init.fish` now load `completions/load.sh` and `completions/load.fish`.

## [1.38.0] - 2026-10-26

### Fixed

- The installers and BVM now retry downloads of helper scripts and release artifacts, so a transient CDN error such as a 500 no longer fails an install outright.

## [1.37.0] - 2026-10-26

### Added

- New `bx-module` command, the BoxLang module manager, with verbs instead of flags: `bx-module install`, `remove`, `list`, `outdated`, `update` and `help` (`bx-module help <command>` for one command). Options (`--local`, `--force`) follow the verb. A bare module name or a legacy flag (`bx-module --list`) fails with a hint naming the right command. It is installed next to `install-bx-module` by the Unix installer, BVM (`bx-module.bat` on Windows), and removed again by `install-boxlang --uninstall`.
- `bx-module update <module> ...` updates only the named modules (at any nesting depth) and warns about names that are not installed. Plain `bx-module update` still updates everything.

### Changed

- `install-bx-module` is now a thin legacy alias. It translates its old flags (`--list`, `--outdated`, `--update`, `--remove`, `--help`, or module names) into the equivalent `bx-module` command, prints a deprecation notice to stderr, and forwards to `bx-module`. Existing scripts keep working. Bash, PowerShell and the Windows `.bat` launchers are covered.
- `install-bx-module` now installs a module's `box.json` `dependencies` as **nested modules** inside the module's own `modules/` folder (for example `~/.boxlang/modules/bx-sites/modules/bx-markdown`) instead of beside it in the shared modules folder. Nesting is recursive, nested modules are not added to the shared manifest, and a warning is printed when a nested dependency is already installed elsewhere. Removing a module removes its nested dependencies. A project `box.json` installed with no module names is unchanged. Applies to the bash and PowerShell installers.
- `install-bx-module --list`, `--outdated` and `--update` now include nested modules, indented under their parent. `--update` reinstalls outdated nested modules in their parent's `modules/` folder.

### Fixed

- `bx-module` now resolves its helper scripts when it is run through a symlink (such as the `/usr/local/bin/bx-module` link the quick installer creates) even if `BOXLANG_INSTALL_HOME` and `BVM_HOME` are not set, for example under `sudo`, cron, or CI. The legacy `install-bx-module` shim now also follows chains of symlinks addressed by a bare name.
- `bx-module remove` now deletes the launcher scripts a module installed from its `box.json` `boxlang.executable` / `boxlang.executables` (and their `.bat` wrappers on Windows) from `~/.boxlang/bin` or `./boxlang_modules/.bin`. They are kept, with a warning, when another copy of the module is still installed.
- `bx-module update <module>` no longer says "All modules are up to date" when nothing matched. It now says the requested modules are up to date, or that none of them are installed.

## [1.36.0] - 2026-10-08

### Fixed

- Fixed interrupted `bvm install` commands on Linux and Windows leaving partial version folders that appeared in `bvm list`. Installations now stage outside `versions` and clean up on interruption, publishing only after downloads and extraction complete.
- Fixed forced BVM reinstalls removing existing runtimes before replacements were ready, and made Windows alias junction cleanup safe for PowerShell 5.1.

## [1.35.0] - 2026-09-16

### Fixed

- Fixed `bvm install latest` so it resolves `latest` to a concrete version before downloading and validating checksums, avoiding alias hash mismatches.
- Fixed `fetch_remote_version` temp-file creation to use a BusyBox-compatible `mktemp` pattern, resolving Alpine CI failures.
- `install-boxlang.ps1` no longer creates a folder named `box.exe` in place of copying the `box.exe` file when it installs CommandBox.
- `install-boxlang.bat` run with no arguments no longer breaks the hand-off to `install-boxlang.ps1`. It now passes `latest` as the default version.
- After `install-boxlang.ps1` checks for an update and you agree to it, the update is now installed with `--force`. It used to tell you to uninstall BoxLang first.

## [1.34.0] - 2026-08-23

### Added

- `install-bx-module` now installs bash completions declared by a module. A module's `box.json` can point `boxlang.completions` at a bash completion script shipped inside the module; on install it's copied to `~/.boxlang/completions/<module-name>.sh` (or `./boxlang_modules/.completions/<module-name>.sh` with `--local`) and removed again when the module is removed. `bvm-init.sh` auto-sources every script in that directory in new Bash/Zsh sessions.

### Fixed

- Updated GitHub Actions dispatch for homebrew
- `install-bx-module` no longer aborts installing a module when one of its `box.json` `dependencies` entries is a CommandBox-style Maven/URL/git dependency (e.g. `"org.jline:jline": "maven:org.jline:jline:3.21.0"`) rather than a plain ForgeBox module slug. Those entries are now detected and skipped with a warning instead of being attempted -- and always failing -- as a ForgeBox install. A ForgeBox-looking dependency whose install genuinely fails (e.g. a transient download error) now also just warns and continues on to the remaining dependencies instead of failing the whole module installation.

## [1.33.0] - 2026-08-20

### Added

- Added `--non-interactive` to the BoxLang installers. It skips prompts using their existing defaults and is enabled automatically when standard input is redirected.
- `install-bx-module` now installs module dependencies automatically. When an installed module's own `box.json` declares a `dependencies` entry, each one is installed too: a `"*"` (or empty/null) version resolves to the latest ForgeBox version, while any other value — an exact version, `be`, or `snapshot` — is installed as specified. Circular dependency chains are detected and skipped.
- Running `install-bx-module` with no module names now checks the current directory for a `box.json`. If one exists, its declared `dependencies` are installed, the same way `npm install` installs a project's dependencies with no arguments. This works both with no arguments at all (installs to BoxLang HOME) and with `--local` alone (installs into `./boxlang_modules`). Without a `box.json` present, the usual usage error is shown.

### Fixed

- Fixed the Windows installer to honor `BOXLANG_INSTALL_HOME` for custom installation paths, while retaining `C:\boxlang` as the default.
- Fixed `install-bx-module.sh` parsing tab-delimited `jq` output with `IFS=$'\t'`, which POSIX `/bin/sh` (dash, BusyBox ash) does not expand, so fields were never actually being split.
- Fixed `install-bx-module.ps1 --remove` and `--list` silently doing nothing instead of showing their usage error when called with no other arguments (e.g. `install-bx-module.ps1 --remove` alone). A descending PowerShell range (`1..0`) left the flag itself in the parsed argument list instead of producing an empty one.

## [1.32.0] - 2026-07-31

### Changed

- Updated the BVM installer banner to display the current installer version.
- Updated the build process to replace the installer version token in all generated artifacts, including BVM and Windows installers.

### Added

- Added automatic CloudFront cache invalidation for stable installer files after successful releases to `main`.

### Fixed

- Fixed the first BVM installation so the first successfully installed version is activated automatically.
- Fixed Java prerequisite prompts when installers are executed through a piped `curl` command by reading responses from the terminal.

## [1.31.0] - 2026-07-31

### Added

- Added BVM shell initialization files for bash, zsh, and fish so shell profiles source a stable init hook instead of embedding BVM environment setup directly.
- Added `BVM_HOME`, `BOXLANG_HOME`, and the default `~/.boxlang/bin` directory to the centralized BVM initialization flow.
- Added Bash and Zsh completion support for BVM commands and installed BoxLang versions.

### Fixed

- Fixed the BVM installer instructions displaying an empty `source` command after installation.
- Fixed BVM version switching and diagnostics modifying shell profiles; PATH setup is now owned by the BVM initialization files.
- Fixed the first `bvm install` not automatically activating the installed BoxLang version.

## [1.30.0] - 2026-07-16

### Added

- Track installed modules in a `box.json` dependencies manifest within the modules directory. Installs and removals update the manifest, while `--list` reads from it and backfills the manifest for modules installed before this change.
- Added `--outdated` to report installed module versions against the latest ForgeBox versions and offer updates.
- Added `--update` to update outdated module dependencies, with `--force` to bypass the confirmation prompt.

### Fixed

- Fixed explicit-version module installs and dependency updates using the correct ForgeBox version endpoint and falling back to the direct artifact URL when a download URL is unavailable.

## [1.29.0] - 2026-06-02

### Fixed

- Fixed `bvm use` on Windows Git Bash to reliably recreate `~/.bvm/current` as a link (including when a stale directory already exists), so `bvm current` reports the active version correctly after switching.

## [1.28.0] - 2026-03-28

### Fixed

- Updated the `install-bx-module` scripts to support correct behavior of `be` and `snapshot` versions of modules.

## [1.27.0] - 2026-03-01

### Improvements

- Improved the `install-boxlang` script to remove old BoxLang classes from the user's home directory to avoid stale artifacts after an upgrade.

### Added

- **Windows BVM support**: Added `bvm.ps1` — a full-featured PowerShell implementation of BVM (BoxLang Version Manager) for Windows, providing all BVM commands (`install`, `use`, `list`, `remove`, `doctor`, `stats`, `exec`, `miniserver`, `check-update`, `uninstall`, etc.).
- **Windows BVM launcher**: Added `bvm.bat` — a lightweight batch launcher that delegates to `bvm.ps1` with proper `BVM_HOME` resolution.
- **Windows BVM installer**: Added `install-bvm.ps1` — a PowerShell installer for BVM on Windows that downloads the installer bundle, extracts helper scripts, creates wrapper batch files (`boxlang.bat`, `bx.bat`, `boxlang-miniserver.bat`, `bx-miniserver.bat`, `install-bx-module.bat`, `install-bvm.bat`), and sets up the User PATH.
- **Windows BVM installer launcher**: Added `install-bvm.bat` — a batch script to run `install-bvm.ps1` with elevated privileges via UAC.

## [1.26.0] - 2026-02-04

### Fixed

- Updated `install-bx-module` to correctly reference the name of the executable module when creating symlinks in the BoxLang home bin folder.

## [1.25.0] - 2026-02-03

### Added

- Ensure BOXLANG_HOME/bin is in the PATH on installation.
- Output to show which URL is being downloaded for the binarys during installation for easier debugging.

## [1.24.0] - 2026-01-25

### Added

- BVM Doctor updated to check for the BoxLang home bin folder in the system PATH and alert the user if it's missing and fix it.

### Fixed

- Updated unzip commands to use `-q` for quiet mode and `-o` to overwrite existing files without prompting.
- Removed unnecessary newline print statements to streamline output during installation.

## [1.23.0] - 2026-01-25

### Added

- Ability to install modules from FORGEBOX that have secure storage.
- Add the `$BOXLANG_HOME/bin`  to the system PATH upon installation.
- If a module's box.json exposes a `boxlang.executable` property, create a symlink to that executable in the BoxLang home bin folder.
- If a module's box.json exposes a `boxlang.executables` property, create those shell scripts in the BoxLang home bin folder.

### Fixed

- Added missing +x permissions to some files.

## [1.21.0] - 2025-11-07

### Added

- Consistency improvements to the jre installer for powershell
- Progress bar improvements for powershell jre installer

### Fixed

- Create parent directory for jre installation if it doesn't exist

## [1.20.0] - 2025-09-25

### Added

- **Alpine Linux & Container Support**: Full compatibility with Alpine Linux containers including musl libc JRE detection
- **Container-friendly environment setup**: Multiple activation methods for minimal container environments
- **Centralized shell profile detection**: `get_shell_profile_file()` helper function for consistent behavior across all installers
- **Automatic bash dependency**: Auto-installation of bash on Alpine Linux systems
- **Cross-platform Java installation**: Auto-detects musl vs glibc and installs appropriate JRE variant
- Encapsulation of a way to determine profile files in all environments in `get_profile_file` function.
- Improved the download progress bar to be more consistent across platforms.
- Sudo detection for Linux systems to install dependencies if needed.
- Automatic/Manual JRE installation for the quick installer
- Automatic and User requested Java 21 installation via the `--with-jre` or `--yes` flags.
- `--without-jre` flag to skip Java installation if you want to manage it yourself
- Updated the `preflight_check` to accept a parameter to install Java if needed.
- Updated the help text to include the new flags and examples.
- A better way to detect helpers when using symlinks on mac/unix systems.

## [1.19.0] - 2025-09-24

### Fixed

- Windows powershell install issues with regex for Java 21 version detection

### Added

- More debugging info on exceptions on `install-boxlang.sh`
- Some UI improvements

## [1.18.0] - 2025-09-22

### Added

- Updated spacing on UI for CLI helper commands

## [1.17.0] - 2025-07-22

- Several fixes to the `install-bx-module` command to make sure it works on all systems.

## [1.16.6] - 2025-07-17

### Fixed

- Fixed the `install-bx-module` script to correctly handle module installations with temp files
- Change the encoding of ps1 files for windows

* * *

## [1.16.5] - 2025-07-07

### Fixed

- More path fixes on install bx module command.

* * *

## [1.16.4] - 2025-07-07

### Fixed

- More path fixes on install bx module command.

* * *

## [1.16.3] - 2025-07-07

### Fixed

- Check paths and install home had old code that was exiting out before upgrading the path.

* * *

## [1.16.2] - 2025-07-07

### Fixed

- installer for boxlang now sets the `BOXLANG_INSTALL_HOME` environment variable to the installation home directory.
- `install-bx-module` now uses the `BOXLANG_INSTALL_HOME` environment variable to determine the installation directory as it is failing on standard installations.

* * *

## [1.16.1] - 2025-07-07

### Fixed

- CI $TERM variable to be set to `xterm-256color` if not set, or if it is set to `unknown` or `dumb`.

* * *

## [1.16.0] - 2025-07-04

### Added

- Requirements check now installs all requirements: `curl`, `jq`, `unzip`, `brew`
- You can now use `bvm install snapshot` and `bvm use snapshot` to install and use the latest snapshot version of BoxLang.
- The `bvm list` command now shows both the symlinked version and the actual version of BoxLang installed.

### Fixed

- Fixed progress bars for downloads in the `bvm` command to use the correct `curl` flags.
- `snapshot` and `latest` version detection now uses the `version-latest.properties` and `version-snapshot.properties` files to determine the latest version.  This also fixes the issue where the miniserver text appeared in the version number.

* * *

## [1.15.0] - 2025-07-02

### Added

- SHA-256 checksum verification for downloads to ensure integrity.
- New `bvm stats` command to show statistics about the BoxLang installation, including the number of installed modules, their versions, and the total size of the installation.
- More internal docs
- install-bx-module helper tests
- Network connection checker for bvm to assist on disconnected systems
- Global cleanup helper in case something goes wrong during version installations

### Changed

- Updated the helpers to be installed from the CDN

### Fixed

- Invalid usage of `mktemp` by not using `xxx` placeholders, which caused issues on some systems.
- Fixed the `install-bx-module` script to use the right helpers path.
- Build script was not updating the rigth `@build.version` so it was never updated in the bvm and installer.'

* * *

## [1.14.0] - 2025-06-24

### Added

- If doing `bvm install snapshot`, it will now always force install the latest snapshot version of BoxLang.
- New convention for BVM: `.bvmrc` file in the root of the project to specify the BoxLang version to use.
- New `bvm use` command to switch between BoxLang versions according to the `.bvmrc` file
- New `bvm local` to show the current BoxLang version in use for the current project.
- New `bvm local {version}` command to set the BoxLang version for the current project.
- Consistency on help commands and colors.
- Added the `bvm uninstall` command to uninstall BVM itself.
- Added the `bvm check-update` command to check for updates to BVM and if one is found, it will prompt to install it.

### Changed

- In `bvm` removed the `uninstall` alias to `remove|rm` to avoid confusion with the `bvm uninstall` command, which is used to uninstall BVM itself.

* * *

## [1.13.1] - 2025-06-23

### Fixed

- Syntax error in the `install-boxlang` script that caused it to fail on some systems.

* * *

## [1.13.0] - 2025-06-19

### Added

- The `install-bvm` script is now also installed, so you can upgrade your BVM installation easily.
- BVM now stores the `latest` or `snapshot` versions with the actual version number and keep symlinks to them.

### Fixed

- Do not remove optional symlinks in the `install-boxlang` command.
- Added `$TERM` check in case of headless systems to avoid errors in the installer scripts.
- Fixed the `install-bx-module` to include the right helpers.

* * *

## [1.12.1] - 2025-06-17

### Fixed

- `bvm` can't find source helpers in the `helpers` directory, you need the full path to the helper functions.

* * *

## [1.12.0] - 2025-06-17

### Added

- `--version/-v` flag to all commands to show the version of the command.
- Encapsulation with helper functions in `helpers/helpers.sh` for better code organization.
- Experimental BoxLang Version Manager (`bvm`) to manage multiple BoxLang versions.
- Updated `preflight_check` to beginning to make sure we don't leave folders behind.
- Added non interactive mode to the `install-boxlang` command by using the `--yes, -y` flag for all prompts.
- Added `--with-commandbox` flag to the `install-boxlang` command to install CommandBox automatically.
- Added `--without-commandbox` flag to the `install-boxlang` command to skip CommandBox installation.
- Do not ask the user for the path portions, just add it, if not it doesn't work anyways
- Snapshot builds now detect it and update the url accordingly for the quick installer
- `install-boxlang` refactoring to be similar to all scripts.

* * *

## [1.11.0] - 2025-06-11

### Added

- Improved the `install-bx-module` so when no module is defined, show the help message.
- Add support for `be` or `snapshot` versions of modules.

* * *

## [1.10.0] - 2025-06-11

### Fixed

- Windows Updates

* * *

## [1.9.0] - 2025-06-10

### Fixed

- Windows Updates

* * *

## [1.8.0] - 2025-06-09

### Added

- Added a new `--force` flag to the `install-boxlang` command to force the installation of BoxLang even if it is already installed.
- Updated readme
- New `${TEMP_DIR}` variable to the installer scripts, which points to the system's temporary directory.
- Creation of new boxlang installation home according to the OS and the user.
  - User: `~/.local/boxlang`
  - System Wide: `/usr/local/boxlang`
- Download installer scripts from the repo instead of one by one
- Add a new flag to check if there is a new version of BoxLang available: `--check-update`

* * *

## [1.7.1] - 2025-06-07

### Fixed

- Updated the right permissions for the `install-boxlang`

* * *

## [1.7.0] - 2025-06-05

### Added

- Checks if CommandBox is installed, if not, it asks to install it for you.
- `jq` dependency check
- sudo support for Linux and macOS

### Fixed

- Boxlang Home fixed for windows
- Console reading via &lt; /dev/tty

* * *

## [1.6.0] - 2025-06-05

### Added

- Added comma-separated list support for module installations
- Added remove modules via `--remove`
- Show version of installed modules
- Added record installation back to ForgeBox
- Added `--help` to all commands
- Uploads to new destination on s3: `boxlang-quick-installer`
- md5 and sha256 checksums for the installer
- zip files for the installer
- `version.json` file to track the installer
- Update the `install-boxlang.bat` for Windows to make sure you can run it from anywhere.
- If you are in Powershell 5 or lower, it will now use no progress bar.
- Updated the `install-boxlang.ps1` to add a BOXLANG_HOME env variable to the system and install the boxlang scripts.

* * *

## [1.5.0] - 2025-05-21

### Added

- Permissions for JRE installer
- Added `install-jre.ps1` to install the Java Runtime Environment (JRE) for BoxLang in Windows.
- Version cleanup

### Fixed

- JRE installation directory
- Permissions for JRE Paths

* * *

## [1.4.0] - 2025-03-03

### Changed

- Consolidated the `install-bx-module` and the `install-bx-modules` into one single command `install-boxlang`
- Make `install-bx-module` use the notation `moduleName@version` for specific versions of modules

* * *

## [1.3.0] - 2025-01-13

### Added

- Moved all downloads of the BoxLang modules to come from FORGEBOX since now this is the official distribution point.

* * *

## [1.2.0] - 2024-09-28

* * *

## [1.1.0] - 2024-07-08

### Added

- Added `install-bx-modules` so you can do multi-list installations
- Adding a line to remove existing boxlang jars when installing.

* * *

## [1.0.2] - 2024-06-21

- Use the `latest` as the default now
- Remove old zips upon first install
- Updated release build
- Java 21 as the new standard

* * *

## [1.0.1] - 2024-May-28

### Added

The installer scripts are now installed to: `/usr/local/bin`. So you can reuse them.

- `install-boxlang`
- `install-bx-module`

* * *

## [1.0.0] - 2024-May-27

### Added

- Initial release

[unreleased]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.43.0...HEAD
[1.43.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.42.0...v1.43.0
[1.42.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.41.0...v1.42.0
[1.41.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.40.0...v1.41.0
[1.40.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.39.0...v1.40.0
[1.39.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.38.0...v1.39.0
[1.38.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.37.0...v1.38.0
[1.37.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.36.0...v1.37.0
[1.36.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.35.0...v1.36.0
[1.35.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.34.0...v1.35.0
[1.34.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.33.0...v1.34.0
[1.33.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.32.0...v1.33.0
[1.32.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.31.0...v1.32.0
[1.31.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.30.0...v1.31.0
[1.30.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.29.0...v1.30.0
[1.29.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.28.0...v1.29.0
[1.28.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.27.0...v1.28.0
[1.27.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.26.0...v1.27.0
[1.26.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.25.0...v1.26.0
[1.25.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.24.0...v1.25.0
[1.24.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.23.0...v1.24.0
[1.23.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.21.0...v1.23.0
[1.21.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.21.0...v1.21.0
[1.20.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.19.0...v1.20.0
[1.19.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.18.0...v1.19.0
[1.18.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.17.0...v1.18.0
[1.17.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.6...v1.17.0
[1.16.6]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.5...v1.16.6
[1.16.5]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.4...v1.16.5
[1.16.4]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.3...v1.16.4
[1.16.3]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.2...v1.16.3
[1.16.2]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.1...v1.16.2
[1.16.1]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.16.0...v1.16.1
[1.16.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.15.0...v1.16.0
[1.15.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.14.0...v1.15.0
[1.14.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.13.1...v1.14.0
[1.13.1]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.13.0...v1.13.1
[1.13.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.13.0...v1.13.0
[1.12.1]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.12.0...v1.12.1
[1.12.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.11.0...v1.12.0
[1.11.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.10.0...v1.11.0
[1.10.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.9.0...v1.10.0
[1.9.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.8.0...v1.9.0
[1.8.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.7.1...v1.8.0
[1.7.1]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.7.0...v1.7.1
[1.7.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.4.0...v1.4.0
[1.3.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.3.0...v1.3.0
[1.2.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.2.0...v1.2.0
[1.1.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.0.2...v1.1.0
[1.0.2]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.0.2...v1.0.2
[1.0.1]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/ortus-boxlang/boxlang-quick-installer/compare/eca6d7845aca8001a5a58d405135f7267887ede3...v1.0.0
