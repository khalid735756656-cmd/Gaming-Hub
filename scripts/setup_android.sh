#!/usr/bin/env bash
set -e

if [ ! -d android ]; then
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

settings_files = list(Path("android").glob("settings.gradle*"))
app_files = list(Path("android/app").glob("build.gradle*"))

if not settings_files or not app_files:
    raise SystemExit("Gradle files were not found.")

settings = settings_files[0]
text = settings.read_text()
if settings.suffix == ".kts":
    plugin = 'id("com.google.gms.google-services") version "4.4.2" apply false'
else:
    plugin = "id 'com.google.gms.google-services' version '4.4.2' apply false"

if plugin not in text:
    text = text.replace("plugins {", "plugins {\n    " + plugin, 1)
    settings.write_text(text)

app = app_files[0]
text = app.read_text()
if app.suffix == ".kts":
    plugin = 'id("com.google.gms.google-services")'
else:
    plugin = "id 'com.google.gms.google-services'"

if plugin not in text:
    text = text.replace("plugins {", "plugins {\n    " + plugin, 1)
    app.write_text(text)
PY

echo "Firebase Android setup completed."
