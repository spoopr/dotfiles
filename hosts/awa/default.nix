{
  ...
}: {
    imports = [
        ./hardware-configuration.nix
    ];

    system.stateVersion = "24.05";

    networking.hostId = "0ff8d1f3";

    dotfiles = {
        system = {
            auth.users.spoopr.enable = true;

            nix.ld.enable = true;

            network = {
                wpa_supplicant = {
                    options = {
                        wireless = {
                            enable = true;
                            detectInterfaces = true;
                        };

                        wired = {
                            enable = true;
                            detectInterfaces = true;
                        };
                    };
                };

                auth.university.enable = true;
                
                vpn = {
                    openvpn.enable = true;
                    wireguard.enable =true;
                };
            };

            audio.pipewire.enable = true;

            hardware = {
                usb.enable = true;

                keyd.options.capslockToAlt = true;

                fprintd.enable = true;

                bluetooth.enable = true;
            };

            tools = {
                zsh.enable = true;
                ssh.enable = true;
            };

            virtualization = {
                virtualbox.enable = true;
                qemu.enable = true;
            };
        };
    
        user = {
            ly.enable = true;
            niri.enable = true;
            mullvad.enable = true;
            firefox.enable = true;
            proton-pass.enable = true;
            tor.enable = true;
            onlyoffice.enable = true;
            wireshark.enable = true;
            nvim.enable = true;
            claude.enable = true;
        };
    };


    boot = {
        loader.efi.canTouchEfiVariables = true;
        initrd.luks.devices.root.device = "/dev/nvme0n1p2";
    };

    # TLP switches between its AC and battery profiles on its own whenever the
    # charger state changes, so no extra service is needed.
    services.tlp = {
        enable = true;

        settings = {
            # AC gets the PRF (performance) profile and battery gets the BAL
            # (balanced) profile. These are also TLP's defaults.
            TLP_PROFILE_AC = "PRF";
            TLP_PROFILE_BAT = "BAL";

            # Firmware (amd-pmf) power profile. These match the defaults.
            PLATFORM_PROFILE_ON_AC = "performance";
            PLATFORM_PROFILE_ON_BAT = "balanced";

            # TLP's AC default is `balance_performance`, so raise it for full
            # performance when plugged in.
            CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
            CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
            CPU_BOOST_ON_AC = 1;
            CPU_BOOST_ON_BAT = 1;

            # Only the Wi-Fi and NVMe links use ASPM. Turn it off on AC to drop
            # their link wake latency, and keep the firmware default on
            # battery.
            PCIE_ASPM_ON_AC = "performance";

            # The remaining settings turn off battery defaults that would be
            # noticeable.

            # Adaptive backlight management dims the backlight and brightens
            # pixels to make up for it, which shifts colours and crushes
            # contrast in dark or bright scenes. TLP's AC default is already 0,
            # while the kernel's own default on this panel is 2.
            AMDGPU_ABM_LEVEL_ON_BAT = 0;

            # Leave USB power alone on both AC and battery, since TLP has no
            # per-source version of this. Blanket autosuspend makes mice,
            # keyboards and adapters lag or drop after idling. Devices that
            # udev marks as safe still autosuspend.
            USB_AUTOSUSPEND = 0;

            # With power saving on, the MT7922 sleeps between beacons, and
            # incoming packets wait for it, adding latency spikes of tens to
            # hundreds of milliseconds. TLP's AC default is already off.
            WIFI_PWR_ON_BAT = "off";
        };
    };
}

