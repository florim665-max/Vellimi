#!/usr/bin/env bash
set -euo pipefail
sdk=${ANDROID_HOME:?Set ANDROID_HOME}
bt="$sdk/build-tools/34.0.0"
android="$sdk/platforms/android-34/android.jar"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
mkdir "$out/classes"
"$bt/aapt2" compile --dir res -o "$out/res.zip"
"$bt/aapt2" link -I "$android" --manifest AndroidManifest.xml -A assets -o "$out/app.apk" "$out/res.zip"
javac --release 8 -classpath "$android" -d "$out/classes" MainActivity.java
"$bt/d8" --lib "$android" --min-api 24 --output "$out" "$out/classes/com/florim665/vellimi/MainActivity.class"
(cd "$out" && zip -q app.apk classes.dex)
"$bt/zipalign" 4 "$out/app.apk" "$out/aligned.apk"
keytool -genkeypair -keystore "$out/test.jks" -storepass android -keypass android -alias test -dname CN=Test -keyalg RSA -validity 3650
"$bt/apksigner" sign --ks "$out/test.jks" --ks-pass pass:android --out Vellimi-test.apk "$out/aligned.apk"
"$bt/apksigner" verify --verbose Vellimi-test.apk
