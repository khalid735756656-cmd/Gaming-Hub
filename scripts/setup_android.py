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


# Create a compact native Android launcher icon matching the Gaming Hub theme.
from pathlib import Path
drawable = android / "app" / "src" / "main" / "res" / "drawable"
drawable.mkdir(parents=True, exist_ok=True)
icon_xml = """<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#06132A" android:pathData="M0,0h108v108h-108z"/>
    <path android:fillColor="#078BFF" android:pathData="M54,8a46,46 0,1 0,0 92a46,46 0,1 0,0 -92"/>
    <path android:fillColor="#07142B" android:pathData="M54,14a40,40 0,1 0,0 80a40,40 0,1 0,0 -80"/>
    <path android:fillColor="#FFC629" android:pathData="M30,38l8,12 16,-18 16,18 8,-12 4,23h-56z"/>
    <path android:fillColor="#FFFFFF" android:pathData="M27,58c0,-7 5,-12 12,-12h30c7,0 12,5 12,12v10c0,5 -4,9 -9,9h-8l-9,-8h-12l-9,8h-8c-5,0 -9,-4 -9,-9z"/>
    <path android:fillColor="#078BFF" android:pathData="M37,57h4v12h-4zM33,61h12v4h-12z"/>
    <path android:fillColor="#078BFF" android:pathData="M67,59a3,3 0,1 0,0.1 0M75,66a3,3 0,1 0,0.1 0"/>
</vector>
"""
(drawable / "ic_gaming_hub.xml").write_text(icon_xml)
manifest = android / "app" / "src" / "main" / "AndroidManifest.xml"
if manifest.exists():
    manifest_text = manifest.read_text()
    manifest_text = manifest_text.replace('android:icon="@mipmap/ic_launcher"', 'android:icon="@drawable/ic_gaming_hub"')
    manifest_text = manifest_text.replace('android:roundIcon="@mipmap/ic_launcher_round"', 'android:roundIcon="@drawable/ic_gaming_hub"')
    manifest.write_text(manifest_text)
