{ self, ... }:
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

  flake.homeModules.default = self.homeModules.cli;
  flake.homeModules.cli =
    { pkgs, ... }:
    {
      packages = [
        (pkgs._7zz.override { enableUnfree = true; })
        pkgs.awscli2
        pkgs.bun
        pkgs.curl
        pkgs.devenv
        pkgs.diffutils
        pkgs.fd
        pkgs.findutils
        pkgs.fzf
        pkgs.gawk
        pkgs.glslang
        pkgs.gnused
        pkgs.gnutar
        pkgs.gzip
        pkgs.jq
        pkgs.nodejs
        pkgs.openssl
        pkgs.python312
        pkgs.uutils-coreutils-noprefix
        pkgs.uv
        pkgs.xcodegen
      ];
    };
}
