{ inputs, self, ... }:
{
  flake.darwinModules.default = self.darwinModules.cli;
  flake.darwinModules.cli =
    { lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      nixpkgs.allowedUnfreePackages = singleton "7zz";
    };

  flake.nixosModules.default = self.nixosModules.cli;
  flake.nixosModules.cli = {
    nixpkgs.allowedUnfreePackages = [
      "7zz"
      "uasm"
    ];
  };

  flake.homeModules.default = self.homeModules.cli;
  flake.homeModules.cli =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) optionals singleton;

      devenv = inputs.devenv-nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.devenv;
    in
    {
      packages = [
        (pkgs._7zz.override { enableUnfree = true; })
        pkgs.actionlint
        pkgs.awscli2
        pkgs.bun
        pkgs.curl
        devenv
        pkgs.diffutils
        pkgs.fd
        pkgs.ffmpeg
        pkgs.findutils
        pkgs.fzf
        pkgs.gawk
        pkgs.glslang
        pkgs.gnused
        pkgs.gnutar
        pkgs.google-cloud-sdk
        pkgs.gzip
        pkgs.jq
        pkgs.nodejs
        pkgs.openssl
        (if pkgs.stdenv.hostPlatform.isDarwin then pkgs.python312 else pkgs.python3)
        pkgs.shellcheck
        pkgs.uutils-coreutils-noprefix
        pkgs.uv
      ] ++ optionals pkgs.stdenv.hostPlatform.isDarwin (singleton pkgs.xcodegen);
    };
}
