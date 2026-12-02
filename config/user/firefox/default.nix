{
  ...
}: {
    dotfiles = {
        user.niri.enable = true;
    };

    programs.firefox = {
        enable = true;

        # Force-install uBlock Origin from addons.mozilla.org through
        # enterprise policies. Firefox keeps it updated, and it can't be
        # removed in the UI.
        policies.ExtensionSettings = {
            "uBlock0@raymondhill.net" = {
                install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
                installation_mode = "force_installed";
                private_browsing = true;
            };
        };

        # Use DuckDuckGo as the default search engine, in private windows too.
        policies.SearchEngines = {
            Default = "DuckDuckGo";
            PrivateDefault = "DuckDuckGo";
        };
    };
}
