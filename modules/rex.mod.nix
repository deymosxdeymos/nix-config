{ self, ... }:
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

  flake.homeModules.default = self.homeModules.rex;
  flake.homeModules.rex = {
    xdg.config.files."rex/init.lua".text = /* lua */ ''
      for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
        local shifted = "shift+" .. key

        rex.bind("cmd+w>" .. key, "pane.focus", { direction = direction })
        rex.bind("cmd+w>ctrl+" .. key, "pane.focus", { direction = direction })
        rex.bind("cmd+w>" .. shifted, "pane.move", { direction = direction })

        rex.bind("resize/" .. key, "pane.resize", { direction = direction })
        rex.bind("resize/" .. shifted, "pane.resize", { direction = direction, amount = 15 })
      end

      rex.bind("cmd+w>w", "pane.focus_next")
      rex.bind("cmd+w>ctrl+w", "pane.focus_next")
      rex.bind("cmd+w>shift+w", "pane.focus_previous")
      rex.bind("cmd+w>p", "pane.focus_previous")

      rex.bind("cmd+w>s", "pane.split.down")
      rex.bind("cmd+w>ctrl+s", "pane.split.down")
      rex.bind("cmd+w>v", "pane.split.right")
      rex.bind("cmd+w>ctrl+v", "pane.split.right")
      rex.bind("cmd+w>n", "pane.split.auto")

      rex.bind("cmd+w>q", "pane.close")
      rex.bind("cmd+w>ctrl+q", "pane.close")
      rex.bind("cmd+w>c", "pane.close")
      rex.bind("cmd+w>o", "pane.zoom")
      rex.bind("cmd+w>ctrl+o", "pane.zoom")
      rex.bind("cmd+w>shift+o", "pane.close_others")
      rex.bind("cmd+w>=", "pane.balance")
      rex.bind("cmd+w>shift+t", "pane.move_to_new_tab")

      rex.bind("cmd+w>g>t", "client.tab.next")
      rex.bind("cmd+w>g>shift+t", "client.tab.previous")

      rex.bind("cmd+w>r", "client.mode.enter", { name = "resize" })
      rex.bind("resize/=", "pane.balance")
      rex.bind("resize/enter", "client.mode.exit")
      rex.bind("resize/q", "client.mode.exit")
    '';
  };
}
