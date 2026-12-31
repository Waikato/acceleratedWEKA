#!/usr/bin/env bash
# Runs as root inside the acceleratedWEKA WSL distribution (see install.ps1).
# Installs conda, the acceleratedWEKA conda package and the GUI libraries.
# Safe to run again after a failure.
set -uo pipefail

# The conda package to install. Keep in step with conda.recipe/meta.yaml.
WEKA_VERSION=3.9.7
CONDA_DIR=/opt/miniforge3
ENV_DIR="$CONDA_DIR/envs/accelweka"
BASE_DIR=/opt/accelweka
PACKAGES_DIR="$HOME/wekafiles/packages"
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

mkdir -p "$BASE_DIR/bin"
exec > >(tee "$BASE_DIR/install.log") 2>&1

die() {
  echo "ERROR: $*"
  exit 1
}

rm -f "$BASE_DIR/.complete"

echo "== Installing the libraries the WEKA GUI needs"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq || die "Could not reach the Ubuntu package servers."
apt-get install -y -qq --no-install-recommends curl ca-certificates \
  libxext6 libxrender1 libxtst6 libxi6 libfontconfig1 fonts-dejavu-core \
  > /dev/null || die "Could not install the GUI libraries."

if [ ! -x "$CONDA_DIR/bin/conda" ]; then
  echo "== Installing conda (Miniforge)"
  releases=https://github.com/conda-forge/miniforge/releases
  # Resolve "latest" once, so that the installer and its checksum match.
  url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$releases/latest") \
    || die "Could not reach GitHub."
  tag=${url##*/}
  file="Miniforge3-$tag-Linux-x86_64.sh"
  tmp=$(mktemp -d)
  (cd "$tmp" \
    && curl -fsSLO "$releases/download/$tag/$file" \
    && curl -fsSLO "$releases/download/$tag/$file.sha256" \
    && sha256sum -c "$file.sha256") || die "Could not download Miniforge."
  # An interrupted run can leave a partial folder, which the installer rejects.
  rm -rf "$CONDA_DIR"
  bash "$tmp/$file" -b -p "$CONDA_DIR" > /dev/null || die "Could not install Miniforge."
  rm -rf "$tmp"
fi

echo "== Installing acceleratedWEKA. This downloads several GB."
rm -rf "$ENV_DIR"
"$CONDA_DIR/bin/conda" create -y -q --solver=libmamba -n accelweka \
  -c rapidsai -c conda-forge -c nvidia -c waikato "weka=$WEKA_VERSION" \
  || die "Conda could not install acceleratedWEKA."

# WekaPackageManager reports success even when an install fails.
for pkg in wekaPython wekaDeeplearning4j netlibNativeLinux wekaRAPIDS; do
  [ -f "$PACKAGES_DIR/$pkg/Description.props" ] \
    || die "The WEKA package $pkg was not installed. See $ENV_DIR/pkgs/accelerated-weka-install.log"
done

echo "== Checking that cuML can use the GPU"
"$ENV_DIR/bin/python" -c '
import cupy, cuml
print("cuML", cuml.__version__, "on", cupy.cuda.runtime.getDeviceProperties(0)["name"].decode())
' || die "cuML could not use the GPU."

"$CONDA_DIR/bin/conda" clean -y -q --tarballs > /dev/null
install -m 755 "$SCRIPT_DIR/weka-run.sh" "$BASE_DIR/bin/weka"
touch "$BASE_DIR/.complete"
echo "== acceleratedWEKA is installed"
