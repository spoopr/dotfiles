{
  ...
}: {
    dotfiles = {
        user.niri.enable = true;
    };

    programs.firefox = {
        enable = true;

        # <!-- claude -->
        # force-install ublock origin from addons.mozilla.org through
        # enterprise policies; firefox keeps it updated, and it can't be
        # removed in the ui
        # <!-- /claude -->
        policies.ExtensionSettings = {
            "uBlock0@raymondhill.net" = {
                install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
                installation_mode = "force_installed";
                private_browsing = true;
            };
        };

        # <!-- claude -->
        # use duckduckgo as the default search engine, in private windows too
        # <!-- /claude -->
        policies.SearchEngines = {
            Default = "DuckDuckGo";
            PrivateDefault = "DuckDuckGo";
        };
    };
}
