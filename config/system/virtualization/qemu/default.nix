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

    # libvirtd is socket activated, so VM networking comes up after the module
    # lock. These cover a NAT network with libvirt's iptables backend.
    boot.kernelModules = [
        "tun"
        "vhost_net"
        "bridge"
        "nf_nat"
        "nft_chain_nat"
        "xt_MASQUERADE"
        "xt_CHECKSUM"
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
