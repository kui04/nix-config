# nixpkgs-unstable packages antigravity-hub, the "Antigravity App" from
# https://antigravity.google/download, but pins a newer release than
# nixpkgs-unstable currently carries. Its download URL embeds a build id
# next to the version, so the override sets both and replaces the source.
# 2.42.0 also renamed the main binary to antigravity-app, while the nixpkgs
# recipe still wraps $out/share/antigravity/antigravity; the override renames
# it back in postInstall so the rest of the recipe is reused unchanged.
final: prev:
let
    version = "2.42.0";
    buildId = "6194469217894400";

    sources = {
        x86_64-linux = {
            platform = "linux-x64";
            hash = "sha256-PWdjZbr1YgWE3dgeFPJbYtaIb43XUwXsBtKCfL+Jh7I=";
        };
        aarch64-linux = {
            platform = "linux-arm";
            hash = "sha256-DBIIu72uxVtd8IDwlk0K2RddE+PXDe+C/khY1UnYkXU=";
        };
    };

    source =
        sources.${prev.stdenv.hostPlatform.system}
            or (throw "antigravity-hub: unsupported system ${prev.stdenv.hostPlatform.system}");
in
{
    antigravity-hub = prev.antigravity-hub.overrideAttrs (oldAttrs: {
        inherit version;

        src = prev.fetchurl {
            url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${buildId}/${source.platform}/Antigravity.tar.gz";
            inherit (source) hash;
        };

        postInstall = (oldAttrs.postInstall or "") + ''
            mv $out/share/antigravity/antigravity-app $out/share/antigravity/antigravity
        '';

        # buildId feeds the source URL, so it must match the version above; the
        # updateScript and other passthru entries come from nixpkgs
        passthru = oldAttrs.passthru // {
            inherit buildId;
        };

        # only the two systems above have a hash; do not claim Darwin support
        meta = oldAttrs.meta // {
            platforms = [
                "x86_64-linux"
                "aarch64-linux"
            ];
        };
    });
}
