{
  lib,
  pkgs,
  ...
}: let
    # Modules that are never needed on these machines. Names missing from the
    # running kernel are harmless.
    blacklist = [
        # Obscure or unmaintained network protocols.
        "sctp"
        "rds"
        "tipc"
        "n_hdlc"
        "ax25"
        "netrom"
        "x25"
        "rose"
        "appletalk"
        "psnap"
        "can"
        "atm"

        # Rarely used filesystems, and the in-kernel SMB server.
        "cramfs"
        "freevxfs"
        "jffs2"
        "hfs"
        "hfsplus"
        "gfs2"
        "ksmbd"

        # FireWire allows DMA from external devices.
        "firewire_core"
        "firewire_ohci"
        "firewire_sbp2"

        # Legacy hardware.
        "floppy"
        "pcspkr"
        "snd_pcsp"
    ];
in {
    dotfiles.self.forceEnable = true;

    security = {
        protectKernelImage = true;
        # Modules needed after boot must be preloaded through
        # `boot.kernelModules`, in the config for the feature that needs them.
        lockKernelModules = true;
        forcePageTableIsolation = true;
    };

    boot = {
        kernelParams = [
            # self explanatory. also works to erase memory on shutdown
            "init_on_free=1"
        ];

        # A plain blacklist only stops autoloading by alias. The `install`
        # lines also make explicit loads, and loads as a dependency, fail.
        blacklistedKernelModules = blacklist;
        extraModprobeConfig = blacklist
            |> map (x: "install ${x} ${lib.getExe' pkgs.coreutils "false"}")
            |> lib.concatLines;
    };
}
