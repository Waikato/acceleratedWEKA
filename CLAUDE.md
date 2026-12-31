# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A conda recipe that installs WEKA with GPU support, plus its docs site. There is no application code here. The GPU classifiers (`weka.classifiers.rapids.*`) live in [Waikato/wekaRAPIDS](https://github.com/Waikato/wekaRAPIDS). NVIDIA GPUs only. The package is for Linux; on Windows, the installer in `windows/` runs it inside WSL 2.

## How the package installs

The built conda package is only a few KB of scripts. The real work happens on the user's machine, at install time:

1. `build.py` (build time) copies the `weka` launcher and `accelerated-weka-post-install.py` into `$PREFIX/bin`, and stores the WEKA release in `accelerated-weka-extra-args.json`.
2. `post-link.sh` (install time) runs `accelerated-weka-post-install.py`, which downloads WEKA with its bundled JVM from SourceForge into `$PREFIX/pkgs/weka`.
3. `post-link.sh` then uses WEKA's own package manager to install wekaPython, wekaDeeplearning4j, netlibNativeLinux and wekaRAPIDS.

What follows from this:

- A successful `conda-build` proves little. Test a change by installing the package.
- **WEKA packages go to `~/wekafiles`, not the conda environment.** Installing removes and replaces those four packages there. Always set `WEKA_HOME` to a scratch folder when testing.
- `WekaPackageManager` exits with 0 even when an install fails, so check for the installed files instead.
- Link scripts must use `$PREFIX`. `$CONDA_PREFIX` is whatever environment the user had active.
- The `weka` launcher changes directory, so data file paths passed to it must be absolute.

## Windows installer

`windows/acceleratedweka.iss` (Inno Setup) wraps scripts that install the released conda package in a WSL distribution named `acceleratedWEKA`:

- `install.ps1` checks the PC, turns on WSL and creates the distribution. `provision.sh` then runs inside it.
- `weka-run.sh` replaces the conda `weka` launcher there. It accepts Windows paths, relative paths and paths with spaces, and copies the Java options from WEKA's `weka.sh`.
- `distro-created.txt`, next to the installed scripts, marks the distribution as ours. `uninstall.ps1` deletes nothing without it.
- Shell scripts must keep LF line endings (`.gitattributes`).

acceleratedWEKA has its own version, `AppVersion` in `acceleratedweka.iss`, separate from the WEKA version. Raise it for every release and tag the release `v<AppVersion>`.

Build it on Windows with `ISCC.exe windows\acceleratedweka.iss`. To test the scripts without the installer, run `windows\install.ps1`, then `windows\uninstall.ps1`.

## Versions that must move together

- WEKA: `release` and `version_build` in `meta.yaml`. The download file name also depends on `DEFAULT_BLOB_SUFFIX` in `accelerated-weka-post-install.py`, which has changed between WEKA releases.
- Windows installer: `WEKA_VERSION` in `windows/provision.sh` follows the WEKA version. Upload that conda package before building the installer.
- wekaRAPIDS: `PACKAGE_URLS` in `post-link.sh`. It is pinned to a GitHub release because the WEKA repository had only 0.1.1, for Python 3.8 and 3.9.
- Jep: `jep_version` in `conda_build_config.yaml` must equal the Jep version that wekaRAPIDS bundles.
- Docs: the commands use wekaRAPIDS 0.2 syntax (one class per algorithm, such as `CuMLSVC`, and `-dask` for several GPUs). `CuMLClassifier`, `-learner` and `-py-command` are from 0.1 and no longer exist.

## Commands

There is no test suite. Build in an environment that has `conda-build`:

```sh
conda-build --no-test --no-anaconda-upload --override-channels \
  -c rapidsai -c conda-forge --output-folder <out> conda.recipe
```

The warnings about the numpy version and conda-verify are harmless.

Install the build and run one example on the GPU:

```sh
export WEKA_HOME=<scratch>/wekafiles && mkdir -p "$WEKA_HOME"
conda create -n accelweka-test --override-channels \
  -c file://<out> -c rapidsai -c conda-forge weka
conda activate accelweka-test
weka -main weka.Run .RandomRBF -n 10000 -a 50 > RBFa50n10k.arff
weka -memory 12g -main weka.Run weka.classifiers.rapids.CuMLSVC -split-percentage 80 -t $(pwd)/RBFa50n10k.arff
```

The install log is `$CONDA_PREFIX/pkgs/accelerated-weka-install.log`. Afterwards, delete the test build from the conda package cache (`pkgs/weka-<version>-*`), or conda may use it in place of the released package with the same name.

Docs:

```sh
pip install mkdocs mkdocs-material   # requirements.txt also lists conda tools that pip can't install
mkdocs serve
mkdocs build --strict                # what the deploy checks
```

## Releasing

- The package is published by hand to the `waikato` channel with `anaconda upload -u waikato <file>`.
- Pushing docs changes to `main` on `Waikato/acceleratedWEKA` deploys the site through `.github/workflows/deploy-docs.yml`. Its MkDocs versions are pinned in that file.
- When docs depend on a new package version, upload the package first, because docs go live as soon as they reach `main`.

## Commit

- SHOULD use conventional commit messages. You MAY introduce breaking changes, but MUST
  NOT include `!` or `BREAKING CHANGE` in the commit message since we are pre v1.0.0.
- MUST NOT add `Co-Authored-By: Claude <noreply@anthropic.com>` (or similar) to commit messages.
- MUST add `Assisted-by: AGENT_NAME:MODEL_VERSION [TOOL1] [TOOL2] ...` to the end of
  commit messages and PR descriptions.
  - `AGENT_NAME` is the name of the harness (/tool/framework)
  - `MODEL_VERSION` is the specific model version. SHOULD be as specific as possible
    including model family, version, and size.
  - `[TOOL1] [TOOL2]` are optional agent developer tools or MCP. SHOULD NOT include
    basic developer tools.
  - Example: `Assisted-by: claude-code:claude-sonnet-4.6 github-mcp-server`
  - Example: `Assisted-by: copilot:gemini-3.7-flash`
