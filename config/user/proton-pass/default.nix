{
    pkgs,
    ...
}: {
    environment.systemPackages = with pkgs; [
        proton-pass
    ];

    dotfiles.core.impermanence.options.userPaths = [
        ".config/'Proton Pass'"
    ];
}
