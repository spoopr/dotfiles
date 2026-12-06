{
  pkgs,
  ...
}: let
    termfilechooser = pkgs.xdg-desktop-portal-termfilechooser;

    # Yazi's own desktop entry sets `Terminal=true`, which leaves picking a
    # terminal up to whatever launches it. Open it in foot explicitly instead.
    yaziDesktop = pkgs.makeDesktopItem {
        name = "yazi-foot";
        desktopName = "Yazi";
        comment = "Terminal file manager";
        icon = "yazi";
        exec = "foot --app-id=yazi yazi %f";
        mimeTypes = [ "inode/directory" ];
        categories = [ "System" "FileManager" ];
    };
in {
    dotfiles = {
        user = {
            niri.enable = true;
            foot.enable = true;
        };
    };

    environment.systemPackages = [
        pkgs.yazi
        yaziDesktop
    ];

    # Make yazi the default file manager.
    xdg.mime.defaultApplications = {
        "inode/directory" = "yazi-foot.desktop";
    };

    xdg.portal = {
        extraPortals = [ termfilechooser ];

        # This replaces niri's bundled `niri-portals.conf` outright, so its
        # entries are repeated here with the file chooser swapped for
        # termfilechooser.
        config.niri = {
            default = [ "gnome" "gtk" ];
            "org.freedesktop.impl.portal.Access" = [ "gtk" ];
            "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
            "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
            "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
        };
    };

    # Install the config system-wide, since home is impermanent.
    environment.etc."xdg/xdg-desktop-portal-termfilechooser/config".text = ''
        [filechooser]
        cmd=${termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
        default_dir=$HOME
        env=TERMCMD=foot --app-id=termfilechooser
        open_mode=suggested
        save_mode=suggested
    '';
}
