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
            pass.enable = true;
            tor.enable = true;
            onlyoffice.enable = true;
            wireshark.enable = true;
            nvim.enable = true;
            claude.enable = true;
        };
    };


    boot = {
        loader.efi.canTouchEfiVariables = true;

        initrd = {
            # this is required for unattended luks unlock
            systemd.enable = true;

            luks.devices = {
                root = {
                    device = "/dev/nvme0n1p2";
                    preLVM = true;
                };
            };
        };
    };
}

