{
  description = "Portfolio cluster dev environment (ansible + k8s + docker + vagrant/libvirt)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    # Shared dev environments. Merged into a single shell here because
    # stacking several `use flake` calls in .envrc makes nix-direnv evict
    # each other's cached profiles, forcing a full rebuild (and double
    # reload) on every cd. Run `nix flake update ansible-env k8s-env
    # docker-env` after editing any of them.
    ansible-env.url = "path:/home/alexbn/.config/nix-devenv/ansible";
    k8s-env.url = "path:/home/alexbn/.config/nix-devenv/k8s";
    docker-env.url = "path:/home/alexbn/.config/nix-devenv/docker";
  };

  outputs = { self, nixpkgs, flake-utils, ... }@inputs:
    flake-utils.lib.eachDefaultSystem (system:
      let
        lib = nixpkgs.lib;
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg:
            lib.getName pkg == "vagrant";
        };

        shellOf = f: f.devShells.${system}.default or f.devShell.${system};
        sharedShells = map shellOf [
          inputs.ansible-env
          inputs.k8s-env
          inputs.docker-env
        ];

        vagrantShell = pkgs.mkShell {
          buildInputs = with pkgs; [
            # vagrant from nixpkgs bundles the vagrant-libvirt plugin on Linux,
            # so no `vagrant plugin install` is needed.
            vagrant
            # libvirt client tooling (virsh); the daemon is provided by the
            # NixOS host module (virtualisation.libvirtd.enable).
            libvirt
            qemu
            # S3 tooling for backups and the SeaweedFS copy in the VPS
            # migration runbook (aws s3 ls/cp/sync, jq for JSON output).
            awscli2
            jq
          ];
        };
      in
      {
        devShells.default = (pkgs.mkShell {
          inputsFrom = sharedShells ++ [ vagrantShell ];
        }).overrideAttrs (_: {
          # Run the shared shells' hooks for their exports, but drop their
          # banners; stderr is kept so real errors still show.
          shellHook = ''
            {
              ${lib.concatMapStringsSep "\n" (s: s.shellHook or "") sharedShells}
            } >/dev/null

            # Default to the libvirt provider so `vagrant up` needs no flag.
            export VAGRANT_DEFAULT_PROVIDER=libvirt
            # Talk to the system libvirt daemon, not a per-user session one.
            export LIBVIRT_DEFAULT_URI="qemu:///system"

            echo "portfolio-cluster env: ansible, kubectl/kind/k9s, docker, vagrant (libvirt)"
          '';
        });

        devShell = self.devShells.${system}.default;
      });
}
