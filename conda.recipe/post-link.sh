#!/usr/bin/env bash
# Runs after conda links the package into $PREFIX.
# Conda sets PREFIX, PKG_NAME, PKG_VERSION and PKG_BUILDNUM for this script.
# Anything appended to $PREFIX/.messages.txt is shown to the user by conda.
set -o pipefail

WEKA_EXE="$PREFIX/bin/weka"
LOG_FILE="$PREFIX/pkgs/accelerated-weka-install.log"
PACKAGES_DIR="${WEKA_HOME:-$HOME/wekafiles}/packages"
PACKAGES=(wekaPython wekaDeeplearning4j netlibNativeLinux wekaRAPIDS)

# Packages to install from a URL instead of by name from the WEKA repository.
# The repository still has wekaRAPIDS 0.1.1, which needs Python 3.8 or 3.9.
declare -A PACKAGE_URLS=(
  [wekaRAPIDS]="https://github.com/Waikato/wekaRAPIDS/releases/download/v0.2.0/wekaRAPIDS.zip"
)

python "$PREFIX/bin/accelerated-weka-post-install.py" || exit 1
test -d "$PREFIX/pkgs/weka" || exit 1

: > "$LOG_FILE"
weka_pm() {
  echo "+ weka $*" >> "$LOG_FILE"
  "$WEKA_EXE" -main weka.core.WekaPackageManager "$@" >> "$LOG_FILE" 2>&1
}

weka_pm -refresh-cache

failed=()
for pkg in "${PACKAGES[@]}"; do
  # Remove any older copy first; failing here only means it was not installed.
  weka_pm -uninstall-package "$pkg"
  weka_pm -install-package "${PACKAGE_URLS[$pkg]:-$pkg}"
  # WekaPackageManager exits with 0 even when an install fails.
  [ -f "$PACKAGES_DIR/$pkg/Description.props" ] || failed+=("$pkg")
done

if [ "${#failed[@]}" -gt 0 ]; then
  {
    echo "Accelerated WEKA: these WEKA packages failed to install: ${failed[*]}"
    echo "See $LOG_FILE for details. You can retry with:"
    for pkg in "${failed[@]}"; do
      echo "  weka -main weka.core.WekaPackageManager -install-package ${PACKAGE_URLS[$pkg]:-$pkg}"
    done
  } >> "$PREFIX/.messages.txt"
fi

exit 0
