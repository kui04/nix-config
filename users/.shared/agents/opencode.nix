{
    inputs,
    pkgs,
    ...
}:
let
    opencodePackages = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system};
    opencodeDesktop = opencodePackages.desktop;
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
