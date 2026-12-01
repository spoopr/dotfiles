{
    lib,
    pkgs,
    config,
    ...
}: let
    cfg = config.services.evremap;

in {
    services.evremap = {
        enable = true;

        settings = {
            # <!-- claude -->
            # the core input device created by the kernel's `hid-wiimote`
            # driver; the accelerometer, ir, etc. get separate devices
            # <!-- /claude -->
            device_name = "Nintendo Wii Remote";

            # <!-- claude -->
            # `hid-wiimote` reports a as BTN_A and b as BTN_B, which evremap
            # only knows by their aliases BTN_SOUTH and BTN_EAST
            # <!-- /claude -->
            remap = [
                {
                    input = [ "BTN_SOUTH" ];
                    output = [ "KEY_LEFT" ];
                }
                {
                    input = [ "BTN_EAST" ];
                    output = [ "KEY_RIGHT" ];
                }
            ];
        };
    };

    # <!-- claude -->
    # evremap's output device copies the wiimote's capabilities, so udev tags
    # it as a joystick and libinput (and therefore niri) ignores it outright.
    # drop the tag so the remapped arrow keys are read as a keyboard. this
    # has to hit the parent `inputN` device as well as the `eventN` node,
    # since libinput merges the tags of both
    # <!-- /claude -->
    services.udev.extraRules = ''
        SUBSYSTEM=="input", ATTRS{id/vendor}=="057e", ATTRS{name}=="evremap Virtual input for *", ENV{ID_INPUT_JOYSTICK}="", ENV{ID_INPUT_KEYBOARD}="1"
    '';

    # <!-- claude -->
    # the wiimote connects over bluetooth well after boot and drops off when
    # idle, so have evremap wait for it rather than fail and restart every
    # few seconds. the upstream module doesn't expose the flag, so the
    # command line (and its config file) is rebuilt here
    # <!-- /claude -->
    systemd.services.evremap.serviceConfig.ExecStart = lib.mkForce (
        lib.concatStringsSep
            " "
            [
                (lib.getExe pkgs.evremap)
                "remap"
                "--wait-for-device"
                (cfg.settings
                    |> lib.filterAttrs (_: v: v != null)
                    |> (pkgs.formats.toml { }).generate "evremap.toml"
                )
            ]
    );
}
