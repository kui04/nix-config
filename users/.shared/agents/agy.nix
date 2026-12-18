{
    lib,
    pkgs,
    ...
}:
let
    config = ../../.config/agy;
    sharedSkills = import ./skills.nix { inherit pkgs; };
    sharedSystemPrompt = ../../.config/agents/SYSTEM.md;

    agy = pkgs.writeShellScriptBin "agy" ''
        export PATH="${
            lib.makeBinPath [
                pkgs.nodejs
                pkgs.python3
                pkgs.git
                pkgs.ripgrep
                pkgs.fd
                pkgs.jq
                pkgs.unstable.codegraph
            ]
        }:$PATH"

        settings_file="$HOME/.gemini/antigravity-cli/settings.json"
        nix_settings="${config}/settings.json"

        if [ -L "$settings_file" ]; then
          rm "$settings_file"
        fi

        mkdir -p "$HOME/.gemini/antigravity-cli"
        tmp=$(mktemp "$HOME/.gemini/antigravity-cli/settings.json.XXXXXX")

        if [ -f "$settings_file" ] && [ -s "$settings_file" ]; then
          ${lib.getExe pkgs.jq} -s '.[0] * .[1]' "$settings_file" "$nix_settings" > "$tmp"
        else
          cp "$nix_settings" "$tmp"
        fi

        chmod 0600 "$tmp"

        if [ ! -f "$settings_file" ] || ! cmp -s "$tmp" "$settings_file"; then
          mv "$tmp" "$settings_file"
        else
          rm "$tmp"
        fi

        exec ${lib.getExe pkgs.llm-agents.antigravity-cli} "$@"
    '';
in
{
    home.packages = [
        agy
    ];

    # global instructions / system prompt for Antigravity
    home.file.".gemini/GEMINI.md".source = "${sharedSystemPrompt}";
    home.file.".gemini/config/GEMINI.md".source = "${sharedSystemPrompt}";

    # antigravity discovery location for skills
    home.file.".gemini/config/skills".source = "${sharedSkills}";

    # mcp templates
    home.file."Templates/agy-mcp.json".source = "${config}/mcp-template.json";
}
