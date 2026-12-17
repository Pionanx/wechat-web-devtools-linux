{
  description = "WeChat DevTools for Linux packaged for Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f {
            inherit system;
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
          }
        );
    in
    {
      packages = forAllSystems (
        { pkgs, ... }:
        {
          wechat-devtools = pkgs.callPackage ./nix/package.nix { };
          default = self.packages.${pkgs.stdenv.hostPlatform.system}.wechat-devtools;
        }
      );

      apps = forAllSystems (
        { system, ... }:
        let
          package = self.packages.${system}.default;
        in
        {
          default = {
            type = "app";
            program = "${package}/bin/wechat-devtools";
          };
          wechat-devtools = {
            type = "app";
            program = "${package}/bin/wechat-devtools";
          };
          wechat-devtools-cli = {
            type = "app";
            program = "${package}/bin/wechat-devtools-cli";
          };
          wechatide = {
            type = "app";
            program = "${package}/bin/wechatide";
          };
        }
      );

      overlays.default = final: prev: {
        wechat-devtools = final.callPackage ./nix/package.nix { };
      };

      nixosModules.default = import ./nix/module.nix self;
      homeManagerModules.default = import ./nix/home-manager-module.nix self;
    };
}
