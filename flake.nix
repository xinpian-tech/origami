{
  description = "Origami — reusable CI actions for Nixbot";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixbot = {
      url = "github:Mic92/nixbot";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, nixbot, ... }:
    let
      # Effects run on the controller, even when publishing cross-built paths.
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      inherit (pkgs.lib) fileset;
      packages = import ./actions { inherit pkgs; };
      lib = import ./lib {
        inherit packages;
        inherit (pkgs) lib;
        inherit (nixbot.lib.effects { inherit pkgs; }) mkEffect;
      };
      formatterSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      sourceFor =
        ext:
        fileset.toSource {
          root = ./.;
          fileset = fileset.intersection (fileset.unions [
            ./flake.nix
            ./actions
            ./lib
          ]) (fileset.fileFilter (file: file.hasExt ext) ./.);
        };
    in
    {
      inherit lib;
      packages.${system} = packages;
      checks.${system} = {
        lint-python =
          pkgs.runCommand "check-lint-python"
            {
              nativeBuildInputs = [ pkgs.ruff ];
              src = sourceFor "py";
            }
            ''
              ruff check --cache-dir "$TMPDIR/ruff" "$src"
              touch "$out"
            '';
        lint-nix =
          pkgs.runCommand "check-lint-nix"
            {
              nativeBuildInputs = [ pkgs.nixfmt ];
              src = sourceFor "nix";
            }
            ''
              find "$src" -name '*.nix' -exec nixfmt --check {} +
              touch "$out"
            '';
      };
      formatter = pkgs.lib.genAttrs formatterSystems (s: nixpkgs.legacyPackages.${s}.nixfmt-tree);
    };
}
