{
    inputs,
    lib,
    pkgs,
    ...
}:
let
    opencodePackages = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system};
    opencodeDesktopHashes =
        (builtins.fromJSON (builtins.readFile "${inputs.opencode}/nix/hashes.json")).desktop;
    # FIXME: Remove this Rune hash override after upstream fixes its hash automation.
    # https://github.com/anomalyco/opencode/issues/72368
    opencodeDesktop = opencodePackages.desktop.override {
        desktopHashes = lib.recursiveUpdate opencodeDesktopHashes {
            cargoGit."https://github.com/anomalyco/rune#8a0a7bd74a68ae85f100450e9be3883fde8e5bce" =
                "sha256-bhk92u2+2DYygGqymh94vvA5492/+S/P9pKYQAIaQEI=";
        };
    };
    sharedSkills = import ./skills.nix { inherit pkgs; };
    sharedSystemPrompt = ../../.config/agents/SYSTEM.md;
in
{
    home.packages = [
        opencodePackages.opencode
        opencodeDesktop
    ];

    home.file.".config/opencode/AGENTS.md".source = "${sharedSystemPrompt}";
    home.file.".config/opencode/skills".source = "${sharedSkills}";
}
