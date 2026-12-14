{
  config,
  inputs,
  lib,
  pkgs,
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

        initrd.luks.devices.root = {
            device = "/dev/nvme0n1p2";

            # Encrypt and decrypt in the I/O path instead of handing each
            # request to dm-crypt's workqueues, which lowers latency and raises
            # throughput on a fast NVMe drive. The encryption is unchanged.
            bypassWorkqueues = true;

            # Let TRIM reach the SSD, so the weekly `fstrim` actually frees
            # blocks on `/nix` and the drive keeps its write speed. Without
            # this, dm-crypt drops discards and `fstrim` skips `/nix` silently.
            # This reveals which encrypted blocks are in use, but not their
            # contents.
            allowDiscards = true;
        };
    };

    # Skip the access-time write on every read.
    fileSystems."/nix".options = [ "noatime" ];

    # Turn off NVMe APST on AC, so the drive never pays the wake-up latency of
    # its idle power states, and restore the default 100 ms limit on battery.
    # The driver reconfigures APST whenever this value changes. With no
    # `ACTION` filter, these also run on the charger's "add" event at boot.
    # TLP doesn't manage APST, and the `nvme_core.default_ps_max_latency_us`
    # kernel parameter would apply on battery too.
    services.udev.extraRules = let
        tolerance = "/sys/class/nvme/nvme0/power/pm_qos_latency_tolerance_us";
        set = value:
            ''RUN+="${pkgs.runtimeShell} -c 'echo ${value} > ${tolerance}'"'';
    in ''
        SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", ${set "0"}
        SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", ${set "100000"}
    '';

    # Back the `/tmp` tmpfs, where Nix builds run, with 2 MiB pages. Global
    # transparent huge pages stay at `madvise`, so browsers running untrusted
    # JavaScript don't get 2 MiB pages, which would ease cache side channels
    # and Rowhammer.
    boot.tmp.tmpfsHugeMemoryPages = "within_size";

    boot.kernel.sysctl = {
        # Keep file name and inode caches longer, which helps Nix store
        # traversal.
        "vm.vfs_cache_pressure" = 50;

        # Start background reclaim earlier (1.25% of RAM between watermarks
        # instead of 0.1%), so allocations rarely stall reclaiming memory
        # themselves.
        "vm.watermark_scale_factor" = 125;

        # BBR models the bottleneck's bandwidth and round-trip time instead of
        # backing off on every loss, which suits Wi-Fi and long paths. The
        # sender picks the algorithm, so this speeds up uploads. It paces
        # internally over the existing `fq_codel`, so `sch_fq` isn't loaded:
        # with unprivileged user namespaces, any user could reach its code.
        "net.ipv4.tcp_congestion_control" = "bbr";

        # Let UDP and QUIC sockets, and apps that size their own buffers, use
        # up to 16 MiB.
        "net.core.rmem_max" = 16777216;
        "net.core.wmem_max" = 16777216;

        # Raise the TCP send window limit from 4 MiB to 32 MiB, matching the
        # receive side, so a single upload isn't capped at about 335 Mbps on a
        # 100 ms path.
        "net.ipv4.tcp_wmem" = "4096 16384 33554432";

        # Find a working packet size when a path silently drops large packets,
        # such as behind WireGuard when ICMP is filtered.
        "net.ipv4.tcp_mtu_probing" = 1;

        # Keep a connection's learned window across idle gaps, instead of
        # ramping up from scratch after every pause.
        "net.ipv4.tcp_slow_start_after_idle" = 0;
    };

    # Run Nix builds as batch work, so they yield to interactive tasks under
    # load but keep full throughput when nothing else needs the CPU.
    nix.daemonCPUSchedPolicy = "batch";

    # Module loading is locked after boot, so preload BBR, and the EC character
    # device that fw-fanctrl drives the fan through (`/dev/cros_ec`).
    boot.kernelModules = [ "tcp_bbr" "cros_ec_chardev" ];

    # Use the US regulatory domain instead of the world default, which opens
    # the MT7922's 6 GHz band and all 5 GHz channels at full power. 6 GHz also
    # requires WPA3 with protected management frames.
    hardware.wirelessRegulatoryDatabase = true;
    boot.extraModprobeConfig = ''
        options cfg80211 ieee80211_regdom=US
    '';
    dotfiles.system.network.wpa_supplicant.options.wireless.configFiles = [
        (pkgs.writeText "wpa_supplicant-country.conf" ''
            country=US
        '')
    ];

    systemd = {
        # Never evict pages used in the last second. Under real exhaustion,
        # the kernel then kills a process instead of thrashing.
        tmpfiles.rules = [
            "w /sys/kernel/mm/lru_gen/min_ttl_ms - - - - 1000"
        ];

        # Let oomd kill a runaway system service, in practice a Nix build,
        # from memory pressure before the desktop freezes. The root and user
        # slices stay off: every app niri launches runs inside `niri.service`,
        # so oomd would kill the whole session.
        oomd.enableSystemSlice = true;

        # Never let oomd or the kernel OOM killer stop execve auditing.
        services.auditd.serviceConfig = {
            ManagedOOMPreference = "omit";
            OOMScoreAdjust = -1000;
        };
    };

    # Trim the whole swap area at boot, and freed pages as they're released.
    # Swap gets a new random key every boot, so its old contents are dead
    # anyway. This restates the entry from `hardware-configuration.nix`, since
    # `swapDevices` is a list.
    swapDevices = lib.mkForce [
        {
            device = "/dev/mapper/main-swap";
            discardPolicy = "both";
            randomEncryption = {
                enable = true;
                allowDiscards = true;
            };
        }
    ];

    # Replace the EC's fixed fan curve with fw-fanctrl. The EC's hwmon device
    # only reports fan speed, with no PWM file, so fan tools built on hwmon
    # can't drive it. fw-fanctrl sets the duty through `framework-tool` and
    # `/dev/cros_ec`, and hands control back to the EC when it stops or the
    # laptop suspends. Every built-in strategy stays available at runtime, for
    # example `fw-fanctrl use deaf`, and `fw-fanctrl reset` goes back.
    hardware.fw-fanctrl = {
        enable = true;

        # Build from the local checkout in `repos/fw-fanctrl`, which is
        # patched to limit how fast the fan speed can change. The module calls
        # `.override { framework-tool = …; }` on this, which
        # `overridePythonAttrs` drops, so `callPackage` restores it.
        package = pkgs.callPackage
            ({ framework-tool }:
                (pkgs.fw-fanctrl.override { inherit framework-tool; })
                    .overridePythonAttrs { src = inputs.fw-fanctrl; })
            { };

        settings = {
            # On AC, hold 15% up to 40 °C, then ramp to 30% at 60 °C, 80% at
            # 75 °C and 100% at 85 °C. Temperatures are averaged over 15 s, so
            # the fan answers load quickly.
            defaultStrategy = "agile";

            # On battery, keep the fan off up to 45 °C, then ramp to 25% at
            # 65 °C, 50% at 75 °C and 100% at 85 °C, averaged over 40 s.
            strategyOnDischarging = "laziest";

            # Update the target every second and let the patched `rateLimit`
            # move the fan at most 5% per second toward it, so speed changes
            # glide instead of jumping (15% to 100% takes about 17 s). The
            # module merges these over the package's strategies with jq, which
            # replaces arrays and would pick up the submodule's empty
            # `speedCurve`, so every built-in strategy is restated with only
            # these two fields changed.
            strategies = lib.mapAttrs
                (_: strategy: strategy // {
                    fanSpeedUpdateFrequency = 1;
                    rateLimit = 5;
                })
                (lib.importJSON
                    "${config.hardware.fw-fanctrl.package}/share/fw-fanctrl/config.json"
                ).strategies;
        };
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

