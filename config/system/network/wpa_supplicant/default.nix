# cause the nixpkgs one sucks for ethernet support. also, its setup such that
# each interface gets its own `wpa_supplicant` instance which messes with
# `wpa_cli`; this generates one instance for all interfaces
#
# okay but to be fair i did rip a lot of code from it, im lazy, so
# [credit](https://github.com/NixOS/nixpkgs/blob/c27cdad491a991b11ed731760aa2ef8db0cb0410/nixos/modules/services/networking/wpa_supplicant.nix)
{
    config,
    cfg,
    lib,
    pkgs,
    ...
}: {
    dotfiles.self = {
        forceEnable = cfg.options.wired.enable
            || cfg.options.wireless.enable;

        options = let
            configFilesOption = lib.mkOption {
                type = with lib.types; listOf path;
                default = [];
            };
            

            interfaceGroup = name: drivers: {
                enable = lib.mkEnableOption "wpa_supplicant.${name}";

                # config global to intreface group
                configFiles = configFilesOption;

                # interfaces will be automatically scanned later (if enabled), just
                # in case you want to preset some
                interfaces = lib.mkOption {
                    type = with lib.types; {
                        configFiles = configFilesOption;
                        drivers = lib.mkOption {
                            type = listOf str;
                            default = drivers;
                        };
                    }
                        |> lib.attrsets.setAttrByPath [ "options" ]
                        |> submodule
                        |> attrsOf;

                    default = {};
                };

                detectInterfaces = lib.mkEnableOption "wpa_supplicant.${name}.detectInterfaces";
            };
        in {
            # global config
            configFiles = configFilesOption;

            wired = interfaceGroup
                "wired"
                [ "wired" ];

            wireless = interfaceGroup
                "wireless"
                [ "nl80211" "wext" ];
        };
    };


    # wpa_supplicant can't load modules itself, and the kernel loads these on
    # its behalf after the module lock.
    boot.kernelModules =
        # 802.1X on wired links goes over a packet socket.
        lib.optionals cfg.options.wired.enable [ "af_packet" ]
        # CCMP, management frame protection, and GCMP ciphers.
        ++ lib.optionals cfg.options.wireless.enable [ "ccm" "cmac" "gcm" ];

    systemd.services."wpa_supplicant" = let
        driversArg = drivers: drivers
            |> builtins.concatStringsSep ","
            |> lib.escapeShellArg;

        # Config files go from least to most specific: global, then group,
        # then interface.
        configArgs = group: files: cfg.options.configFiles
            ++ group.configFiles
            ++ files
            |> map lib.escapeShellArg
            |> builtins.concatStringsSep " ";

        assemblePresets = group: group.interfaces
            |> lib.mapAttrsToList (name: value:
                "add_interface ${lib.escapeShellArg name} ${driversArg value.drivers} ${configArgs group value.configFiles}"
            )
            |> builtins.concatStringsSep "\n";

        # Detected interfaces only get the global and group config files.
        assembleDetected = group: drivers: variable: ''
            for INTERFACE in "''${${variable}[@]}"; do
                add_interface "$INTERFACE" ${driversArg drivers} ${configArgs group []}
            done
        '';

    in {
        description = "bottlecap wpa_supplicant instance";

        before = [ "network.target" ];
        wants = [ "network.target" ];
        wantedBy = [ "multi-user.target" ];

        # this entire chunk was just yanked from the nixos version
        serviceConfig = {
            RuntimeDirectory = "wpa_supplicant";

            User = "wpa_supplicant";
            Group = "wpa_supplicant";

            AmbientCapabilities = [
                "CAP_NET_ADMIN"
                "CAP_NET_RAW"
            ];

            CapabilityBoundingSet = [
                "CAP_NET_ADMIN"
                "CAP_NET_RAW"
            ];

            RootDirectory = "/run/wpa_supplicant";
            RootDirectoryStartOnly = true;

            BindPaths = [
                "/etc/wpa_supplicant" # to write wpa_supplicant.conf{,.tmp}
                "/run/wpa_supplicant" # to make control sockets
                # to set up interfaces
                "/proc/sys/net"
                "/dev/rfkill"
            ];
            BindReadOnlyPaths = [
                builtins.storeDir
                "/etc/"
            ];

            DeviceAllow = "/dev/rfkill rw";
            LockPersonality = true;
            MemoryDenyWriteExecute = true;
            NoNewPrivileges = true;
            PrivateDevices = true;
            PrivateMounts = true;
            PrivateTmp = true;
            PrivateUsers = false;
            ProtectClock = true;
            ProtectControlGroups = true;
            ProtectHome = true;
            ProtectHostname = true;
            ProtectKernelLogs = true;
            ProtectKernelModules = true;
            ProtectKernelTunables = true;
            ProtectProc = "invisible";
            ProtectSystem = "strict";
            IPAddressDeny = "any";
            RemoveIPC = true;
            RestrictAddressFamilies = [
                "AF_UNIX"
                "AF_INET"
                "AF_INET6"
                "AF_NETLINK"
                "AF_PACKET"
            ];
            RestrictNamespaces = true;
            RestrictRealtime = true;
            RestrictSUIDSGID = true;
            SystemCallFilter = [
                "@system-service"
                "~@keyring"
                "~@resources"
            ];
            SystemCallArchitectures = "native";
            UMask = "0077";
        };


        path = with pkgs; [
            wpa_supplicant
            coreutils
        ];

        script = ''
            # setup user control sockets
            mkdir -p /run/wpa_supplicant/client
            chown wpa_supplicant:wpa_supplicant /run/wpa_supplicant/client
            chmod g=u /run/wpa_supplicant/client

            # find interfaces
            INTERFACES=($(\
                find -H /sys/class/net/* \
                    -name "type" \
                    -exec grep -l '^1$' {} + \
                | xargs -- dirname \
            ))

            declare -a WIRED
            declare -a WIRELESS

            # due to the nature of this service, we're inevitably gonna have
            # to restart it as the interfaces change, for example, if i plugin
            # a usb ethernet adapter. so, don't wait for interfaces to show,
            # just assume that's what we have
            for INTERFACE in "''${INTERFACES[@]}"; do
                if [ -n "$(find -H "$INTERFACE" -name 'wireless')" ]; then
                    WIRELESS+=("$(basename $INTERFACE)")
                else
                    WIRED+=("$(basename $INTERFACE)")
                fi
            done

            # Each interface gets `required.conf` and its config files merged
            # into a single `-c` file instead of being given `-I`.
            #
            # Nixpkgs builds `wpa_supplicant` with `multiple-configs.patch`,
            # which makes `-I` repeatable by turning `confanother` into an
            # array. `main()` stores each `-I` at `confanother[conf_count++]`,
            # but `conf_count` is a single counter for the whole command line,
            # and `-N` only zeroes the next interface's struct without
            # resetting it. Interfaces are then initialized by reading
            # `confanother` from index 0 up to the first NULL.
            #
            # So with `-i eth0 -I wired.conf -N -i wlan0 -I wireless.conf`,
            # `wired.conf` lands at eth0's index 0, but `wireless.conf` lands
            # at wlan0's index 1. Index 0 stays NULL, so wlan0 comes up with
            # no networks and no error. This bit as soon as a detected
            # ethernet port came before the wireless card.
            #
            # `-c` isn't touched by the patch, so merging everything into it
            # sidesteps the bug. This can go back to `-I` once the patch
            # resets `conf_count` on `-N`.
            mkdir -p /run/wpa_supplicant/config

            # log to syslog
            ARGS=( -s )
            declare -A ADDED

            # Usage: add_interface <interface> <drivers> [config files...]
            add_interface() {
                local INTERFACE="$1" DRIVERS="$2"
                shift 2

                # Presets are added before detected interfaces, so this keeps
                # a preset from being added a second time.
                if [ -n "''${ADDED[$INTERFACE]:-}" ]; then
                    return
                fi
                ADDED[$INTERFACE]=1

                # Every interface uses `required.conf`.
                local CONFIG="/run/wpa_supplicant/config/$INTERFACE.conf"
                for FILE in /etc/wpa_supplicant/required.conf "$@"; do
                    cat "$FILE"
                    echo
                done > "$CONFIG"

                if [ "''${#ARGS[@]}" -gt 1 ]; then
                    ARGS+=( -N )
                fi

                ARGS+=(
                    -i "$INTERFACE"
                    -D "$DRIVERS"
                    -c "$CONFIG"
                )
            }

            if ${lib.boolToString cfg.options.wired.enable}; then
                ${assemblePresets cfg.options.wired}

                if ${lib.boolToString cfg.options.wired.detectInterfaces}; then
                    ${assembleDetected cfg.options.wired [ "wired" ] "WIRED"}
                fi
            fi

            if ${lib.boolToString cfg.options.wireless.enable}; then
                ${assemblePresets cfg.options.wireless}

                if ${lib.boolToString cfg.options.wireless.detectInterfaces}; then
                    ${assembleDetected cfg.options.wireless [ "nl80211" "wext" ] "WIRELESS"}
                fi
            fi

            # start daemon
            echo "''${ARGS[@]}"
            exec wpa_supplicant "''${ARGS[@]}"
        '';
    };

    users = {
        groups.wpa_supplicant = {};
        users.wpa_supplicant = {
            isSystemUser = true;
            group = "wpa_supplicant";
        };
    };

    environment = {
        # while this serves to place the `required.conf` file, it also pulls
        # double duty to create the `/etc/wpa_supplicant` directory
        etc."wpa_supplicant/required.conf".text = ''
            ctrl_interface=/run/wpa_supplicant/control
            ctrl_interface_group=wpa_supplicant
            update_config=1

            # disable scanning
            bgscan=""
            
            # randomize mac address
            mac_addr=1
            preassoc_mac_addr=1
            gas_rand_mac_addr=1
        '';

        systemPackages = with pkgs; [
            wpa_supplicant
        ];
    };

    assertions = [
        {
            assertion = !config.networking.wireless.enable;
            message = ''
                i made this module to replace 'networking.wireless', so the
                two'll conflict.
            '';
        }
        {
            assertion = cfg.options.wireless.enable || cfg.options.wired.enable;
            message = ''
                this service has neither wireless nor wired capabilities
                enabled, thus will not do anything at all.
            '';
        }
    ];
}
