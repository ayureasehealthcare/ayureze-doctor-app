# Proguard rules for Ayureze Doctor App
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }

# Razorpay
-keep class com.razorpay.** {*;}
-dontwarn com.razorpay.**

# Agora
-keep class io.agora.** { *; }
-dontwarn io.agora.**

# Generic signatures and line numbers (Gson in local notifications, crash reports)
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
-keepclassmembers class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# Google Play services, sign-in, Gson, OkHttp
-keep class com.google.android.gms.** { *; }
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**
-dontwarn okhttp3.**
-dontwarn org.conscrypt.**
-dontwarn com.google.android.play.core.**

# WebView JavaScript bridges (payment pages)
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class com.razorpay.AnalyticsEvent { *; }
-dontwarn com.google.android.apps.nbu.paisa.inapp.client.api.**

# Room / WorkManager: Room creates each database by reflection (Foo_Impl()),
# so the generated classes and their no-argument constructors must survive R8.
# Without this the app crashes at start: "Failed to create an instance of
# class androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.** extends androidx.room.RoomDatabase { *; }
-keep class androidx.startup.** { *; }
-keep class * implements androidx.startup.Initializer { <init>(); }
-dontwarn androidx.room.paging.**
