{ self, inputs, ... }:
{
  flake.homeModules.default = self.homeModules.skills;
  flake.homeModules.skills =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.attrsets)
        listToAttrs
        mapAttrs'
        mapAttrsToList
        nameValuePair
        ;
      inherit (lib.lists) singleton;
      inherit (lib.strings) concatStringsSep toJSON;

      kitSkills = {
        swarm = {
          sha256 = "3ea508e555674a988757d1b740bb6169f5a541770c1cf861200fe1661cefbd8b";
        };
        api-design = {
          sha256 = "f49476638fb28083d0293f3629ad5fab0f9dfeb6c437a9dcca705f17914d95f2";
        };
        simplify = {
          sha256 = "61c4d63e56a2b0c8436596e5e19e8d3df29209325e77cde5166c9e038ac7e6da";
        };
        first-principles = {
          sha256 = "70e93d1b0ed75ee3d1b00701b311cb272b551ce2b069582540f5407ad55d1d2e";
        };
        decisions = {
          sha256 = "9779ad8a145275c96c6e826969bddae3c02979d7e4b17160571884174d6cdce4";
        };
        catch-up = {
          sha256 = "00c31990e6a7cb0c394dee8318a58fee6b51291517415cde4275cb21c8c79dc9";
        };
        pr-brief = {
          sha256 = "866eb70743a1b072ee07a809f07c847aaf4c25ede77f7f5d98ab59fd3739fdc8";
        };
        effect = {
          sha256 = "555dc33c927ebb461cc59014ab7e520c1df955e779db4a84a10cc810f0ee200b";
          files = {
            "CACHING.md" = "abd4d7d2dbfb641a055cb59af07105974305b2a6ad47b48202349da528caa5a5";
            "CONFIG.md" = "da0ef989d7fa1df5e788f3944c9a2e3348d9c61ee239b3707cee6e953163386e";
            "HTTP_CLIENTS.md" = "7ddb7a487176f829d234ff34ab0b352ed67a647a8d1e92350b2ffe7511ee8b40";
            "LINT.md" = "d5aec86745cfb45893df4413490af0332fc7bbfbd7800b7edd5d5ec730bbc8b6";
            "SCHEDULING.md" = "2131f47b73183e20dc4f265a14aae4e145c6c4e9fd5aca3646946563dd8f79be";
            "SCHEMA.md" = "1e27abb9a0c2c124963669c8888500da465f766d95db45ed3e2cd286193f4209";
            "SERVICES_LAYERS.md" = "051a26322bf20f16e8b56dcad15aed35c9d98ac92c83ae130fbef792dfd74e1f";
            "STREAMS.md" = "67a525f5bc95bc409f260246d4e66297c9069c041e4fc9b58e6b56e8c6939525";
            "TESTING.md" = "0682ee60743d8f69f915bdab947e4b543050d770d006904722cb3a5fcb8194df";
          };
        };
      };

      mkKitSkill =
        slug:
        {
          sha256,
          files ? { },
        }:
        let
          fetchSkillFile =
            name: hash:
            pkgs.fetchurl {
              name = "${slug}-${name}";
              url = "https://skills.kitlangton.com/skills/${slug}/${name}";
              sha256 = hash;
            };
          allFiles = { "SKILL.md" = sha256; } // files;
          copyCommands =
            allFiles
            |> mapAttrsToList (name: hash: ''cp ${fetchSkillFile name hash} "$out/${name}"'')
            |> concatStringsSep "\n";
        in
        pkgs.runCommandLocal "kit-skill-${slug}" { } /* bash */ ''
          mkdir --parents "$out"
          ${copyCommands}
        '';
    in
    {
      files =
        (
          [
            "full-send"
            "sol-loop"
          ]
          |> map (
            name:
            nameValuePair ".agents/skills/${name}" {
              source = "${inputs.tstack}/skills/${name}";
            }
          )
          |> listToAttrs
        )
        // (
          kitSkills
          |> mapAttrs' (
            slug: skill:
            nameValuePair ".agents/skills/${slug}" {
              source = mkKitSkill slug skill;
            }
          )
        )
        // {
          ".agents/skills/baku".source = "${self.packages.${pkgs.stdenv.hostPlatform.system}.baku}/skills/baku";
          ".agents/skills/gamgen-boat".source = "${config.directory}/Developer/skills/gamgen-boat";
          ".gemini/config/skills.json".text = toJSON {
            entries = singleton {
              path = "${config.directory}/.agents/skills";
            };
          };
        };
    };
}
