{ pkgs ? import <nixpkgs> { } }:

pkgs.mkShell {
  packages = with pkgs; [
    flutter
    sqlite
    cmake
    ninja
    pkg-config
    clang
    gtk3
  ];

  shellHook = ''
    export LD_LIBRARY_PATH="$PWD/build/linux/x64/debug/bundle/lib:$PWD/build/linux/x64/release/bundle/lib:${pkgs.sqlite.out}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    echo "Flutter sleep tracker Linux environment ready."
    echo "Run: flutter run -d linux"
  '';
}
