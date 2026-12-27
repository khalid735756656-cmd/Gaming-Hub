#!/usr/bin/env bash
set -e

if [ ! -f android/settings.gradle.kts ] || [ ! -f android/app/build.gradle.kts ]; then
  echo "Android files are missing. Run flutter create first."
  exit 1
fi

mkdir -p android/app
if [ ! -f android/app/google-services.json ] && [ -f google-services.json ]; then
  cp google-services.json android/app/google-services.json
fi

if [ ! -f android/app/google-services.json ]; then
  echo "google-services.json is missing."
  exit 1
fi

python3 - <<'PY'
from pathlib import Path

settings = Path("android/settings.gradle.kts")
text = settings.read_text()
plugin = 'id("com.google.gms.google-services") version "4.4.2" apply false'
if plugin not in text:
    text = text.replace("plugins {", "plugins {\n    " + plugin, 1)
    settings.write_text(text)

app = Path("android/app/build.gradle.kts")
text = app.read_text()
plugin = 'id("com.google.gms.google-services")'
if plugin not in text:
    text = text.replace("plugins {", "plugins {\n    " + plugin, 1)
    app.write_text(text)
PY

echo "Firebase Android setup completed."
