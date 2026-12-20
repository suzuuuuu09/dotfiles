{ inputs, ... }: {
  imports = [
    ./system.nix
    ./homebrew.nix
    ./macskk.nix
    ./headphone-gain
    inputs.mouse-gesture.darwinModules.default
  ];
}
