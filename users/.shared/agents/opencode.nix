{
    inputs,
    pkgs,
    ...
}:
let
    opencodePackages = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system};
    agentEnv = import ./env.nix { inherit pkgs; };

    sharedSkills = import ./skills.nix { inherit pkgs; };
    sharedSystemPrompt = ../../.config/agents/SYSTEM.md;

    opencode = agentEnv.wrap opencodePackages.opencode;
    opencodeDesktop = agentEnv.wrap opencodePackages.desktop;
in
{
    home.packages = [
        opencode
        opencodeDesktop
    ];

    home.file.".config/opencode/AGENTS.md".source = "${sharedSystemPrompt}";
    home.file.".config/opencode/skills".source = "${sharedSkills}";
}
