# Play Core split-install / deferred components:
# The Flutter embedding (FlutterPlayStoreSplitApplication,
# PlayStoreDeferredComponentManager) references the legacy
# com.google.android.play:core split-install APIs. This app does not use
# deferred components and does not ship that dependency, but the broad
# "-keep class io.flutter.**" rule below keeps those embedding classes,
# so R8 fails with "Missing class com.google.android.play.core.*" unless
# the references are declared safe to ignore.
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
-dontwarn com.google.android.play.core.**

# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Kotlin
-keep class kotlin.** { *; }
-keep class kotlinx.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# QR Scanner (adjust based on the library you're using)
-keep class com.google.zxing.** { *; }
-keep class com.journeyapps.barcodescanner.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep Serializable classes
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# Keep all Activities, Services, BroadcastReceivers, etc.
-keep public class * extends android.app.Activity
-keep public class * extends android.app.Application
-keep public class * extends android.app.Service
-keep public class * extends android.content.BroadcastReceiver
-keep public class * extends android.content.ContentProvider
-keep public class * extends android.app.backup.BackupAgentHelper
-keep public class * extends android.preference.Preference

# Keep the BuildConfig
-keep class **.BuildConfig { *; }

# Keep the support library
-keep class android.support.** { *; }
-keep interface android.support.** { *; }

# Keep any custom Application class
-keep public class * extends android.app.Application

# If you're using androidx
-keep class androidx.** { *; }
-keep interface androidx.** { *; }

# Optional HMS/EMUI and BouncyCastle paths referenced by Huawei SDKs but not
# bundled; guarded at runtime, so suppress R8's missing-class errors.
-dontwarn com.huawei.android.os.**
-dontwarn com.huawei.hianalytics.**
-dontwarn com.huawei.libcore.io.**
-dontwarn org.bouncycastle.**

# Optional platform bridges, resolved by name in MainActivity's
# registerOptionalBridges. R8 sees no reference to them at all, so without a
# keep they are shrunk out of the release build and the lookup throws
# ClassNotFoundException - which the caller correctly reads as "this app was
# composed without that SDK" and silently does nothing, in release only.
# The class name must also survive obfuscation (no allowobfuscation), and
# `public *` covers both callable shapes: the INSTANCE singleton of a Kotlin
# `object` and a @JvmStatic register.
-keep,allowoptimization class **.DefaultHomeBridge { public *; }
-keep,allowoptimization class **.AppChangesBridge { public *; }
-keep,allowoptimization class **.LauncherVerseWidgetBridge { public *; }
-keep,allowoptimization class **.SticksCallBridge { public *; }
-keep,allowoptimization class **.SticksNotifyBridge { public *; }
-keep,allowoptimization class **.LauncherPhoneBridge { public *; }
-keep,allowoptimization class **.SticksLauncherBridge { public *; }
-keep,allowoptimization class **.LauncherStickBridge { public *; }
-keep,allowoptimization class **.NotifyLook { public *; }
-keep,allowoptimization class **.OnePressBridge { public *; }
-keep,allowoptimization class **.TelephonyDialerBridge { public *; }
