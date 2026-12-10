{
  ...
}: {
    dotfiles.self.forceEnable = true;

    services.fwupd.enable = true;

    # fwupd-refresh pulls in `modprobe@sd_mod` well after boot.
    boot.kernelModules = [ "sd_mod" ];
}
