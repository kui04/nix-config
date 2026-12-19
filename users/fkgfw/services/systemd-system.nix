{
    config,
    lib,
    pkgs,
    ...
}:
let
    cfg = config.systemd.system;
    managedUnitsDir = ".local/share/home-manager-systemd/system";
    managedUnitsPath = "home-files/${managedUnitsDir}";
    systemctl = cfg.systemctlPath;

    serviceFiles = lib.mapAttrs' (
        name: text: lib.nameValuePair "${managedUnitsDir}/${name}.service" { inherit text; }
    ) cfg.services;
in
{
    options.systemd.system = {
        systemctlPath = lib.mkOption {
            default = "${pkgs.systemd}/bin/systemctl";
            defaultText = lib.literalExpression ''"''${pkgs.systemd}/bin/systemctl"'';
            type = lib.types.str;
            description = ''
                Absolute path to the `systemctl` tool. Override this (for example to
                `/usr/bin/systemctl`) on non-NixOS distributions if Nix's systemd version
                diverges from the host's PID 1.
            '';
        };

        services = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = ''
                System-level systemd service units managed by Home Manager activation.
                Attribute names are service names without the .service suffix; values are
                complete systemd unit file contents.
            '';
        };
    };

    config = {
        assertions = [
            (lib.hm.assertions.assertPlatform "systemd.system" pkgs lib.platforms.linux)
        ];

        home.file = serviceFiles;

        home.activation.switchSystemdSystemServices =
            lib.hm.dag.entryAfter [ "linkGeneration" "decryptAgenix" ]
                ''
                    switchSystemdSystemServices() {
                        local systemUnitsDir=/etc/systemd/system
                        local newUnitsDir="$newGenPath/${managedUnitsPath}"
                        local oldUnitsDir=
                        local legacyOldUnitsDir=
                        local systemdStatus=
                        local serviceChanges=
                        local serviceDrift=
                        local needReload=
                        local unit=
                        local -a maybeRestart=()
                        local -a maybeStop=()
                        local -a maybeStart=()
                        local -a toStart=()
                        local -a toRestart=()

                        systemdStatus="$(${systemctl} is-system-running 2>&1 || true)"
                        if [[ "$systemdStatus" != "running" && "$systemdStatus" != "degraded" ]]; then
                          _i "[systemd-system] System systemd daemon not running (%s). Skipping reload." "$systemdStatus"
                          return 0
                        fi

                        if [[ "$systemdStatus" == "degraded" ]]; then
                          warnEcho "[systemd-system] The system systemd state is degraded:"
                          ${systemctl} --no-pager --state=failed || true
                          warnEcho "[systemd-system] Attempting to reload services anyway..."
                        fi

                        verboseEcho "[systemd-system] new units dir: $newUnitsDir"

                        if [[ ! -d "$newUnitsDir" ]]; then
                          newUnitsDir=${pkgs.emptyDirectory}
                          verboseEcho "[systemd-system] no new units dir; using empty directory"
                        fi

                        if [[ -v oldGenPath ]]; then
                          oldUnitsDir="$oldGenPath/${managedUnitsPath}"
                          verboseEcho "[systemd-system] old units dir: $oldUnitsDir"

                          if [[ ! -d "$oldUnitsDir" ]]; then
                            legacyOldUnitsDir="$oldGenPath/home-files/.config/systemd-services"
                            if [[ -d "$legacyOldUnitsDir" ]]; then
                              oldUnitsDir="$legacyOldUnitsDir"
                              verboseEcho "[systemd-system] using legacy old units dir: $oldUnitsDir"
                            else
                              oldUnitsDir=${pkgs.emptyDirectory}
                              verboseEcho "[systemd-system] no old units dir; using empty directory"
                            fi
                          fi
                        else
                          oldUnitsDir=${pkgs.emptyDirectory}
                          verboseEcho "[systemd-system] no old generation; using empty directory"
                        fi

                        listUnits() {
                          local dir="$1"
                          if [[ -d "$dir" ]]; then
                            ${pkgs.findutils}/bin/find "$dir" \
                              -maxdepth 1 -name '*.service' ! -name '*@.service' -exec ${pkgs.coreutils}/bin/basename '{}' ';' \
                              | ${pkgs.coreutils}/bin/sort
                          fi
                        }

                        isStartable() {
                          local service="$1"
                          [[ "$(${systemctl} show -p RefuseManualStart "$service" 2>/dev/null)" == *=no ]]
                        }

                        isStoppable() {
                          local service="$1"
                          [[ "$(${systemctl} show -p RefuseManualStop "$service" 2>/dev/null)" == *=no ]]
                        }

                        installUnit() {
                          local service="$1"
                          $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -Dm644 "$newUnitsDir/$service" "$systemUnitsDir/$service"
                        }

                        mapfile -t maybeRestart < <(${pkgs.coreutils}/bin/comm -12 <(listUnits "$oldUnitsDir") <(listUnits "$newUnitsDir"))
                        mapfile -t maybeStop < <(${pkgs.coreutils}/bin/comm -23 <(listUnits "$oldUnitsDir") <(listUnits "$newUnitsDir"))
                        mapfile -t maybeStart < <(${pkgs.coreutils}/bin/comm -13 <(listUnits "$oldUnitsDir") <(listUnits "$newUnitsDir"))

                        for unit in "''${maybeStop[@]}"; do
                          _i "[systemd-system] Removing obsolete service: %s" "$unit"
                          if isStoppable "$unit"; then
                            $DRY_RUN_CMD ${systemctl} disable --now "$unit" || true
                          else
                            $DRY_RUN_CMD ${systemctl} disable "$unit" || true
                          fi
                          $DRY_RUN_CMD ${pkgs.coreutils}/bin/rm -f "$systemUnitsDir/$unit"
                          needReload=1
                          serviceChanges=1
                        done

                        for unit in "''${maybeStart[@]}"; do
                          _i "[systemd-system] Installing new service: %s" "$unit"
                          installUnit "$unit"
                          toStart+=("$unit")
                          needReload=1
                          serviceChanges=1
                        done

                        for unit in "''${maybeRestart[@]}"; do
                          if ! ${pkgs.diffutils}/bin/cmp --quiet "$oldUnitsDir/$unit" "$newUnitsDir/$unit"; then
                            _i "[systemd-system] Updating changed service: %s" "$unit"
                            installUnit "$unit"
                            toRestart+=("$unit")
                            needReload=1
                            serviceChanges=1
                          elif [[ ! -e "$systemUnitsDir/$unit" ]] || ! ${pkgs.diffutils}/bin/cmp --quiet "$newUnitsDir/$unit" "$systemUnitsDir/$unit"; then
                            _i "[systemd-system] Reinstalling drifted service: %s" "$unit"
                            installUnit "$unit"
                            toRestart+=("$unit")
                            needReload=1
                            serviceDrift=1
                          fi
                        done

                        if [[ -n "$needReload" ]]; then
                          _i "[systemd-system] Reloading systemd daemon"
                          $DRY_RUN_CMD ${systemctl} daemon-reload
                        fi

                        for unit in "''${toStart[@]}"; do
                          if [[ -v DRY_RUN ]] || isStartable "$unit"; then
                            _i "[systemd-system] Starting service: %s" "$unit"
                            $DRY_RUN_CMD ${systemctl} enable --now "$unit"
                          else
                            _i "[systemd-system] Enabling service (manual start refused): %s" "$unit"
                            $DRY_RUN_CMD ${systemctl} enable "$unit"
                          fi
                        done

                        for unit in "''${toRestart[@]}"; do
                          if [[ -v DRY_RUN ]]; then
                            _i "[systemd-system] Restarting service: %s" "$unit"
                            $DRY_RUN_CMD ${systemctl} enable "$unit"
                            $DRY_RUN_CMD ${systemctl} restart "$unit"
                          else
                            $DRY_RUN_CMD ${systemctl} enable "$unit"
                            if ${systemctl} is-active --quiet "$unit" && isStoppable "$unit" && isStartable "$unit"; then
                              _i "[systemd-system] Restarting service: %s" "$unit"
                              $DRY_RUN_CMD ${systemctl} restart "$unit"
                            else
                              _i "[systemd-system] Updated inactive or non-restartable service: %s" "$unit"
                            fi
                          fi
                        done

                        if [[ -z "$serviceChanges" && -z "$serviceDrift" ]]; then
                          _i "[systemd-system] No service changes detected"
                        fi

                        unset -f listUnits isStartable isStoppable installUnit
                    }

                    switchSystemdSystemServices
                    unset -f switchSystemdSystemServices
                '';
    };
}
