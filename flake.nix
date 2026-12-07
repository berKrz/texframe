{
  description = "A paper written with texframe";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          # texframe's environment (texframe/default.nix, managed by `just
          # update`); add TeX or Python packages for your paper here
          texframe = import ./texframe {
            inherit pkgs;
            extraTexPackages = ps: [ ];
            extraPythonPackages = ps: [ ];
          };
        in
        {
          default = pkgs.mkShell {
            packages = texframe.packages ++ [
              # your own tools
            ];
          };
        }
      );
    };
}
