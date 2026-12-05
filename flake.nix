{
  description = "Blender, repackaged from the official Linux x64 binary release";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      updateScript = pkgs.writeShellApplication {
        name = "update-blender";
        runtimeInputs = with pkgs; [
          coreutils
          curl
          gawk
          gnugrep
          jq
          xxd
        ];
        text = builtins.readFile ./update.sh;
      };
    in
    {
      packages.${system} = rec {
        blender = pkgs.callPackage ./package.nix { };
        default = blender;
      };

      # Rewrites version.json with the latest stable release and its hash.
      # Run from the repository root: nix run .#update
      apps.${system}.update = {
        type = "app";
        program = "${updateScript}/bin/update-blender";
      };

      overlays.default = final: _prev: {
        blender-bin = final.callPackage ./package.nix { };
      };
    };
}
