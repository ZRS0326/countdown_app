# Flutter ProGuard Rules for Countdown App
# =====================================================
# Flutter 核心
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.flutter_plugin_android_lifecycle.** { *; }

# Riverpod
-keep class * extends androidx.lifecycle.ViewModel { *; }
-keepclassmembers class * extends androidx.lifecycle.ViewModel {
    <init>(...);
}

# Gson (used by some plugins internally)
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer

# Archive
-keep class org.apache.commons.compress.** { *; }

# Model / Entity classes (sqflite data models)
-keep class com.countdown.countdown_app.data.models.** { *; }
-keep class com.countdown.countdown_app.data.entities.** { *; }

# Google Play Core (Flutter SplitApplication 引用，本地发布不需要)
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.SplitInstallException
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManager
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManagerFactory
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest$Builder
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest
-dontwarn com.google.android.play.core.splitinstall.SplitInstallSessionState
-dontwarn com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
-dontwarn com.google.android.play.core.tasks.OnFailureListener
-dontwarn com.google.android.play.core.tasks.OnSuccessListener
-dontwarn com.google.android.play.core.tasks.Task

# home_widget 插件
-keep class es.antonborri.home_widget.** { *; }
-keepclassmembers class es.antonborri.home_widget.** { *; }

# 桌面小组件 & 主界面（必须保持类名，Android 系统通过类名反射查找）
-keep class com.countdown.countdown_app.CountdownWidgetReceiver { *; }
-keep class com.countdown.countdown_app.MainActivity { *; }

# 通用
-keepattributes SourceFile,LineNumberTable
-keepattributes InnerClasses,EnclosingMethod
-renamesourcefileattribute SourceFile
