{
    dots,
    ... 
}: let
    inherit (dots) inputs;
in {
    imports = with inputs; [
        nixvirt.nixosModules.default
    ];
}
