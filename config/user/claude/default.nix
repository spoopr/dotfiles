{
    pkgs,
    lib,
    dots,
    ...
}: let
    inherit (dots.inputs) wrappers;

    # Runtime state (credentials, history, transcripts, plugins, jobs) is
    # private and lives here. `memory/` inside it is its own private repo.
    stateDir = "/var/lib/claude-code";

    # The public repo holds only configuration, linked into the state dir.
    configRepo = "/nix/persist/repos/claude";
    configFiles = [
        "settings.json"
        "keybindings.json"
        "CLAUDE.md"
        "skills"
        "themes"
    ];
in {
    dotfiles = {
        system.nix.unfree.enable = true;

        # Impermanence applies these only when it creates the persisted source
        # directory, so changing them needs a manual chown/chmod of
        # /nix/persist${stateDir}.
        core.impermanence.options.paths = [
            {
                directory = stateDir;
                user = "spoopr";
                group = "claude";
                mode = "770";
            }
        ];
    };

    users.groups.claude.members = [
        "spoopr"
    ];

    # Tmpfiles applies ownership to the symlinks themselves (mode is ignored).
    systemd.tmpfiles.rules = configFiles
        |> map (file: "L+ ${stateDir}/${file} - spoopr claude - ${configRepo}/${file}")
    ;

    environment.systemPackages = {
        inherit pkgs;
        package = pkgs.claude-code;

        env = {
            CLAUDE_CONFIG_DIR = stateDir;
        };
    }
        |> wrappers.lib.wrapPackage
        |> lib.singleton
    ;

    # Without this, memory defaults to `${stateDir}/projects/<cwd>/memory/`,
    # one directory per working directory. Memories then don't carry across
    # projects, and they're scattered inside the state dir instead of living in
    # a single private repo.
    environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
        autoMemoryDirectory = "${stateDir}/memory";
    };
}
