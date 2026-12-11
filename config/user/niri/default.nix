{
    lib,
    pkgs,
    dots,
    ...
}: let
    # Each lavndr color as a bare variable for `injectVars`, like `${lavendar}`.
    colors = builtins.mapAttrs (_: color: color.hex) dots.args.colors;

    # Read `file` and swap each `${name}` in it for `vars.name`. Packages,
    # paths and flake inputs become store paths, and numbers become strings.
    # As in Nix, `''${` escapes to a literal `${`, for shell expansions inside
    # spawns. Shell forms that aren't bare names, like `${#array}`, are left
    # alone.
    injectVars = vars: file: let
        raw = builtins.readFile file;
        names = builtins.attrNames vars;

        placeholder = name: "\${${name}}";
        toValue = value: if (builtins.isInt value || builtins.isFloat value)
            then toString value
            else "${value}";

        # Any bare `${name}` that isn't escaped or set is a mistake.
        unset = raw
            |> builtins.replaceStrings [ "''\${" ] [ "" ]
            |> builtins.split "\\$\\{([A-Za-z_][A-Za-z0-9_'-]*)}"
            |> builtins.filter builtins.isList
            |> map builtins.head
            |> lib.unique
            |> builtins.filter (name: !(vars ? ${name}));
    in if unset != []
        then throw ("${toString file} uses unset variables: "
            + (unset
                |> map placeholder
                |> builtins.concatStringsSep ", "
            ) + ".")
        else builtins.replaceStrings
            ([ "''\${" ] ++ map placeholder names)
            ([ "\${" ] ++ map (name: toValue vars.${name}) names)
            raw;

    # Validate at build time, so a broken config fails the rebuild rather
    # than the login.
    niriConfig = pkgs.writeTextFile {
        name = "config.kdl";
        text = injectVars
            ({
                inherit (dots.inputs) niri_tweaks;
                python = pkgs.python3;
            } // colors)
            ./config.kdl;
        checkPhase = ''
            HOME="$TMPDIR" ${lib.getExe pkgs.niri} validate --config "$target"
        '';
    };

    niriWrapped = pkgs.symlinkJoin {
        name = "niriWrapped";
        paths = [ pkgs.niri ];
        buildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
            wrapProgram $out/bin/niri-session \
                --set "NIRI_CONFIG" "${niriConfig}"
        '';

        passthru = pkgs.niri.passthru;
    };
in {
    dotfiles = {
        args.colors.enable = true;

        user = {
            foot.enable = true;
            swaylock.enable = true;
            playerctl.enable = true;
        };

        system = {
            display = {
                brightnessctl.enable = true;
                kanshi.enable = true;
            };

            tools.zsh.enable = true;
        };
    };

    environment.systemPackages = [
        niriWrapped
        pkgs.xwayland-satellite
    ] ++ (with pkgs; [
        jq
    ]);

    xdg.portal = {
        enable = true;
        extraPortals = with pkgs; [
            xdg-desktop-portal-gtk
            xdg-desktop-portal-gnome
        ];
        configPackages = [ niriWrapped ];
    };

    security = {
        polkit.enable = true;
    };

    programs = {
        dconf.enable = true;
    };

    services.displayManager.sessionPackages = [
        niriWrapped
    ];
}
