{
  description = "Quickshell desktop config (Home Manager module)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = {nixpkgs, ...}: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    homeManagerModules.default = ./default.nix;

    formatter.${system} = pkgs.alejandra;

    # Structure rules for the new shell (layering, file size, tokens, ...).
    checks.${system}.arch-lint =
      pkgs.runCommand "qs-arch-lint" {nativeBuildInputs = [pkgs.python3];} ''
        python3 ${./tools/arch-lint.py} ${./shell}
        touch $out
      '';

    devShells.${system}.default = pkgs.mkShell {
      packages = [pkgs.quickshell pkgs.alejandra pkgs.statix pkgs.deadnix];
    };
  };
}
