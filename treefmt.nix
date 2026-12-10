{ ... }:

{
  # Used to find the project root
  projectRootFile = "flake.nix";

  # Enable formatters
  programs.nixfmt.enable = true;
  programs.prettier.enable = true;
  programs.typstyle.enable = true;
}
