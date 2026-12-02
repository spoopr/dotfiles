{
    ...
}: {
    # Udev tags the wiimote as a joystick, so libinput (and therefore niri)
    # ignores it, d-pad and all. Drop the tag so its arrow keys are read as a
    # keyboard. The rule has to hit the parent `inputN` device as well as the
    # `eventN` node, since libinput merges the tags of both.
    services.udev.extraRules = ''
        SUBSYSTEM=="input", ATTRS{id/vendor}=="057e", ATTRS{id/product}=="0306", ATTRS{name}=="Nintendo Wii Remote", ENV{ID_INPUT_JOYSTICK}="", ENV{ID_INPUT_KEYBOARD}="1"
    '';
}
