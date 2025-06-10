#################################
# Flutter & R8 compatibility
#################################
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.app.** { *; }

#################################
# Google Play Core (split install, integrity, etc.)
#################################
-keep class com.google.android.play.** { *; }
-dontwarn com.google.android.play.**

#################################
# Firebase
#################################
# Needed for Firebase Auth
-keep class com.google.firebase.auth.** { *; }

# Needed for Firebase Messaging
-keep class com.google.firebase.messaging.** { *; }

# Needed for AppCheck
-keep class com.google.firebase.appcheck.** { *; }

# Needed for Firebase Analytics
-keep class com.google.firebase.analytics.** { *; }

# Needed for Google Services JSON (for analytics, messaging, etc.)
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

#################################
# Google Maps
#################################
-keep class com.google.android.gms.maps.** { *; }
-keep interface com.google.android.gms.maps.** { *; }

#################################
# uCrop (image cropping lib)
#################################
-keep class com.yalantis.ucrop.** { *; }

#################################
# Kotlin and coroutines (if you use any in other plugins)
#################################
-dontwarn kotlin.**
-keep class kotlin.** { *; }

#################################
# AndroidX Desugar and Java 11 features
#################################
-dontwarn j$.**
-keep class j$.** { *; }

#################################
# Optional (fix R8 missing references)
#################################
-keepattributes *Annotation*
-keepattributes InnerClasses
-keepattributes Signature
-keepattributes EnclosingMethod
