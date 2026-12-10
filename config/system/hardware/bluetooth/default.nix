{
    ...
}: {
    hardware.bluetooth = {
        enable = true;
        powerOnBoot = false;
    };

    # Loaded on demand by bluetoothd or when a device connects, which is
    # usually after the module lock.
    boot.kernelModules = [
        # Kernel crypto API, which bluetoothd uses for pairing.
        "af_alg"
        "algif_hash"
        "algif_skcipher"
        # Network, serial (used by headset profiles), and input devices.
        "bnep"
        "rfcomm"
        "hidp"
        "uhid"
    ];
}
