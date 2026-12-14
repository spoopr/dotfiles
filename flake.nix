{
    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";

        nix-index-database.url = "github:nix-community/nix-index-database";

        secrets.url = "/nix/persist/repos/secrets";
        colors.url = "github:spoopr/lavndr";
        homebrew.url = "github:spoopr/homebrew";

        impermanence.url = "github:nix-community/impermanence";

        import-tree.url = "github:vic/import-tree";
        flake-parts.url = "github:hercules-ci/flake-parts";

        nixvirt.url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*.tar.gz";

        wrappers.url = "github:lassulus/wrappers";

        disko.url = "github:nix-community/disko";

        niri_tweaks = {
            url = "github:heyoeyo/niri_tweaks";
            flake = false;
        };

        # A local fw-fanctrl checkout with a patch on top. `path:` takes the
        # working tree as it is, uncommitted changes included, so run
        # `nix flake update fw-fanctrl` after editing it.
        fw-fanctrl = {
            url = "github:spoopr/fw-fanctrl/limit-fan-rate-change";
            flake = false;
        };
    };

    outputs = {
        flake-parts,
        ...
    } @ inputs: flake-parts.lib.mkFlake
        { inherit inputs; }
        {
            systems = [
                "x86_64-linux"
            ];

            imports = [
                ./hosts
                ./config
                ./tools
            ];
        };

}
