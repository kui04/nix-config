{ pkgs, ... }: {
    config = {
        # set your time zone
        time.timeZone = "America/Los_Angeles";
        time.hardwareClockInLocalTime = true;

        # NTP stays off the tun so the clock syncs even when the proxy is down.
        services.timesyncd.servers = [
            "203.107.6.88"
            "106.55.184.199"
            "113.141.164.38"
        ];

        # select internationalisation properties
        i18n.defaultLocale = "en_US.UTF-8";
        i18n.extraLocaleSettings = {
            LC_ADDRESS = "zh_CN.UTF-8";
            LC_IDENTIFICATION = "zh_CN.UTF-8";
            LC_MEASUREMENT = "zh_CN.UTF-8";
            LC_MONETARY = "zh_CN.UTF-8";
            LC_NAME = "zh_CN.UTF-8";
            LC_NUMERIC = "zh_CN.UTF-8";
            LC_PAPER = "zh_CN.UTF-8";
            LC_TELEPHONE = "zh_CN.UTF-8";
            LC_TIME = "zh_CN.UTF-8";
        };

        # system-wide fonts settings
        fonts.enableDefaultPackages = true;

        fonts.packages = with pkgs; [
            adwaita-fonts
            nerd-fonts.fira-code
            nerd-fonts.zed-mono
            nerd-fonts.adwaita-mono
            nerd-fonts.iosevka
            nerd-fonts.iosevka-term
            noto-fonts
            noto-fonts-cjk-sans
            noto-fonts-cjk-serif
            noto-fonts-color-emoji
            font-awesome
            unstable.openmono
            unstable.openmono-nerd
            sarasa-gothic
        ];

        fonts.fontconfig = {
            enable = true;
            defaultFonts = {
                serif = [
                    "Liberation Serif"
                    "Noto Serif CJK SC"
                ];
                sansSerif = [
                    "Adwaita Sans"
                    "Noto Sans CJK SC"
                ];
                monospace = [
                    "Google Sans Code"
                    "Sarasa Term SC"
                    "Iosevka NF"
                ];
            };
        };

        # configure keymap in X11
        services.xserver.xkb = {
            layout = "us";
            variant = "";
        };
    };
}
