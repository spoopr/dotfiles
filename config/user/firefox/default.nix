{
  ...
}: {
    dotfiles = {
        user.niri.enable = true;
        user.yazi.enable = true;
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

        # Turn off telemetry, studies, and other data sent back to Mozilla.
        # Policies lock these settings, so they can't be turned back on in
        # the UI.
        policies.DisableTelemetry = true;
        policies.DisableFirefoxStudies = true;
        policies.UserMessaging = {
            ExtensionRecommendations = false;
            FeatureRecommendations = false;
            SkipOnboarding = true;
            MoreFromMozilla = false;
            Locked = true;
        };
        policies.FirefoxHome = {
            SponsoredTopSites = false;
            SponsoredPocket = false;
            Locked = true;
        };
        # Skip the welcome page on first run and the "What's new" page after
        # updates.
        policies.OverrideFirstRunPage = "";
        policies.OverridePostUpdatePage = "";
        policies.FirefoxSuggest = {
            SponsoredSuggestions = false;
            ImproveSuggest = false;
            Locked = true;
        };

        # Crash reports and the Mozilla data-collection opt-ins have no
        # dedicated policy, so lock their prefs directly.
        preferences = {
            "datareporting.healthreport.uploadEnabled" = false;
            "datareporting.policy.dataSubmissionEnabled" = false;
            "browser.crashReports.unsubmittedCheck.autoSubmit2" = false;
            "breakpad.reportURL" = "";
            "app.shield.optoutstudies.enabled" = false;
            "app.normandy.enabled" = false;
            "dom.private-attribution.submission.enabled" = false;

            # Show a blank page on startup and in new tabs, matching the
            # Mullvad Browser setup.
            "browser.startup.homepage" = "chrome://browser/content/blanktab.html";
            "browser.newtabpage.enabled" = false;

            # Pick files through the XDG portal, which opens yazi.
            "widget.use-xdg-desktop-portal.file-picker" = 1;
        };
        preferencesStatus = "locked";
    };
}
