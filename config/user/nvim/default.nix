{
  pkgs,
  lib,
  dots,
  ...
}: let 
	inherit (dots.inputs) import-tree;
    inherit (dots.args) colors;

    # The lavndr colorscheme as a plugin. Nix writes the palette to
    # `lua/lavndr/palette.lua`, which `colors/lavndr.lua` reads.
    lavndr = pkgs.vimUtils.buildVimPlugin {
        pname = "lavndr";
        version = "0";
        src = pkgs.linkFarm "lavndr-nvim" {
            "colors/lavndr.lua" = ./lavndr/colors/lavndr.lua;
            "lua/lavndr/palette.lua" = pkgs.writeText "palette.lua" (
                colors
                    |> builtins.mapAttrs (_: color: color.hex)
                    |> lib.generators.toLua { }
                    |> (table: "return ${table}\n")
            );
        };
    };

    config = {
	luaRcContent = import-tree
		|> (x: x.initFilter (lib.hasSuffix ".lua"))
		|> (x: x.leaves ./lua)
        |> map (file: builtins.readFile file)
	    |> lib.strings.concatStringsSep "\n";

        plugins = with pkgs.vimPlugins; [
            nvim-treesitter.withAllGrammars
            leap-nvim
            bullets-vim
            indent-blankline-nvim
            autoclose-nvim
            gitsigns-nvim
            fidget-nvim
            virt-column-nvim
            guess-indent-nvim
            lavndr

            # autocomplete
            nvim-cmp
            cmp-buffer
            cmp-nvim-lsp
            cmp-treesitter
        ];
    };

in {
    dotfiles.args.colors.enable = true;

    environment = {
        systemPackages = with pkgs; [
            # language servers
            jdt-language-server
            lua-language-server
            nixd
            typescript-language-server
            clang-tools # clangd's in here
            pyright

            # copy / paste
            wl-clipboard
        ] ++ [
            (pkgs.wrapNeovimUnstable pkgs.neovim-unwrapped config)
        ];

        variables = {
            EDITOR = "nvim";
        };
    };

    programs.nano.enable = false;
}
