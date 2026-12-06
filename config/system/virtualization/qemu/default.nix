{
    dots,
    lib,
    cfg,
    pkgs,
    ...
}: let
    inherit (dots) inputs;
in {
    dotfiles = {
        system.virtualization.nixvirt.enable = true;

        self.options = {
            domains = lib.mkOption {
                default = [];
                type = lib.types.listOf lib.types.path;
            };
        };
    };

    environment.systemPackages = with pkgs; [
        qemu_kvm
    ];

    virtualisation.libvirt = {
        enable = true;

        connections."qemu:///system".domains = cfg.options.domains
            |> map (x:
                {
                    definition = x;
                    active = true;
                }
            );
    };
}
