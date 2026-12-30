_: {
  projectRootFile = "flake.nix";

  programs = {
    nixfmt.enable = true;

    shfmt = {
      enable = true;
      indent_size = 2;
      simplify = true;
    };

    stylua.enable = true;

    taplo.enable = true;

    ruff.enable = true;
  };
}
