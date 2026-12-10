{
    pkgs,
    ...
}: {
    environment.systemPackages = with pkgs; [
        proton-pass
    ];

    dotfiles.core.impermanence.options.userPaths = [
        {
            directory = ".config/Proton Pass";
            mode = "0700";
        }

    ];
}
