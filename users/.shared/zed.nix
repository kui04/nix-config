{
    pkgs,
    ...
}:
{
    programs.zed-editor.enable = true;
    programs.zed-editor.package = pkgs.unstable.zed-editor;
    stylix.targets.zed.enable = false;
    programs.zed-editor = {
        extensions = [
            "dockerfile"
            "html"
            "java"
            "mcp-server-github"
            "nix"
            "python"
            "symbols"
            "toml"
        ];
        userSettings = {
            "agent" = {
                "dock" = "right";
            };
            "auto_update" = false;
            "base_keymap" = "VSCode";
            "buffer_font_fallbacks" = [ "Sarasa Mono SC" ];
            "buffer_font_family" = "Iosevka Nerd Font";
            "buffer_font_size" = 16.0;
            "buffer_line_height"."custom" = 1.4;
            "git_panel" = {
                "group_by" = "staging";
                "tree_view" = true;
            };
            "mouse_wheel_zoom" = true;
            "outline_panel" = {
                "dock" = "left";
            };
            "telemetry" = {
                "anthropic_retention" = false;
                "diagnostics" = false;
                "metrics" = false;
            };
            "terminal" = {
                "font_fallbacks" = [ "Sarasa Term SC" ];
                "font_family" = "IosevkaTerm Nerd Font";
                "font_size" = 16.0;
            };
            "theme" = "VSCode Dark Modern";
            "ui_font_fallbacks" = [ "Sarasa UI SC" ];
            "ui_font_family" = "Adwaita Sans";
            "ui_font_size" = 16.0;
        };
    };
}
