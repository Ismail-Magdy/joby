# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Audioplayers
-keep class xyz.luan.audioplayers.** { *; }

# Geolocator & Location
-keep class com.baseflow.geolocator.** { *; }
-dontwarn com.google.android.gms.location.**

# URL Launcher, File Picker, Image Cropper & Image Picker
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class com.yalantis.ucrop.** { *; }
-dontwarn com.yalantis.ucrop.**
-keep class io.flutter.plugins.imagepicker.** { *; }

# PDF Viewer
-keep class com.endigo.pdfview.** { *; }
-keep class com.github.barteksc.pdfviewer.** { *; }
-keep class com.shockwave.pdfium.** { *; }

# Flutter Local Notifications & Gson
-keep class com.dexterous.** { *; }
-keepattributes Signature,InnerClasses,EnclosingMethod
-keepattributes RuntimeVisibleAnnotations,RuntimeVisibleParameterAnnotations
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Firebase & Google Sign-In
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class io.flutter.plugins.googlesignin.** { *; }

# Supabase / Ktor / Kotlinx Serialization
-keep class io.supabase.** { *; }
-keep class io.ktor.** { *; }
-dontwarn io.ktor.**
-keepattributes *Annotation*
-keepclassmembers class kotlinx.serialization.json.** { *; }
-keep,includedescriptorclasses class com.ismail.joby.**$$serializer { *; }
-keepclassmembers class com.ismail.joby.** {
    *** Companion;
}
-keepclasseswithmembers class com.ismail.joby.** {
    kotlinx.serialization.KSerializer serializer(...);
}
