{ inputs, ... }: {
  imports = [
    ./system.nix
    ./homebrew.nix
    ./macskk.nix
    inputs.mouse-gesture.darwinModules.default
  ];
}
