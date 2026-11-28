# zellij-mcp-server (https://github.com/kui04/zellij-mcp-server) is not in
# nixpkgs. Track the upstream `main` branch from source, because the server
# follows the `zellij` command line as it changes and tagging lags behind.
final: prev: {
  zellij-mcp-server = final.callPackage (
    {
      lib,
      rustPlatform,
      fetchFromGitHub,
    }:
    let
      # Commit of `main`. To bump: set the new `rev`, run
      # `nix-prefetch-url --unpack https://github.com/kui04/zellij-mcp-server/archive/<rev>.tar.gz`
      # for `hash`, then build once and copy the `cargoHash` from the error.
      rev = "e6c3f348327beef337ae6c8fa307f7735488a493";
      version = "0.1.2-unstable-2026-11-28";
    in
    rustPlatform.buildRustPackage {
      pname = "zellij-mcp-server";
      inherit version;

      src = fetchFromGitHub {
        owner = "kui04";
        repo = "zellij-mcp-server";
        inherit rev;
        hash = "sha256-USvcS1etO3hPHg9qC+MhERYRvo4r/zGUwg41rtRX6NU=";
      };

      cargoHash = "sha256-flaIondO/90Iv1wAEH/W8NDjd7ZehuvmsXEHPrr/v/4=";

      # The e2e suite drives a real `zellij 0.46.1` session and needs a
      # terminal, which the build sandbox lacks. Run the unit and fixture
      # suites only; upstream CI does the same on non-Linux runners.
      cargoTestFlags = [
        "--lib"
        "--test"
        "core_tests"
        "--test"
        "orchestrator_tests"
      ];

      meta = {
        description = "Asynchronous Zellij-backed terminal orchestration MCP server over stdio";
        homepage = "https://github.com/kui04/zellij-mcp-server";
        mainProgram = "zellij-mcp-server";
        platforms = lib.platforms.unix;
        # upstream does not ship a license file yet
      };
    }
  ) { };
}
