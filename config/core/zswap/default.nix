{
  ...
}: {
    dotfiles.self.forceEnable = true;

    boot = {
        kernel.sysctl = {
            # Swap overflows from the zswap pool to a real disk, so swapping
            # isn't cheaper than dropping file cache. Values above 100 are for
            # zram.
            "vm.swappiness" = 100;
            # Don't read ahead neighbouring pages on each swap-in.
            "vm.page-cluster" = 0;
        };

        initrd.kernelModules = [
            "zstd"
        ];

        kernelParams = [
            "zswap.enabled=1"
            # Better ratio than lz4 for a little more CPU, so the pool holds
            # more before writing back to disk.
            "zswap.compressor=zstd"
            "zswap.max_pool_percent=25"
            # Proactively write cold pages from the pool back to disk.
            "zswap.shrinker_enabled=1"
        ];
    };
}
