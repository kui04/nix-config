{
    pkgs,
    ...
}:
let
    config = ../../.config/agy;
    agentEnv = import ./env.nix { inherit pkgs; };
    sharedSkills = import ./skills.nix { inherit pkgs; };
    sharedSystemPrompt = ../../.config/agents/SYSTEM.md;

    antigravityHub = agentEnv.wrap pkgs.unstable.antigravity-hub;
in
{
    home.packages = [
        antigravityHub
    ];

    # global instructions / system prompt for Antigravity
    home.file.".gemini/GEMINI.md".source = "${sharedSystemPrompt}";
    home.file.".gemini/config/GEMINI.md".source = "${sharedSystemPrompt}";

    # antigravity discovery location for skills
    home.file.".gemini/config/skills".source = "${sharedSkills}";

    # mcp templates
    home.file."Templates/agy-mcp.json".source = "${config}/mcp-template.json";
}
