{ inputs, self, ... }:
{
  flake.darwinModules.default = self.darwinModules.opencode;
  flake.darwinModules.opencode =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.strings) replaceStrings;
    in
    {
      launchd.user.agents.opencode-serve.serviceConfig = {
        EnvironmentVariables.PATH =
          replaceStrings (singleton "$USER") (singleton config.system.primaryUser)
            config.environment.systemPath;
        ProgramArguments = [
          (getExe pkgs.opencode)
          "serve"
          "--service"
        ];
        RunAtLoad = true;
      };
    };

  flake.homeModules.default = self.homeModules.opencode;
  flake.homeModules.opencode =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.attrsets) optionalAttrs;
      inherit (lib.generators) toJSON;
      inherit (lib.lists) singleton;

      isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
      ghidra = inputs.ghidra-nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.ghidra;
    in
    {
      packages = singleton pkgs.opencode;

      xdg.config.files."opencode/cli.json".generator = toJSON { };
      xdg.config.files."opencode/cli.json".value = {
        "$schema" = "https://opencode.ai/v2/cli.json";
        animations = true;
        session = {
          scrollbar = false;
          sidebar = "hide";
        };
        tabs = {
          indicators = "status";
          mode = "off";
        };
        terminal.title = true;
        theme.name = "system";
      };

      xdg.config.files."opencode/opencode.json".generator = toJSON { };
      xdg.config.files."opencode/opencode.json".value = {
        agents.explore.model = "opencode/deepseek-v4.1-flash-free#low";
        experimental.home_memory = false;
        mcp.servers = {
          executor = {
            type = "remote";
            url = "https://mcp.executor.sh/mcp";
          };
        }
        // optionalAttrs isDarwin {
          browse = {
            command = [
              "${config.directory}/.local/bin/browse"
              "mcp"
            ];
            environment.OPENCODE_BROWSER_RUNTIME = "auto-update";
            type = "local";
          };
          rea = {
            command = [
              "npx"
              "--yes"
              "rea-agents@6.8.0"
              "mcp"
            ];
            environment = {
              DEVELOPER_DIR = "/Applications/Xcode.app/Contents/Developer";
              GHIDRA_INSTALL_DIR = "${ghidra}/lib/ghidra";
              HOPPER_LAUNCHER_PATH = "${config.directory}/Applications/Hopper Disassembler.app/Contents/MacOS/hopper";
              JAVA_HOME = "${pkgs.zulu21}";
              REA_DARWIN_SWIFTC_PATH = "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc";
              SDKROOT = "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk";
            };
            type = "local";
          };
        };
      };
    };
}
