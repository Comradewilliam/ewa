# Flutter engine & wrapper classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# flutter_secure_storage & Tink/Keystore crypto wrappers
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**
-dontwarn javax.annotation.**

# url_launcher & AndroidX Browser / Chrome Custom Tabs
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class androidx.browser.customtabs.** { *; }
-dontwarn androidx.browser.**

# webview_flutter & AndroidX WebKit wrappers
-keep class io.flutter.plugins.webviewflutter.** { *; }
-keep class androidx.webkit.** { *; }
-dontwarn androidx.webkit.**

# mobile_scanner, CameraX & MLKit Barcode Scanning
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.barhopper.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn androidx.camera.**
