{
    pkgs,
    dots,
    lib,
    ...
}: let
    inherit (dots.inputs) wrappers;
in {
    environment.systemPackages = {
        inherit pkgs;
        package = pkgs.kanshi;

        # i'm not sure why, but a file like this isn't added to the store unless
        # its in the string
        flags."--config" = "${./config.conf}";
    }
        |> wrappers.lib.wrapPackage
        |> lib.singleton
    ;
}
