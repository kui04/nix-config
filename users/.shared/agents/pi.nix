{
    inputs,
    lib,
    pkgs,
    ...
}:
let
    config = ../../.config/pi;
    sharedSkills = import ./skills.nix { inherit pkgs; };
    sharedSystemPrompt = ../../.config/agents/SYSTEM.md;

    piPackage = inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.pi;

    pi = pkgs.writeShellScriptBin "pi" ''
        export PATH="${
            lib.makeBinPath [
                pkgs.nodejs
                pkgs.python3
                pkgs.git
                pkgs.ripgrep
                pkgs.fd
                pkgs.jq
                pkgs.unstable.rtk
                pkgs.unstable.codegraph
            ]
        }:$PATH"

        settings_file="$HOME/.pi/agent/settings.json"
        nix_settings="${config}/settings.json"

        if [ -L "$settings_file" ]; then
          rm "$settings_file"
        fi

        mkdir -p "$HOME/.pi/agent"
        tmp=$(mktemp "$HOME/.pi/agent/settings.json.XXXXXX")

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

        exec ${lib.getExe piPackage} "$@"
    '';
in
{
    home.packages = [
        pi
    ];

    # system prompt & skills for Pi
    home.file.".pi/agent/APPEND_SYSTEM.md".source = "${sharedSystemPrompt}";
    home.file.".pi/agent/skills".source = "${sharedSkills}";

    # pi-specific configuration
    home.file.".pi/agent/extensions".source = "${config}/extensions";
    home.file.".pi/agent/npm/.npmrc".source = "${config}/.npmrc";
    home.file."Templates/pi-mcp.json".source = "${config}/mcp-template.json";

    # reconcile pi's npm and git extensions on rebuild.
    home.activation.refreshPiNpm = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if ${pkgs.systemd}/bin/systemctl --user is-active --quiet graphical-session.target 2> /dev/null; then
          ${pkgs.coreutils}/bin/timeout 180 ${pi}/bin/pi update --extensions -na ||
            echo "pi update --extensions failed, leaving extensions as they were" >&2
        fi
    '';
}
