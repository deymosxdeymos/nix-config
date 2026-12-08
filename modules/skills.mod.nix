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
      inherit (lib.attrsets) filterAttrs mapAttrs' nameValuePair;
      inherit (lib.filesystem) readDir;

      kitSkills = {
        swarm = "3ea508e555674a988757d1b740bb6169f5a541770c1cf861200fe1661cefbd8b";
        api-design = "f49476638fb28083d0293f3629ad5fab0f9dfeb6c437a9dcca705f17914d95f2";
        simplify = "61c4d63e56a2b0c8436596e5e19e8d3df29209325e77cde5166c9e038ac7e6da";
        first-principles = "70e93d1b0ed75ee3d1b00701b311cb272b551ce2b069582540f5407ad55d1d2e";
        decisions = "9779ad8a145275c96c6e826969bddae3c02979d7e4b17160571884174d6cdce4";
        catch-up = "00c31990e6a7cb0c394dee8318a58fee6b51291517415cde4275cb21c8c79dc9";
        pr-brief = "866eb70743a1b072ee07a809f07c847aaf4c25ede77f7f5d98ab59fd3739fdc8";
      };

      mkKitSkill =
        slug: sha256:
        let
          skillFile = pkgs.fetchurl {
            name = "${slug}-SKILL.md";
            url = "https://skills.kitlangton.com/skills/${slug}/SKILL.md";
            inherit sha256;
          };
        in
        pkgs.runCommandLocal "kit-skill-${slug}" { } ''
          mkdir -p "$out"
          cp ${skillFile} "$out/SKILL.md"
        '';
    in
    {
      files =
        (
          readDir "${inputs.tstack}/skills"
          |> filterAttrs (name: type: type == "directory" && name != "catch-up")
          |> mapAttrs' (
            name: _:
            nameValuePair ".agents/skills/${name}" {
              source = "${inputs.tstack}/skills/${name}";
            }
          )
        )
        // (
          kitSkills
          |> mapAttrs' (
            slug: sha256:
            nameValuePair ".agents/skills/${slug}" {
              source = mkKitSkill slug sha256;
            }
          )
        )
        // {
          ".agents/skills/jj-stack".source = "${config.directory}/Developer/skills/jj-stack";
          ".agents/skills/gamgen-boat".source = "${config.directory}/Developer/skills/gamgen-boat";
          ".agents/skills/council".source = "${config.directory}/Developer/skills/council";
        };
    };
}
