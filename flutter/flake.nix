{
  description = "A Nix-flake-based Flutter development environment";

  inputs.nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1"; # unstable Nixpkgs

  outputs =
    inputs:

    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forEachSupportedSystem =
        f:
        inputs.nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            inherit system;
            pkgs = import inputs.nixpkgs {
              inherit system;
              config = {
                allowUnfree = true;
                android_sdk.accept_license = true;
              };
            };
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs, system }:
        let
          buildToolsVersion = "36.0.0";
          ndkVersion = "28.2.13676358";
          androidComposition = pkgs.androidenv.composeAndroidPackages {
            buildToolsVersions = [
              buildToolsVersion
              "35.0.0"
              "34.0.0"
            ];
            platformVersions = [
              "36"
              "35"
              "34"
            ];
            abiVersions =
              if pkgs.stdenv.hostPlatform.isAarch64 then
                [ "arm64-v8a" ]
              else
                [ "x86_64" ];
            includeEmulator = true;
            includeSystemImages = true;
            systemImageTypes = [ "google_apis_playstore" ];
            includeNDK = true;
            ndkVersions = [ ndkVersion ];
            useGoogleAPIs = true;
            extraLicenses = [
              "android-googletv-license"
              "android-sdk-arm-dbt-license"
              "android-sdk-license"
              "android-sdk-preview-license"
              "google-gdk-license"
              "intel-android-extra-license"
              "intel-android-sysimage-license"
            ];
          };
          androidSdk = androidComposition.androidsdk;
          androidSdkRoot = "${androidSdk}/libexec/android-sdk";
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              androidSdk
              flutter
              jdk17
              inputs.self.formatter.${system}
            ];

            env = {
              ANDROID_HOME = androidSdkRoot;
              ANDROID_SDK_ROOT = androidSdkRoot;
              ANDROID_NDK_ROOT = "${androidSdkRoot}/ndk/${ndkVersion}";
              JAVA_HOME = pkgs.jdk17.home;
              GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdkRoot}/build-tools/${buildToolsVersion}/aapt2";
            };

            shellHook = ''
              export PATH="${androidSdkRoot}/emulator:${androidSdkRoot}/platform-tools:${androidSdkRoot}/cmdline-tools/latest/bin:$PATH"
            '';
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
