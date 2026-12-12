#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/sdk/flutter/bin:$PATH"
cd /mnt/c/Users/daviddang/Downloads/csv_format/flutter_bloc_app
echo "=== FLUTTER ANALYZE ==="
flutter analyze
echo "=== FLUTTER TEST ==="
flutter test
if [ "${1:-}" = "--build-web" ]; then
  echo "=== FLUTTER BUILD WEB ==="
  flutter build web --release
fi
echo "=== ALL CHECKS PASSED ==="
