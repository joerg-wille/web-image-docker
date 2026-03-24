#!/bin/bash
set -euo pipefail

if [[ -z "${1-}" ]]; then
  echo "Usage: ./build.sh [-clean] [<JavaFile.java>]"
  exit 1
fi

JAVA_FILE="$1"
CLASS_NAME="$(basename "${JAVA_FILE%.java}")"
MODULE_LC="${CLASS_NAME,,}"
OUT_DIR="/work/dist/${CLASS_NAME}"

mkdir -p "${OUT_DIR}"

echo "==> Compiling ${JAVA_FILE} with javac and svm-wasm.jar on classpath..."
/opt/graalvm/bin/javac \
  -d "${OUT_DIR}" \
  -cp /opt/graalvm/lib/svm/svm-wasm.jar \
  "${JAVA_FILE}"

echo "==> Building WebAssembly module with native-image..."
cd "${OUT_DIR}"
/opt/graalvm/bin/native-image --tool:svm-wasm -cp . "${CLASS_NAME}"

# Generate index.html for browser
cat > index.html <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>${CLASS_NAME}</title>
</head>
<body>
  <pre id="output"></pre>
  <script>
    const pre = document.getElementById('output');
    const orig = console.log.bind(console);
    console.log = (...args) => { pre.textContent += args.join(' ') + '\n'; orig(...args); };
  </script>
  <script src="${MODULE_LC}.js"></script>
</body>
</html>
HTML

echo ""
echo "Generated files:"
ls -lh "${OUT_DIR}/"

echo ""
echo "=========================================="
echo " Open in browser: http://localhost:8000"
echo " Stop with: Ctrl+C"
echo "=========================================="
echo ""
exec /opt/graalvm/bin/jwebserver -p 8000 -b 0.0.0.0 -d "${OUT_DIR}"
