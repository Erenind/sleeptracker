let
  pkgs = import <nixpkgs> { config.allowUnfree = true; };
  androidEnv = pkgs.callPackage
    "${pkgs.path}/pkgs/development/mobile/androidenv"
    { licenseAccepted = true; };
  android = androidEnv.composeAndroidPackages {
    includeEmulator = false;
    includeSystemImages = false;
    includeNDK = true;
    includeCmake = false;
    platformVersions = [ "36" ];
    buildToolsVersions = [ "36.0.0" ];
    ndkVersions = [ "28.2.13676358" ];
  };
  jdk = pkgs.jdk21;
in
pkgs.mkShell {
  packages = [
    pkgs.flutter
    android.androidsdk
    jdk
  ];

  ANDROID_HOME = "${android.androidsdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${android.androidsdk}/libexec/android-sdk";
  JAVA_HOME = "${jdk.home}";
  # Keep mutable Gradle build state separate while reusing downloaded
  # dependencies and the Gradle distribution from the sibling app.
  GRADLE_USER_HOME = "/tmp/sleeptracker-gradle-home-v6";
  FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn";

  shellHook = ''
    mkdir -p "$GRADLE_USER_HOME/caches" "$GRADLE_USER_HOME/wrapper"
    if [[ ! -e "$GRADLE_USER_HOME/caches/modules-2" && -d /tmp/aitally-gradle-home/caches/modules-2 ]]; then
      ln -s /tmp/aitally-gradle-home/caches/modules-2 "$GRADLE_USER_HOME/caches/modules-2"
    fi
    if [[ ! -e "$GRADLE_USER_HOME/wrapper/dists" && -d /tmp/aitally-gradle-home/wrapper/dists ]]; then
      ln -s /tmp/aitally-gradle-home/wrapper/dists "$GRADLE_USER_HOME/wrapper/dists"
    fi
    export PATH="${android.androidsdk}/libexec/android-sdk/platform-tools:$PATH"
    echo "Flutter sleep tracker Android environment ready."
    echo "Run: flutter build apk --debug"
  '';
}
