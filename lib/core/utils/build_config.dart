/// VidyaBuildConfig outlines the compilation directives, Proguard retention bounds,
/// and OS permission profiles required for release deployments of the Vidya application.
class VidyaBuildConfig {
  static const String appVersion = '1.0.0';
  static const String buildNumber = '1';
  
  // Hardcoded assets configuration optimized for Indian English and Hindi offline speech
  static const String voiceLocale = 'en-IN';
  static const String acousticModelLocale = 'en-in';

  /// Release Compilation Instructions
  ///
  /// Run the following command in terminal to build the release Android App Bundle (AAB) with:
  /// - Strict Dart compilation code obfuscation
  /// - Stripped debug symbols (reduces base APK size by ~15-20%)
  /// - Target split architecture support
  ///
  /// ```bash
  /// flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
  /// ```
  ///
  /// For iOS Release App (IPA):
  /// ```bash
  /// flutter build ipa --release --obfuscate --split-debug-info=build/ios/outputs/symbols
  /// ```
  
  /// Proguard Rules config (`android/app/proguard-rules.pro`):
  /// Append these entries to prevent code shrinker from stripping JNI libraries (Vosk, SQLite, Firebase):
  ///
  /// ```proguard
  /// -keep class org.vosk.** { *; }
  /// -keep class com.google.firebase.** { *; }
  /// -keep class org.swig.sqlite.** { *; }
  /// -dontwarn org.vosk.**
  /// ```
  
  /// Hardware Permissions Map:
  ///
  /// 1. Android Manifest (`android/app/src/main/AndroidManifest.xml`):
  ///    ```xml
  ///    <uses-permission android:name="android.permission.RECORD_AUDIO" />
  ///    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
  ///    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
  ///    ```
  ///
  /// 2. iOS Info.plist (`ios/Runner/Info.plist`):
  ///    ```xml
  ///    <key>NSMicrophoneUsageDescription</key>
  ///    <string>Vidya requires mic access to decode student voice answers locally.</string>
  ///    <key>NSSpeechRecognitionUsageDescription</key>
  ///    <string>Vidya requires speech recognition privileges to convert local responses to text.</string>
  ///    ```
}
