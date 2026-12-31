#!/usr/bin/env bash
# Installed as /opt/accelweka/bin/weka inside the WSL distribution.
# Takes the same -memory and -main options as WEKA's own weka.sh, and also
# accepts Windows paths. It starts Java itself because weka.sh splits
# arguments that contain spaces, which are common in Windows paths, and
# because the conda launcher changes directory, which breaks relative paths.

source /opt/miniforge3/etc/profile.d/conda.sh
conda activate accelweka || exit 1

WEKA_DIR="$CONDA_PREFIX/pkgs/weka"
java=("$WEKA_DIR"/jre/*/bin/java)
if [ ! -x "${java[0]}" ]; then
  echo "WEKA is not installed correctly. Run the acceleratedWEKA installer again." >&2
  exit 1
fi

main=weka.gui.GUIChooser
heap=()
args=()
while [ $# -gt 0 ]; do
  case "$1" in
    -memory) heap=("-Xmx${2:?-memory needs a value}"); shift 2 ;;
    -main) main=${2:?-main needs a class name}; shift 2 ;;
    # C:\data\iris.arff, C:/data/iris.arff or \\server\share\iris.arff
    [A-Za-z]:[\\/]* | \\\\*) args+=("$(wslpath -u "$1")"); shift ;;
    # data\iris.arff, but only if that file exists: options can contain backslashes
    *\\*)
      if [ -e "${1//\\//}" ]; then args+=("${1//\\//}"); else args+=("$1"); fi
      shift ;;
    *) args+=("$1"); shift ;;
  esac
done

exec "${java[0]}" \
  --enable-native-access=ALL-UNNAMED \
  --enable-native-access=javafx.graphics \
  --add-opens=java.base/java.lang=ALL-UNNAMED \
  -classpath "$WEKA_DIR/weka.jar" "${heap[@]}" "$main" "${args[@]}"
