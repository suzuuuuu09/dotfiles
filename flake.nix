{
  description = "suzuuuuu09 Nix configuration";

  nixConfig = {
    # このflakeの評価・ビルド時に使用するキャッシュ
    extra-substituters = [
      "https://suzuuuuu09.cachix.org"
      "https://nix-community.cachix.org"
      "https://cache.numtide.com" # llm-agents.nix
      "https://cache.nixos-cuda.org" # CUDA
    ];

    extra-trusted-public-keys = [
      "suzuuuuu09.cachix.org-1:+V6hB76qnQ1Ra3Lf9VZsQtszeZ9UyE39QvRHNtfYPXw="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" # llm-agents.nix
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" # CUDA
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Homebrew
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mouse-gesture = {
      url = "github:suzuuuuu09/mouse-gesture";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents.url = "github:numtide/llm-agents.nix";

    openbot = {
      url = "github:openbot-hub/openbot";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvimx = {
      url = "github:myuron/nvimx";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        treefmt-nix.follows = "treefmt-nix";
        agent-skills.follows = "agent-skills";
      };
    };

    # +----------------------------------------------------------+
    # | Agent Skills                                             |
    # +----------------------------------------------------------+
    agent-skills = {
      url = "github:Kyure-A/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs =
    {
      self,
      nix-darwin,
      nixpkgs,
      home-manager,
      nixos-wsl,
      nix-homebrew,
      treefmt-nix,
      ...
    }@inputs:
    let
      # TODO: 将来的にはArch Linuxもサポートする予定
      targetSystem = "aarch64-darwin";
      wslSystem = "x86_64-linux";
      osSystem = "x86_64-linux";
      macUsername = "k25012kk";
      wslUsername = "nixos";
      osUsername = "suzu";
      wslHostName = "suzuWsl";

      systems = [
        targetSystem
        wslSystem
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      perSystem = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          treefmtEval = treefmt-nix.lib.evalModule pkgs ./.config/nix/home/common/programs/treefmt.nix;
        in
        {
          inherit pkgs treefmtEval;
        }
      );

      wslPkgs = perSystem.${wslSystem}.pkgs;

      # ponytail: dependency compatibility shim; remove when nix-darwin uses hostPlatform.
      stdenvCompatibilityOverlay = _final: prev: {
        stdenv = prev.stdenv // {
          isLinux = prev.stdenv.hostPlatform.isLinux;
          isDarwin = prev.stdenv.hostPlatform.isDarwin;
        };
      };

      localOverlays = [
        stdenvCompatibilityOverlay
        (_final: prev: {
          cargo-commitlint =
            (
              if builtins.hasAttr "cargo-commitlint" prev then
                prev."cargo-commitlint"
              else
                prev.callPackage ./.config/nix/overlays/cargo-commitlint.nix { }
            ).overrideAttrs
              (old: {
                nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.pkg-config ];
                buildInputs = (old.buildInputs or [ ]) ++ [ prev.libgit2 ];
              });
          czg = prev.callPackage ./.config/nix/overlays/czg.nix { };
          cxr = prev.callPackage ./.config/nix/overlays/cxr.nix { };
          tern = prev.callPackage ./.config/nix/overlays/tern.nix { };
        })
      ];

      wslHomeImports = [
        ./.config/nix/home/common
        ./.config/nix/home/wsl
      ];

      osHomeImports = [
        ./.config/nix/home/common
        ./.config/nix/home/os
        inputs.plasma-manager.homeModules.plasma-manager
      ];

      homeSharedModules = [
        inputs.sops-nix.homeManagerModules.sops
        inputs.nix-index-database.homeModules.nix-index
        inputs.nvimx.homeModules.nvimx
      ];

      wslHomeConfiguration = home-manager.lib.homeManagerConfiguration {
        pkgs = wslPkgs;

        extraSpecialArgs = {
          inherit inputs;
          username = wslUsername;
        };

        modules = [
          {
            nixpkgs.overlays = localOverlays;
          }
        ]
        ++ wslHomeImports
        ++ homeSharedModules;
      };
    in
    {
      apps = forAllSystems (
        system:
        let
          sourceLockProgram = inputs.agent-skills.lib.agent-skills.mkSourceLockProgram {
            inherit (perSystem.${system}) pkgs;
            manifestsDir = "skills/registry/sources";
            lockFile = "skills/registry/sources.lock.json";
          };
        in
        {
          skills-sources-lock = {
            type = "app";
            meta.description = "Update locked Agent Skill Sources";
            program = "${sourceLockProgram}/bin/skills-sources-lock";
          };
        }
      );

      formatter = forAllSystems (system: perSystem.${system}.treefmtEval.config.build.wrapper);

      checks = forAllSystems (
        system:
        let
          inherit (perSystem.${system}) pkgs treefmtEval;
        in
        {
          formatting = treefmtEval.config.build.check self;

          statix =
            pkgs.runCommand "statix-check"
              {
                nativeBuildInputs = [ pkgs.statix ];
              }
              ''
                # Keep the generated npins importer unchanged.
                statix check --ignore '**/omp/plugins/npins/default.nix' ${self}
                touch "$out"
              '';

          deadnix =
            pkgs.runCommand "deadnix-check"
              {
                nativeBuildInputs = [ pkgs.deadnix ];
              }
              ''
                deadnix \
                  --hidden \
                  --fail \
                  --no-lambda-arg \
                  --no-lambda-pattern-names \
                  ${self}

                touch "$out"
              '';

          shellcheck =
            pkgs.runCommand "shellcheck"
              {
                nativeBuildInputs = [ pkgs.shellcheck ];
              }
              ''
                shellcheck \
                  ${self}/scripts/*.sh \
                  ${self}/.config/aerospace/scripts/*.sh \
                  ${self}/.config/git/hooks/_lfs-hook

                touch "$out"
              '';

          fish-syntax =
            pkgs.runCommand "fish-syntax-check"
              {
                nativeBuildInputs = [ pkgs.fish ];
              }
              ''
                fish -n \
                  ${self}/.config/fish/config.fish \
                  ${self}/.config/fish/config/*.fish \
                  ${self}/.config/fish/conf.d/*.fish \
                  ${self}/.config/fish/functions/*.fish

                touch "$out"
              '';

          ruff =
            pkgs.runCommand "ruff-check"
              {
                nativeBuildInputs = [ pkgs.ruff ];
              }
              ''
                ruff check ${self}/scripts/*.py

                touch "$out"
              '';

          actionlint =
            pkgs.runCommand "actionlint-check"
              {
                nativeBuildInputs = [ pkgs.actionlint ];
              }
              ''
                actionlint -config-file ${self}/.github/actionlint.yaml ${self}/.github/workflows/*.yaml
                touch "$out"
              '';
        }
      );

      devShells = forAllSystems (
        system:
        let
          inherit (perSystem.${system}) pkgs treefmtEval;
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.hk
              treefmtEval.config.build.wrapper
              pkgs.statix
              pkgs.deadnix
              pkgs.shellcheck
              pkgs.fish
              pkgs.ruff
              pkgs.actionlint
            ];
          };
        }
      );

      darwinConfigurations."suzuMac" = nix-darwin.lib.darwinSystem {
        system = targetSystem;

        specialArgs = {
          inherit self inputs;
          username = macUsername;
        };

        modules = [
          ./.config/nix/hosts/mac
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager

          (
            {
              pkgs,
              username,
              ...
            }:
            {
              nixpkgs.overlays = localOverlays;

              # Mac全体で永続的に使用するNixキャッシュ設定
              nix.settings = {
                extra-substituters = [
                  "https://suzuuuuu09.cachix.org"
                  "https://nix-community.cachix.org"
                  "https://cache.numtide.com"
                ];

                extra-trusted-public-keys = [
                  "suzuuuuu09.cachix.org-1:+V6hB76qnQ1Ra3Lf9VZsQtszeZ9UyE39QvRHNtfYPXw="
                  "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
                  "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                ];

                trusted-users = [
                  "root"
                  "@wheel"
                  username
                ];
              };

              # cachix pushなどのコマンドを使用可能にする
              environment.systemPackages = with pkgs; [
                cachix
              ];

              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";

                extraSpecialArgs = {
                  inherit inputs username;
                };

                users.${username} = {
                  imports = [
                    ./.config/nix/home/common
                    ./.config/nix/home/darwin/home.nix
                  ];
                };

                sharedModules = homeSharedModules;
              };
            }
          )
        ];
      };

      homeConfigurations = {
        "${wslUsername}" = wslHomeConfiguration;
        "${wslUsername}@${wslHostName}" = wslHomeConfiguration;
      };

      nixosConfigurations.suzuWsl = nixpkgs.lib.nixosSystem {
        system = wslSystem;

        specialArgs = {
          inherit inputs;
          username = wslUsername;
        };

        modules = [
          nixos-wsl.nixosModules.default
          ./.config/nix/hosts/wsl
          home-manager.nixosModules.home-manager

          (
            {
              pkgs,
              username,
              ...
            }:
            {
              nixpkgs.overlays = localOverlays;

              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;

                extraSpecialArgs = {
                  inherit inputs username;
                };

                users.${username} = {
                  imports = wslHomeImports;
                };

                sharedModules = homeSharedModules;
              };
            }
          )
        ];
      };

      nixosConfigurations.suzu = nixpkgs.lib.nixosSystem {
        system = osSystem;

        specialArgs = {
          inherit self inputs;
          username = osUsername;
        };

        modules = [
          ./.config/nix/hosts/os
          ./.config/nix/hosts/os/programs/onepassword.nix
          home-manager.nixosModules.home-manager

          ({ username, ... }: {
            nixpkgs.overlays = localOverlays;

            nix.settings = {
              extra-substituters = [
                "https://suzuuuuu09.cachix.org"
                "https://nix-community.cachix.org"
                "https://cache.numtide.com"
                "https://cache.nixos-cuda.org"
              ];

              extra-trusted-public-keys = [
                "suzuuuuu09.cachix.org-1:+V6hB76qnQ1Ra3Lf9VZsQtszeZ9UyE39QvRHNtfYPXw="
                "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
                "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
              ];

              trusted-users = [
                "root"
                "@wheel"
                username
              ];
            };

            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";

              extraSpecialArgs = {
                inherit inputs username;
              };

              users.${username} = {
                imports = osHomeImports;
              };

              sharedModules = homeSharedModules;
            };
          })
        ];
      };
    };
}
