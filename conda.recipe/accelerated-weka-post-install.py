#!/usr/bin/env python3
"""Post-install step for the Accelerated WEKA conda package.

Called from post-link.sh. Downloads the WEKA release zip (with its bundled
JVM) from SourceForge and unpacks it into ``$PREFIX/pkgs/weka``, where the
``weka`` launcher script expects it.

Conda sets PREFIX, PKG_NAME, PKG_VERSION and PKG_BUILDNUM for link scripts.
CONDA_PREFIX is not set by conda here (it is whatever environment the user
had active), so everything below is based on PREFIX.
"""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.parse
from pathlib import Path

DEFAULT_DOWNLOAD_URL = "https://sourceforge.net/projects/weka/files/"
# SourceForge file name suffix of the Linux x64 build with a bundled JVM.
# WEKA 3.9.6 used "azul-zulu-linux"; 3.9.7 onwards ships Bellsoft builds.
DEFAULT_BLOB_SUFFIX = "bellsoft-x64-linux"


def dashed(version):
    """Turn '3.9.7' into '3-9-7', the form WEKA uses in file names."""
    return version.replace(".", "-")


def read_config(prefix):
    """Collect the package settings that build.py stored at build time."""
    extra_args_file = prefix / "bin" / "accelerated-weka-extra-args.json"
    with open(extra_args_file, "r") as f:
        extra_args = json.load(f)

    version = os.environ["PKG_VERSION"]
    release = extra_args["release"]
    blob_suffix = extra_args.get("blob_suffix", DEFAULT_BLOB_SUFFIX)

    download_root = os.environ.get("PROXY_DEV_DOWNLOAD_WEKA", DEFAULT_DOWNLOAD_URL)
    base_url = urllib.parse.urljoin(download_root, f"weka-{dashed(release)}/{version}/")

    return {
        "version": version,
        "base_url": base_url,
        "blob": f"weka-{dashed(version)}-{blob_suffix}.zip",
    }


def download(url, target):
    print(f"Downloading {url} to {target}")
    subprocess.run(["wget", url, "-O", str(target), "-q"], check=True)


def install_weka(config, prefix):
    """Download and unpack WEKA into $PREFIX/pkgs/weka."""
    install_dir = prefix / "pkgs" / "weka"

    # Download and unpack in a scratch directory: the package is named "weka",
    # so $PREFIX/pkgs/<name> is the install directory itself.
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        blob_path = tmp / config["blob"]
        download(urllib.parse.urljoin(config["base_url"], config["blob"]), blob_path)

        # unzip (not zipfile) so the bundled JVM keeps its executable bits.
        subprocess.run(["unzip", "-q", str(blob_path), "-d", str(tmp / "unpacked")], check=True)
        unpacked = tmp / "unpacked" / f"weka-{dashed(config['version'])}"
        if not unpacked.is_dir():
            found = ", ".join(sorted(p.name for p in (tmp / "unpacked").iterdir()))
            raise RuntimeError(
                f"Expected {unpacked.name}/ inside {config['blob']}, found: {found}")

        if install_dir.exists():
            shutil.rmtree(install_dir)
        install_dir.parent.mkdir(parents=True, exist_ok=True)
        shutil.copytree(unpacked, install_dir, symlinks=True)

    print(f"WEKA {config['version']} installed in {install_dir}")


def main():
    if not sys.platform.startswith("linux"):
        raise RuntimeError(f"Unsupported platform: {sys.platform} (Linux only)")

    prefix = Path(os.environ["PREFIX"])
    os.environ["DISPLAY"] = ""
    install_weka(read_config(prefix), prefix)


if __name__ == "__main__":
    main()
