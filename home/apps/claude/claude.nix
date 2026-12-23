{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  claudeCfg = config.programs.claude-code;
  settingsTarget = "${claudeCfg.configDir}/settings.json";

  # The home-manager module installs settings.json as a read-only (mode 444)
  # store symlink, so `claude` cannot persist anything it writes itself
  # (/auto-mode-setup, /config, plugin installs). We disable that link and copy
  # the generated file into place as a real writable file instead. The module
  # still evaluates the entry, so its generated output remains the single
  # source of truth for everything declared below.
  generatedSettings = config.home.file.${settingsTarget}.source;

  managedKeysFile = "${claudeCfg.configDir}/.nix-managed-keys.json";

  anthropicSkills = pkgs.fetchFromGitHub {
    owner = "anthropics";
    repo = "skills";
    rev = "c82f95bc9d46711013adb11f692bcd915f559ce0";
    hash = "sha256-nRGOpLtU+chTbXIm5j9nKTLWFhGz4I16NF3f0GAZibU=";
  };

  ponytail = pkgs.fetchFromGitHub {
    owner = "dietrichgebert";
    repo = "ponytail";
    rev = "ebd8654c2c627f721eb8f9c0d1bd4090a29f9e10";
    hash = "sha256-5m6JW3U6EMYUg4YVLh7nRRTWGY3shrFQ0wK0bediVFc=";
  };

  mattpocockSkills = pkgs.fetchFromGitHub {
    owner = "mattpocock";
    repo = "skills";
    rev = "1fffdf0c54d934d4cde43044cdf7477ec5284dfd";
    hash = "sha256-vgoOSkP9+dSqy/O9tmJw2JdtFRptEvM0/tXEK9A6J68=";
  };

  # Upstream groups skills into category directories; map category -> names.
  mattpocockSkillSet = {
    engineering = [
      "ask-matt"
      "code-review"
      "codebase-design"
      "diagnosing-bugs"
      "domain-modeling"
      "grill-with-docs"
      "implement"
      "implement-spec"
      "improve-codebase-architecture"
      "pr"
      "prototype"
      "research"
      "retro"
      "setup-matt-pocock-skills"
      "tdd"
      "to-spec"
      "to-tickets"
      "triage"
      "wayfinder"
      "wizard"
    ];
    in-progress = [
      "chief-of-staff"
      "claude-handoff"
      "loop-me"
      "setup-ts-deep-modules"
      "software-factory"
      "writing-beats"
      "writing-fragments"
      "writing-shape"
    ];
    misc = [
      "git-guardrails-claude-code"
      "migrate-to-shoehorn"
      "scaffold-exercises"
      "setup-pre-commit"
    ];
    productivity = [
      "grill-me"
      "grilling"
      "handoff"
      "teach"
      "to-questionnaire"
      "wait-what"
      "writing-for-agents"
    ];
  };

  awsAgentToolkit = pkgs.fetchFromGitHub {
    owner = "aws";
    repo = "agent-toolkit-for-aws";
    rev = "02982ec6063a56d1f52583273da36a47d846c291";
    hash = "sha256-YJOMBsDmpAvUGrTLFLPPAQmR3ebd4/StBZhsPNyiDog=";
  };

  awsCoreSkills = [
    "amazon-bedrock"
    "aws-ai-ml"
    "aws-amplify"
    "aws-auth"
    "aws-billing-and-cost-management"
    "aws-cdk"
    "aws-cdk-blocks"
    "aws-cloudformation"
    "aws-compute"
    "aws-containers"
    "aws-database"
    "aws-deployment"
    "aws-emulator"
    "aws-iam"
    "aws-investigation"
    "aws-messaging-and-streaming"
    "aws-networking"
    "aws-observability"
    "aws-sdk-js-v3-usage"
    "aws-sdk-python-usage"
    "aws-sdk-swift-usage"
    "aws-secrets-manager"
    "aws-security"
    "aws-serverless"
    "aws-storage"
    "aws-well-architected-review"
    "launch-with-aws"
    "signing-in-to-aws"
  ];

  unifiMcp = pkgs.writeShellApplication {
    name = "unifi-mcp";
    runtimeInputs = [ pkgs.uv ];
    text = ''
      UNIFI_API_KEY="$(op read "''${UNIFI_API_KEY_REF:-op://Private/UniFi API Key/credential}")"
      export UNIFI_API_KEY
      export UNIFI_API_TYPE=local
      export UNIFI_LOCAL_HOST=10.0.54.1
      # Pinned to the console's self-signed cert; re-fetch it if the console regenerates it.
      export UNIFI_LOCAL_CA_FILE=${./unifi-console.pem}
      export UNIFI_LOCAL_TLS_SERVER_NAME=unifi.local
      export UNIFI_READ_ONLY="''${UNIFI_READ_ONLY:-false}"
      exec uvx unifi-mcp-server@0.14.0
    '';
  };

  syncSettings = pkgs.writeShellScript "claude-code-sync-settings" ''
    set -euo pipefail
    PATH=${
      lib.makeBinPath [
        pkgs.jq
        pkgs.coreutils
      ]
    }:$PATH

    target=${lib.escapeShellArg settingsTarget}
    generated=${generatedSettings}
    keys=${lib.escapeShellArg managedKeysFile}

    mkdir -p "$(dirname "$target")"

    # A leftover store symlink from a previous generation is not writable.
    if [ -L "$target" ]; then
      rm -f "$target"
    fi

    # Fall back to the generated file alone if claude's copy is missing or
    # corrupt, rather than failing activation.
    existing=/dev/null
    if [ -f "$target" ] && jq -e . "$target" >/dev/null 2>&1; then
      existing="$target"
    fi

    prev=/dev/null
    if [ -f "$keys" ]; then
      prev="$keys"
    fi

    tmp="$(mktemp "$target.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT

    # Drop keys nix used to manage but no longer does, then let nix-declared
    # values win over runtime ones. Keys claude owns are untouched.
    jq -n \
      --slurpfile existing "$existing" \
      --slurpfile generated "$generated" \
      --slurpfile prev "$prev" \
      '($existing[0] // {}) as $e
       | ($generated[0] // {}) as $g
       | ($prev[0] // []) as $p
       | ($e | delpaths($p | map([.]))) * $g' >"$tmp"

    chmod 644 "$tmp"
    mv -f "$tmp" "$target"
    trap - EXIT

    jq -n --slurpfile generated "$generated" '$generated[0] // {} | keys' >"$keys.tmp"
    mv -f "$keys.tmp" "$keys"
  '';
in
{
  programs.claude-code = {
    enable = true;

    # The Bun-compiled binary ships its own CA store and fails with
    # UNABLE_TO_GET_ISSUER_CERT_LOCALLY; settings.env doesn't reach its TLS
    # context, so wrap the binary itself. version and meta are carried over
    # because the home-manager module gates features on lib.getVersion.
    package = pkgs.symlinkJoin {
      pname = "claude-code-wrapped";
      inherit (pkgs.claude-code) version meta;
      paths = [ pkgs.claude-code ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/claude \
          --set-default NODE_EXTRA_CA_CERTS ${
            if pkgs.stdenv.hostPlatform.isDarwin then
              "/etc/ssl/cert.pem"
            else
              "/etc/ssl/certs/ca-certificates.crt"
          }
      '';
    };

    skills = {
      frontend-design = "${anthropicSkills}/skills/frontend-design";
      security-audit = "${inputs.security-audit-skill}/skills/security-audit";
    }
    // inputs.skills.skills
    // lib.genAttrs [
      "ponytail"
      "ponytail-audit"
      "ponytail-debt"
      "ponytail-gain"
      "ponytail-help"
      "ponytail-review"
    ] (name: "${ponytail}/skills/${name}")
    // lib.concatMapAttrs (
      category: names: lib.genAttrs names (name: "${mattpocockSkills}/skills/${category}/${name}")
    ) mattpocockSkillSet
    // lib.genAttrs awsCoreSkills (name: "${awsAgentToolkit}/plugins/aws-core/skills/${name}");

    mcpServers = {
      unifi = {
        type = "stdio";
        command = lib.getExe unifiMcp;
      };
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
      openboard = {
        type = "stdio";
        command = "${pkgs.openboard}/bin/openboard";
        args = [ "mcp" ];
      };
    };

    settings = {
      model = "opus";
      theme = "dark-daltonized";
      tui = "fullscreen";

      includeCoAuthoredBy = false;
      attribution = {
        commit = "false";
        pr = "false";
        sessionUrl = false;
      };
    };
  };

  # Hand settings.json over to claude as a writable file (see above).
  home.file.${settingsTarget}.enable = lib.mkForce false;

  home.activation.claudeCodeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${syncSettings}
  '';
}
