{
  perSystem =
    { pkgs, ... }:
    {
      packages.microfetch = pkgs.microfetch.overrideAttrs (previous: {
        preBuild = /* bash */ ''
          ${previous.preBuild or ""}
          g=$'\e[32m' y=$'\e[33m' o=$'\e[38;5;208m' r=$'\e[31m' p=$'\e[35m' b=$'\e[34m'
          export MICROFETCH_LOGO="''${g}             ▄▄       
          ''${g}           ▄██▀       
          ''${g}    ▄▄▄▄   ▀  ▄▄▄▄    
          ''${g}  ▄████████████████▄  
          ''${y} ████████████████▀    
          ''${o}████████████████      
          ''${r}████████████████      
          ''${r} ████████████████▄    
          ''${p}  ██████████████████  
          ''${b}   ████████████████   
          ''${b}     ▀▀▀▀▀  ▀▀▀▀▀     "
        '';
      });
    };
}
