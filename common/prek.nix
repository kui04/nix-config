{
    inputs,
    pkgs,
    system,
}:
let
    # One hook set drives both `nix fmt` and the installed Git hook.
    check = inputs.git-hooks.lib.${system}.run {
        src = ../.;

        hooks = {
            nixfmt = {
                enable = true;
                settings = {
                    indent = 4;
                    width = 100;
                };
            };

            shfmt = {
                enable = true;
                settings = {
                    indent = 4;
                    simplify = false;
                };
            };

            prettier = {
                enable = true;
                settings = {
                    print-width = 100;
                    prose-wrap = "always";
                    tab-width = 4;
                    trailing-comma = "none";
                };
            };

            black = {
                enable = true;
                settings.flags = "--line-length 100";
            };

            taplo-format = {
                enable = true;
                name = "taplo";
                description = "Format TOML files with four-space indentation and a 100-column limit.";
                package = pkgs.taplo;
                entry = "${pkgs.taplo}/bin/taplo fmt --option 'column_width=100' --option 'indent_string=    '";
                files = "\\.toml$";
            };

            kdlfmt-format = {
                enable = true;
                name = "kdlfmt";
                description = "Format KDL files.";
                package = pkgs.kdlfmt;
                entry = "${pkgs.writeShellScript "kdlfmt-format" ''
                    set -e
                    for file in "$@"; do
                        ${pkgs.kdlfmt}/bin/kdlfmt format "$file"
                    done
                ''}";
                files = "\\.kdl$";
            };

            xmllint-format = {
                enable = true;
                name = "xmllint";
                description = "Format XML files with four-space indentation.";
                package = pkgs.libxml2;
                entry = "${pkgs.writeShellScript "xmllint-format" ''
                    set -e
                    export XMLLINT_INDENT="    "
                    for file in "$@"; do
                        ${pkgs.libxml2}/bin/xmllint --format "$file" --output "$file"
                    done
                ''}";
                files = "\\.xml$";
            };
        };
    };
in
{
    inherit check;
    formatter = check.formatter;
}
