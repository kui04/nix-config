{
    config,
    lib,
    pkgs,
    ...
}:
let
    sharedSkills = import ./skills.nix { inherit pkgs; };
    sharedSystemPrompt = ../../.config/agents/SYSTEM.md;
in
{
    imports = [
        ./opencode.nix
        ./pi.nix
    ];

    # common CLI tools used by agents
    home.packages = with pkgs; [
        fd
        ripgrep
        unstable.agent-browser
        unstable.codegraph
        unstable.rtk
    ];

    # agent-browser keeps its data under ~/.agent-browser. The config moves the
    # profile, downloads and screenshots out of the home directory; restore state
    # has no setting, so the sessions directory is symlinked after the links are
    # written. Sockets stay in XDG_RUNTIME_DIR by default.
    home.file.".agent-browser/config.json".text = builtins.toJSON {
        executablePath = "${pkgs.chromium}/bin/chromium";
        profile = "${config.home.homeDirectory}/Workspace/tmp/.agent-browser/profile";
        downloadPath = "${config.home.homeDirectory}/Workspace/tmp/.agent-browser/downloads";
        screenshotDir = "${config.home.homeDirectory}/Workspace/tmp/.agent-browser/screenshots";
    };

    home.activation.agentBrowserSessions = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run mkdir -p ${config.home.homeDirectory}/Workspace/tmp/.agent-browser/sessions
        run ln -sfnT ${config.home.homeDirectory}/Workspace/tmp/.agent-browser/sessions $HOME/.agent-browser/sessions
    '';

    # global canonical agent directory links
    home.file.".agents/skills".source = sharedSkills;
    home.file.".agents/SYSTEM.md".source = sharedSystemPrompt;
}
