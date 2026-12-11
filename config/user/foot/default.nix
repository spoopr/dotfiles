{
  pkgs,
  dots,
  ...
}: let
    inherit (dots.args) colors;

    configuration = builtins.toFile "wroop" (
        ''
            [colors-dark]
            # The UI colors follow nvim's lavndr colorscheme: text on
            # gray, a light blue cursor, selections on blue, and black text
            # on light blue for the active bars.
            foreground=${colors.white.hexNoHash}
            background=${colors.gray.hexNoHash}

            cursor=${colors.black.hexNoHash} ${colors.light_blue.hexNoHash}
            selection-foreground=${colors.white.hexNoHash}
            selection-background=${colors.blue.hexNoHash}
            search-box-match=${colors.black.hexNoHash} ${colors.light_blue.hexNoHash}
            search-box-no-match=${colors.black.hexNoHash} ${colors.red.hexNoHash}
            jump-labels=${colors.black.hexNoHash} ${colors.lavendar.hexNoHash}
            scrollback-indicator=${colors.black.hexNoHash} ${colors.light_blue.hexNoHash}
            urls=${colors.light_blue.hexNoHash}
            flash=${colors.yellow.hexNoHash}

            regular0=${colors.gray.hexNoHash}
            regular1=${colors.red.hexNoHash}
            regular2=${colors.green.hexNoHash}
            regular3=${colors.orange.hexNoHash}
            regular4=${colors.blue.hexNoHash}
            regular5=${colors.purple.hexNoHash}
            regular6=${colors.teal.hexNoHash}
            regular7=${colors.white.hexNoHash}

            bright0=${colors.light_gray.hexNoHash}
            bright1=${colors.red.hexNoHash}
            bright2=${colors.teal.hexNoHash}
            bright3=${colors.yellow.hexNoHash}
            bright4=${colors.light_blue.hexNoHash}
            bright5=${colors.lavendar.hexNoHash}
            bright6=${colors.green.hexNoHash}
            bright7=${colors.white.hexNoHash}
        '' + (builtins.readFile ./foot.ini)
    );

in {
    dotfiles = {
        args.colors.enable = true;

        # nix infinite recurshits itself if you have cyclical enable options 
        # like this.
        #
        # probably my fault though.
        # niri.enable = true;
    };

    environment.systemPackages = [
        (pkgs.symlinkJoin {
            name = "wrappedFoot";
            paths = [ pkgs.foot ];
            buildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
                wrapProgram $out/bin/foot --add-flags "-c ${configuration}"
            '';
        })
    ];
}
