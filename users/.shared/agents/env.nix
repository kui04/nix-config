# shared agent environment: single place deciding which nodejs/python3 and
# companion tools every agent wrapper puts on PATH; bump versions here only
{ pkgs }:
let
    env = pkgs.buildEnv {
        name = "agent-env";
        paths = [
            pkgs.nodejs
            pkgs.python3
            pkgs.git
            pkgs.ripgrep
            pkgs.fd
            pkgs.jq
            pkgs.unstable.codegraph
        ];
        pathsToLink = [ "/bin" ];
    };
in
{
    path = "${env}/bin";

    # wrap <package>: prepend the shared environment PATH to the package's
    # main program, so callers only name the package
    wrap =
        package:
        package.overrideAttrs (oldAttrs: {
            nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
            postFixup = (oldAttrs.postFixup or "") + ''
                wrapProgram $out/bin/${package.meta.mainProgram} --prefix PATH : ${env}/bin
            '';
        });
}
