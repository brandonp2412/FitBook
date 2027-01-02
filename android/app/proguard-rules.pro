-dontobfuscate

# Room 2.6.1 keeps RoomDatabase subclasses but does not retain their
# no-argument constructors. R8 full mode may remove those constructors even
# though Room instantiates generated database implementations reflectively.
# Match the corrected AndroidX Room consumer rule.
-keep class * extends androidx.room.RoomDatabase { void <init>(); }

# Dart JNI resolves these Kotlin classes and members by name (shared_preferences
# Pigeon bridge). The plugin ships matching consumer rules today; keep them here
# too so a plugin update cannot strip them and hang startup, as in Market Monk #65.
# https://github.com/flutter/packages/blob/main/packages/pigeon/native_interop_guide.md#step-5-android-release-build-configuration-jni
-keep class kotlin.Unit { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$Failure { *; }
-keep class kotlin.coroutines.Continuation { *; }
-keep class kotlin.coroutines.intrinsics.CoroutineSingletons { *; }
-keep class kotlin.coroutines.intrinsics.IntrinsicsKt { *; }
