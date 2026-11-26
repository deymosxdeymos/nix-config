{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules."1password";
  flake.darwinModules."1password" =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.lists) singleton;
    in
    {
      homebrew.casks = singleton "1password";

      nixpkgs.allowedUnfreePackages = singleton "1password-cli";

      programs._1password.enable = true;

      environment.systemPackages =
        singleton
        <| pkgs.linkFarm "op" {
          "bin/op" = "/usr/local/bin/${config.programs._1password.package.meta.mainProgram}";
        };
    };
}
