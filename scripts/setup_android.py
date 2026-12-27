from pathlib import Path
import shutil

root = Path(__file__).resolve().parent.parent
android = root / "android"
source = root / "google-services.json"
target = android / "app" / "google-services.json"

if not android.exists():
    raise SystemExit("Run flutter create before this script.")

if not target.exists() and source.exists():
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)

if not target.exists():
    raise SystemExit("google-services.json was not found.")

settings_files = list(android.glob("settings.gradle*"))
app_files = list((android / "app").glob("build.gradle*"))

if not settings_files or not app_files:
    raise SystemExit("Android Gradle files were not found.")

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

print("Firebase Android setup completed.")
