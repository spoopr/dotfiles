{
  ...
}: {
    boot.kernelModules = [
        # usb support
        "usbhid"
        # usb ethernet modules
        "usbnet"
        "cdc_ether"
        "cdc_mbim"
        "cdc_wdm"
        "cdc_ncm"
        # Realtek USB ethernet adapters.
        "r8152"
        "r8153_ecm"
        # USB drives, which are usually plugged in after the module lock.
        "usb_storage"
        "uas"
        "sd_mod"
        "exfat"
    ];
}
