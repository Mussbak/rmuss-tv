set -e
mkdir -p app && cd app
npm init -y > /dev/null
npm i @capacitor/core@6 @capacitor/cli@6 @capacitor/android@6
mkdir -p www && cp ../index.html www/index.html

cat > capacitor.config.json <<'JSON'
{
  "appId": "com.rmuss.tv",
  "appName": "RMUSS TV",
  "webDir": "www",
  "server": { "androidScheme": "http" },
  "android": { "allowMixedContent": true },
  "plugins": { "CapacitorHttp": { "enabled": true } }
}
JSON

npx cap add android
npx cap sync android

MANIFEST=android/app/src/main/AndroidManifest.xml
grep -q usesCleartextTraffic "$MANIFEST" || sed -i 's/<application/<application android:usesCleartextTraffic="true"/' "$MANIFEST"

mkdir -p android/app/src/main/java/com/rmuss/tv
cat > android/app/src/main/java/com/rmuss/tv/MainActivity.java <<'JAVA'
package com.rmuss.tv;

import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.JavascriptInterface;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
  @Override
  public void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    getBridge().getWebView().addJavascriptInterface(new Object() {
      @JavascriptInterface
      public void playVideo(String url, String pkg) {
        Intent i = new Intent(Intent.ACTION_VIEW);
        i.setDataAndType(Uri.parse(url), "video/*");
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        if (pkg != null && !pkg.isEmpty()) {
          try {
            i.setPackage(pkg);
            MainActivity.this.startActivity(i);
            return;
          } catch (Exception e) {
            i.setPackage(null);
          }
        }
        Intent c = Intent.createChooser(i, "Ouvrir avec");
        c.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        MainActivity.this.startActivity(c);
      }
    }, "RmussNative");
  }
}
JAVA

cd android
chmod +x gradlew
./gradlew assembleDebug --no-daemon
