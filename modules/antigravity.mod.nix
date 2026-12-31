{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.antigravity;
  flake.darwinModules.antigravity =
    { lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      homebrew.casks = singleton "antigravity-cli";
    };

  flake.nixosModules.default = self.nixosModules.antigravity;
  flake.nixosModules.antigravity =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.sessionVariables.AGY_CLI_FORCE_FILE_TOKEN_STORAGE = "1";

      environment.systemPackages = singleton pkgs.antigravity-cli;

      nixpkgs.allowedUnfreePackages = singleton "antigravity-cli";

      nixpkgs.overlays = singleton (
        final: prev:
        if prev.stdenv.hostPlatform.system == "x86_64-linux" then
          {
            antigravity-cli = prev.antigravity-cli.overrideAttrs {
              version = "1.6.8";

              src = final.fetchurl {
                url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.8-5104490874011648/linux-x64/cli_linux_x64.tar.gz";
                hash = "sha512-zeKfH4JEasAeexKmmn5CYL2nM7/OtgxEJ1CVOZfojMZfmadnGJXj0CEeSFdvMw6kEJDg79c7e+9LAcX6wXm/Lw==";
              };
            };
          }
        else
          { }
      );
    };
}
