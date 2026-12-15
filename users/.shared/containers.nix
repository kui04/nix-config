{ ... }:
{
    services.podman = {
        enable = true;

        # diagram images change only when their pinned digests change
        autoUpdate.enable = false;

        volumes.excalidraw-data = {
            # the dependent container creates the volume when needed
            autoStart = false;

            # removing a container declaration must not delete its diagrams
            preserve = true;
        };

        containers.excalidraw-canvas = {
            # pin the image index so a container rebuild cannot silently change the application
            image = "ghcr.io/yctimlin/mcp_excalidraw-canvas@sha256:2d856def9dd4f9a49b1865e66dc872b1f5d1530cc32900a73b178058b139955e";

            # start the canvas only for a diagramming session
            autoStart = false;

            # the canvas API has no authentication and must not listen on a public interface
            ports = [
                "127.0.0.1:3000:3000"
            ];

            environment.EXCALIDRAW_DATA_DIR = "/data";

            volumes = [
                "excalidraw-data.volume:/data"
            ];
        };
    };
}
