{
    config,
    pkgs,
    ...
}:
let
    homeDirectory = config.home.homeDirectory;
in
{
    # flatpak shared settings
    services.flatpak.update.onActivation = true;
    services.flatpak.update.auto.enable = false;
    services.flatpak.uninstallUnmanaged = true;

    services.flatpak.overrides = {
        global = {
            Context = {
                filesystems = [
                    # fix flaptak fonts issue
                    "${homeDirectory}/.local/share/fonts:ro"
                    "${homeDirectory}/.icons:ro"
                    # Export the directory, not ~/.themes/<theme>. The entries in ~/.themes are
                    # Home Manager symlinks. Flatpak copies such a symlink to disk in an app that
                    # persists $HOME (Steam), and the copy is stale after the next rebuild.
                    "${homeDirectory}/.themes:ro"
                    "/nix/store:ro"
                    "/run/current-system/sw/share/X11/fonts:ro"
                    "${pkgs.bibata-cursors}/share/icons:ro"
                ];
            };
        };

        "com.valvesoftware.Steam" = {
            Environment = {
                GDK_BACKEND = "x11";
                XDG_SESSION_TYPE = "x11";
                __NV_PRIME_RENDER_OFFLOAD = "1";
                __GLX_VENDOR_LIBRARY_NAME = "nvidia";
                __GL_THREADED_OPTIMIZATIONS = "0";
            };
        };
    };
}
