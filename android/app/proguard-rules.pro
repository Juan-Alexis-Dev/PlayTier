# Release builds shrink the code with R8. The Spotify App Remote SDK
# (spotify_sdk, Android) reads its classes by reflection (Gson), so keep
# them or playback control fails only in release builds.
-keep class com.spotify.** { *; }
-dontwarn com.spotify.**
-keepattributes Signature, *Annotation*
