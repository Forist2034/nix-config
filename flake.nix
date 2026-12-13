{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence.url = "github:nix-community/impermanence";

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    microvm = {
      url = "github:microvm-nix/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    http-capture = {
      url = "github:Forist2034/http-capture";
      flake = false;
    };

    task-util = {
      url = "github:Forist2034/task-util";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    browser-utils = {
      type = "github";
      owner = "Forist2034";
      repo = "browser-utils";
      # FIXME: fix compilation errors
      rev = "2e1e71820ef58bd3512fcd833eedd2390aa30597";

      inputs.nixpkgs.follows = "nixpkgs";
    };

    proxy-cli = {
      url = "github:Forist2034/proxy-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    private-config = {
      # need to set remote to absolute path of a local git repo to make submodule
      # relative path resolve to a absolute local directory
      url = "path:private";
    };

    cfglib = {
      url = "path:config-lib";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        nixvim.follows = "nixvim";
        microvm.follows = "microvm";
      };
    };

    self.submodules = true;
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      impermanence,
      cfglib,
      ...
    }@inputs:
    let
      local-lib = (import ./lib) nixpkgs.lib;
      private = inputs.private-config.config {
        inherit local-lib;
        inherit (nixpkgs) lib;
      };
      args = {
        inherit local-lib private;
        inherit (nixpkgs) lib;
        inherit inputs;
        inherit (cfglib) cfglib;
      };
      hosts = (import ./hosts) args;
      locations = (import ./locations) args;
      parts = import (./parts) args;
      services = (import ./services) args;
      suites = (import ./suites) args;
      graphical = import ./graphical;
      system = (import ./system) args;
      home = import ./home;
      users = import ./users;
      modules = (import ./modules) args;
    in
    {
      nixosConfigurations =
        let
          mkConfig =
            info: configs:
            nixpkgs.lib.nixosSystem {
              inherit (info) system;
              specialArgs = {
                inherit inputs info;
                inherit
                  hosts
                  locations
                  local-lib
                  parts
                  private
                  services
                  suites
                  users
                  ;
                inherit
                  graphical
                  home
                  modules
                  system
                  ;
                inherit (cfglib) cfglib;
              };
              modules = configs;
            };
          flake-keep =
            let
              flake-inputs = (import ./flake-keep.nix) { inherit (inputs) self; };
            in
            { pkgs, ... }@args:
            {
              environment.etc."flake-inputs".source = flake-inputs args;
            };
        in
        {
          nixos-desktop0 = mkConfig hosts.nixos-desktop0 [
            ./hosts/nixos-desktop0/configuration.nix
            flake-keep
          ];
          nixos-laptop0 = mkConfig hosts.nixos-laptop0 [
            ./hosts/nixos-laptop0/configuration.nix
            flake-keep
          ];
          nixos-sbc0 = mkConfig hosts.nixos-sbc0 [
            ./hosts/nixos-sbc0/configuration.nix
            (
              { pkgs, ... }@args:
              {
                system.build.source = (import ./flake-keep.nix) { inherit (inputs) self; } args;

                nixpkgs.buildPlatform = {
                  system = "x86_64-linux";
                };
              }
            )
          ];
          nixos-tablet0 = mkConfig hosts.nixos-tablet0 [
            ./hosts/nixos-tablet0/configuration.nix
            flake-keep
          ];
        };

      devShells = {
        x86_64-linux = {
          sbc0-kernel-config = hosts.nixos-sbc0.shells.kernelConfigEnv {
            inherit nixpkgs;
            localSystem = "x86_64-linux";
          };
        };
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
