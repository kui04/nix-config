# nixpkgs-unstable packages antigravity-hub, the "Antigravity App" from
# https://antigravity.google/download, but pins an older release. Its download
# URL embeds a build id next to the version, so the override sets both and
# replaces the source; the rest of the nixpkgs recipe is reused unchanged.
final: prev:
let
    version = "2.38.0";
    buildId = "6251994718011392";

    sources = {
        x86_64-linux = {
            platform = "linux-x64";
            hash = "sha256-CdPVY8JUMvxkq1ElFIWKvrQ8CwU1Bw4P8W5y2gerxck=";
        };
        aarch64-linux = {
            platform = "linux-arm";
            hash = "sha256-Y+yrY7QvaALCzlESlqiah0wDAJNU/d8X3QgMQWVfDMI=";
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
