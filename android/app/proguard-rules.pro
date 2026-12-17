# The reminder receivers and the activity that answers notification taps are
# reached by name from the manifest, so R8 must not rename or drop them.
-keep class com.youssifmedhate.masar_german.MainActivity { *; }
-keep class com.youssifmedhate.masar_german.ReminderReceiver { *; }
-keep class com.youssifmedhate.masar_german.BootReceiver { *; }
-keep class com.youssifmedhate.masar_german.Reminder { *; }

# Flutter's embedding is reached through reflection by the engine.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
