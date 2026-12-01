{ pkgs, ... }:
let
  marketplaceExtensions = pkgs.vscode-utils.extensionsFromVscodeMarketplace [
    {
      name = "swift-vscode";
      publisher = "swiftlang";
      version = "2.16.7";
      sha256 = "1krzmz2s2l4bwpvp4msjf6pwqfha11a21bpwq942lhx3zbgvh0d6";
    }
    {
      name = "kiro-for-vscode";
      publisher = "kiro";
      version = "1.5.0";
      arch = "darwin-arm64";
      sha256 = "1ahj2akb2my8i8aavk0b302fss4ik0q0y7k7w96g5ippc1qbyjg6";
    }
  ];
in
{
  programs.vscode = {
    enable = true;
    package = pkgs.vscode;

    mutableExtensionsDir = true;
    profiles.default = {
      enableUpdateCheck = true;
      enableExtensionUpdateCheck = true;

      extensions =
        (with pkgs.vscode-extensions; [
          bbenoist.nix
          catppuccin.catppuccin-vsc
          catppuccin.catppuccin-vsc-icons
          hashicorp.terraform
          llvm-vs-code-extensions.lldb-dap
          ms-azuretools.vscode-containers
          ms-azuretools.vscode-docker
          ms-python.python
          golang.go
          redhat.vscode-yaml
          ms-kubernetes-tools.vscode-kubernetes-tools
          anthropic.claude-code
          ms-vscode-remote.remote-ssh
          ms-vscode.cpptools-extension-pack
          tamasfe.even-better-toml
          ms-vscode.cmake-tools
          ms-vscode-remote.remote-containers
        ])
        ++ marketplaceExtensions;

      userSettings = {
        "extensions.autoUpdate" = "on";
        "security.workspace.trust.untrustedFiles" = "open";

        # Appearance
        "workbench.colorTheme" = "Catppuccin Mocha";
        "workbench.iconTheme" = "catppuccin-mocha";
        "workbench.startupEditor" = "none";
        "workbench.editor.empty.hint" = "hidden";
        "window.density.layout" = "compact";

        # Editor
        # Fallbacks for the Windows machine, which gets these via Settings Sync
        "editor.fontFamily" = "'B612 Mono', Consolas, monospace";
        "editor.fontSize" = 18;
        "editor.fontWeight" = "500";
        "editor.fontLigatures" = true;
        "editor.fontVariations" = false;
        "editor.cursorStyle" = "block";
        "editor.tabSize" = 2;
        "editor.detectIndentation" = false;
        "diffEditor.ignoreTrimWhitespace" = false;
        "files.autoSave" = "afterDelay";

        # Terminal
        "terminal.integrated.fontFamily" = "'B612 Mono', Consolas, monospace";
        "terminal.integrated.fontSize" = 15;
        "terminal.integrated.fontWeight" = "600";
        "terminal.integrated.scrollback" = 10000;
        "terminal.integrated.suggest.enabled" = false;
        "terminal.integrated.defaultProfile.linux" = "zsh";

        # AI: Copilot and built-in chat fully off; Claude Code stays.
        # Per-language keys are explicit so stale Windows overrides can't re-enable it.
        "chat.disableAIFeatures" = true;
        "chat.commandCenter.enabled" = false;
        "chat.agent.enabled" = false;
        "editor.inlineSuggest.enabled" = false;
        "github.copilot.enable" = {
          "*" = false;
          plaintext = false;
          markdown = false;
          yaml = false;
          rust = false;
          python = false;
        };
        "github.copilot.editor.enableAutoCompletions" = false;
        "github.copilot.nextEditSuggestions.enabled" = false;
        "claudeCode.preferredLocation" = "panel";
        "claudeCode.hideOnboarding" = true;

        # Git / explorer
        "git.autofetch" = true;
        "git.confirmSync" = false;
        "git.ignoreRebaseWarning" = true;
        "explorer.confirmDelete" = false;
        "explorer.confirmPasteNative" = false;
        "explorer.confirmDragAndDrop" = false;

        # Remote SSH
        "remote.SSH.remotePlatform" = {
          morpheus = "linux";
          hhbox = "linux";
        };

        # Languages / tooling
        "redhat.telemetry.enabled" = false;
        "go.toolsManagement.autoUpdate" = true;
        "terraform.codelens.referenceCount" = true;
        "terraform.experimentalFeatures.validateOnSave" = true;
        "cmake.configureOnOpen" = false;
        "docker.extension.enableComposeLanguageServer" = false;
        "vs-kubernetes"."vs-kubernetes.crd-code-completion" = "enabled";
        "files.associations"."*.hujson" = "jsonc";
        "[markdown]"."diffEditor.ignoreTrimWhitespace" = true;
        "[github-actions-workflow]"."editor.defaultFormatter" = "redhat.vscode-yaml";
        "[dockercompose]" = {
          "editor.insertSpaces" = true;
          "editor.tabSize" = 2;
          "editor.autoIndent" = "advanced";
          "editor.quickSuggestions" = {
            other = true;
            comments = false;
            strings = true;
          };
          "editor.defaultFormatter" = "redhat.vscode-yaml";
        };
        "yaml.disableSchemaDetection" = [
          "**/docker-compose.yml"
          "**/docker-compose.yaml"
          "**/docker-compose.*.yml"
          "**/docker-compose.*.yaml"
          "**/compose.yml"
          "**/compose.yaml"
          "**/compose.*.yml"
          "**/compose.*.yaml"
          "**/.github/workflows/*.yml"
          "**/.github/workflows/*.yaml"
          "**/.gitea/workflows/*.yml"
          "**/.gitea/workflows/*.yaml"
          "**/.forgejo/workflows/*.yml"
          "**/.forgejo/workflows/*.yaml"
        ];
      };
    };
  };

  home.file."Applications/Visual Studio Code.app".source =
    "${pkgs.vscode}/Applications/Visual Studio Code.app";
}
