{
  description = "Wireguard config generator";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-25.11";
  };

  outputs =
    { self, nixpkgs }:
    let
      lastModifiedDate = self.lastModifiedDate or self.lastModified or "19700101";
      version = builtins.substring 0 8 lastModifiedDate;

      supportedSystems = [
        "x86_64-linux"
        "x86_64-darwin"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      nixpkgsFor = forAllSystems (system: import nixpkgs { inherit system; });
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgsFor.${system};
        in
        {
          wg-builder = pkgs.buildGoModule {
            pname = "wg-builder";
            inherit version;
            src = ./.;

            vendorHash = null;
          };
        }
      );

      defaultPackage = forAllSystems (system: self.packages.${system}.wg-builder);

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.wg-builder}/bin/wg-builder";
        };
      });

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgsFor.${system};
        in
        {
          default = pkgs.mkShell {
            buildInputs = [
              pkgs.go
              pkgs.gopls
              pkgs.go-tools
              pkgs.gotools
            ];
          };
        }
      );
    };
}
