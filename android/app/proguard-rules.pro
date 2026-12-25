# Preserve generated RoomDatabase implementation constructors under AGP 9 / R8 full mode
# (fixes WorkManager InitializationProvider crash on WorkDatabase_Impl.<init>()).
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
-keepclassmembers class * extends androidx.room.RoomDatabase {
    <init>();
}
-keep class androidx.work.impl.WorkDatabase_Impl {
    <init>();
}
-dontwarn androidx.room.paging.**

# Preserve generic signatures for Gson / TypeToken serialization (e.g. notifications/storage).
-keepattributes Signature,InnerClasses,EnclosingMethod
