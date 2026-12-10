{
    pkgs,
    ...
}: {
    programs.wireshark = {
        enable = true;
        # nixpkgs config defaults to wireshark-cli
        package = pkgs.wireshark;
    };

    # Allows capturing USB traffic.
    boot.kernelModules = [ "usbmon" ];

    users.users.spoopr.extraGroups = [
        "wireshark"
    ];
}
