{
  description = "Multi-host NixOS configuration (Impermanence + Disko + Hyprland + SOPS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    revdiff.url = "github:umputun/revdiff";
    cargo-anywhere.url = "github:Rudi-Regentonne/cargo-anywhere";
    wayland-bongocat = {
      url = "github:saatvik333/wayland-bongocat";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    karsten = {
      url = "github:DI0IK/karsten";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware";

    impermanence.url = "github:nix-community/impermanence";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      disko,
      nixos-hardware,
      impermanence,
      lanzaboote,
      sops-nix,
      revdiff,
      cargo-anywhere,
      wayland-bongocat,
      karsten,
      nix-index-database,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      mkHost =
        {
          hostPath,
          homeModule,
          extraModules ? [ ],
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = [
            ./modules/common
            ./modules/hardware
            ./modules/disko/btrfs-luks-tmpfs.nix
            disko.nixosModules.disko
            home-manager.nixosModules.home-manager
            impermanence.nixosModules.impermanence
            lanzaboote.nixosModules.lanzaboote
            sops-nix.nixosModules.sops
            karsten.nixosModules.default
            hostPath
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "hm-bak";
                extraSpecialArgs = {
                  inherit revdiff cargo-anywhere wayland-bongocat;
                  rustdeskPublicKeyFile = "/run/secrets/rustdesk-pub";
                };
                users.qajus = {
                  imports = [
                    nix-index-database.homeModules.default
                    ./home/home.nix
                    homeModule
                  ];
                };
              };
            }
          ]
          ++ extraModules;
        };

      frankSystem = mkHost {
        hostPath = ./hosts/frank;
        homeModule = ./home/hosts/frank;
      };

      heinzSystem = mkHost {
        hostPath = ./hosts/heinz;
        homeModule = ./home/hosts/heinz;
      };

      installerSystem = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          ./iso
        ];
      };
    in
    {
      nixosConfigurations = {
        frank = frankSystem;
        Frank = frankSystem;
        heinz = heinzSystem;
        Heinz = heinzSystem;
        installer = installerSystem;
      };

      packages.${system} = {
        iso = installerSystem.config.system.build.isoImage;
      };

      # Tools for working on this repo. No Node, no JDK.
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          age
          age-plugin-yubikey
          git
          nil
          nixpkgs-fmt
          sbctl
          sops
          yubikey-manager
          (writeShellScriptBin "deploy-heinz" ''
            cd ~/Frank && git add -A && exec nixos-rebuild switch --flake ~/Frank#Heinz --target-host heinz --sudo --ask-elevate-password "$@"
          '')
        ];
      };

      formatter.${system} = pkgs.nixpkgs-fmt;
    };
}
