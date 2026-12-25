# nixpkgs-unstable packages antigravity-hub, the "Antigravity App" from
# https://antigravity.google/download, but pins a newer release than
# nixpkgs-unstable currently carries. Its download URL embeds a build id
# next to the version, so the override sets both and replaces the source.
# 2.42.0 also renamed the main binary to antigravity-app, while the nixpkgs
# recipe still wraps $out/share/antigravity/antigravity; the override renames
# it back in postInstall so the rest of the recipe is reused unchanged.
final: prev:
let
    version = "2.43.1";
    buildId = "4643048328658944";

    sources = {
        x86_64-linux = {
            platform = "linux-x64";
            hash = "sha256-Ku1ZvFvoxQ32s7dQC6ebhz3M132AhgbofOVPGXHM5Eo=";
        };
        aarch64-linux = {
            platform = "linux-arm";
            hash = "sha256-eKc2d2F0IJxHzAALUk4K32m/PrV3F4YwpYrc/BcL0xE=";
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
