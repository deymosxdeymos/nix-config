{ inputs, self, ... }:
{
  flake.darwinModules.default = self.darwinModules.rex;
  flake.darwinModules.rex = {
    environment.interactiveShellInit = /* bash */ ''
      if [ -n "$REX_BIN_DIR" ]; then
        export PATH="$REX_BIN_DIR:$PATH"
      fi
    '';

    programs.fish.interactiveShellInit = /* fish */ ''
      if set -q REX_BIN_DIR
          fish_add_path --path --prepend --move $REX_BIN_DIR
      end
    '';
  };

  flake.nixosModules.default = self.nixosModules.rex;
  flake.nixosModules.rex =
    { lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      imports = singleton inputs.rex.nixosModules.default;

      services.rex.enable = true;
    };

  flake.homeModules.default = self.homeModules.rex;
  flake.homeModules.rex = {
    xdg.config.files."rex/init.lua".text = /* lua */ ''
      for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
        local shifted = "shift+" .. key

        rex.bind("ctrl+a>" .. key, "pane.focus", { direction = direction })
        rex.bind("ctrl+a>ctrl+" .. key, "pane.focus", { direction = direction })
        rex.bind("ctrl+a>" .. shifted, "pane.move", { direction = direction })

        rex.bind("resize/" .. key, "pane.resize", { direction = direction })
        rex.bind("resize/" .. shifted, "pane.resize", { direction = direction, amount = 15 })
      end

      rex.bind("ctrl+a>w", "pane.focus_next")
      rex.bind("ctrl+a>ctrl+w", "pane.focus_next")
      rex.bind("ctrl+a>shift+w", "pane.focus_previous")
      rex.bind("ctrl+a>p", "pane.focus_previous")

      rex.bind("ctrl+a>s", "pane.split.down")
      rex.bind("ctrl+a>ctrl+s", "pane.split.down")
      rex.bind("ctrl+a>v", "pane.split.right")
      rex.bind("ctrl+a>ctrl+v", "pane.split.right")
      rex.bind("ctrl+a>n", "pane.split.auto")

      rex.bind("ctrl+a>q", "pane.close")
      rex.bind("ctrl+a>ctrl+q", "pane.close")
      rex.bind("ctrl+a>c", "pane.close")
      rex.bind("ctrl+a>o", "pane.zoom")
      rex.bind("ctrl+a>ctrl+o", "pane.zoom")
      rex.bind("ctrl+a>shift+o", "pane.close_others")
      rex.bind("ctrl+a>=", "pane.balance")
      rex.bind("ctrl+a>shift+t", "pane.move_to_new_tab")

      rex.bind("ctrl+a>g>t", "client.tab.next")
      rex.bind("ctrl+a>g>shift+t", "client.tab.previous")

      rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

      rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })
      rex.bind("resize/=", "pane.balance")
      rex.bind("resize/enter", "client.mode.exit")
      rex.bind("resize/q", "client.mode.exit")
    '';
  };
}
