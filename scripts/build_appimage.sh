#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-v2.0.0}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE_DIR="${ROOT_DIR}/build/linux/x64/release/bundle"
APPDIR="${ROOT_DIR}/build/appimage/inkFlow.AppDir"
RELEASES_DIR="${ROOT_DIR}/releases"
OUT_FILE="${RELEASES_DIR}/inkFlow-linux-x64-${TAG}.AppImage"
ICON_SRC="${ROOT_DIR}/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"

if [[ ! -d "${BUNDLE_DIR}" ]]; then
  echo "Erro: bundle Linux não encontrado em ${BUNDLE_DIR}. Execute 'flutter build linux --release' primeiro." >&2
  exit 1
fi

rm -rf "${APPDIR}"
mkdir -p "${APPDIR}/usr/bin" "${RELEASES_DIR}"

cp -a "${BUNDLE_DIR}/." "${APPDIR}/usr/bin/"

cat > "${APPDIR}/AppRun" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
APPDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "${APPDIR}/usr/bin/inkflow" "$@"
EOF
chmod +x "${APPDIR}/AppRun"

cat > "${APPDIR}/inkflow.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=inkFlow
Comment=Estúdio de Criação de Gibis e Mangás 100% local-first
Exec=inkflow
Icon=inkflow
Categories=Graphics;2DGraphics;
Terminal=false
EOF

if [[ -f "${ICON_SRC}" ]]; then
  cp "${ICON_SRC}" "${APPDIR}/inkflow.png"
else
  echo "Aviso: ícone não encontrado em ${ICON_SRC}." >&2
fi

if command -v appimagetool >/dev/null 2>&1; then
  TOOL="appimagetool"
else
  TOOL="/tmp/appimagetool-x86_64.AppImage"
  if [[ ! -x "${TOOL}" ]]; then
    curl -fsSL -o "${TOOL}" "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"
    chmod +x "${TOOL}"
  fi
fi

rm -f "${OUT_FILE}"
ARCH=x86_64 "${TOOL}" --appimage-extract-and-run "${APPDIR}" "${OUT_FILE}"
echo "AppImage gerado em: ${OUT_FILE}"
