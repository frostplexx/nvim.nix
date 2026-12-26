{ config, lib, pkgs, ... }:
let
  pluginDir = ../plugins;
  pluginFiles = builtins.readDir pluginDir;

  inputPluginNames = builtins.attrNames config.nvim-lib.neovimPlugins;

  luaPluginNames = lib.pipe pluginFiles [
    builtins.attrNames
    (builtins.filter (file: lib.hasSuffix ".lua" file))
    (map (file: lib.removeSuffix ".lua" file))
  ];

  pluginNames = lib.unique (inputPluginNames ++ luaPluginNames);

  luaFor =
    name:
    let
      file = "${name}.lua";
    in
    if (pluginFiles.${file} or null) == "regular" then
      builtins.readFile (pluginDir + "/${file}")
    else
      null;

  specOverrides = {
    lzn.lazy = false;
    plenary.lazy = false;
    "friendly-snippets".lazy = false;
    treesitter = {
      pname = "treesitter";
      data = pkgs.vimPlugins.nvim-treesitter.withPlugins (
        plugins: with plugins; [
          bash
          c
          cpp
          css
          fish
          go
          html
          javascript
          json
          just
          lua
          markdown
          markdown_inline
          nix
          python
          query
          rust
          toml
          tsx
          typescript
          vim
          vimdoc
          yaml
        ]
      );
    };
    "blink-cmp" = {
      pname = "blink-cmp";
      data = pkgs.vimPlugins.blink-cmp;
    };
    "blink-pairs" = {
      pname = "blink-pairs";
      data = pkgs.vimPlugins.blink-pairs;
    };
    "blink-lib" = {
      pname = "blink-lib";
      data = pkgs.vimPlugins.blink-lib;
      lazy = false;
    };
  };

  runtimePackageNames = {
    lspconfig = [
      "bash-language-server"
      "cargo"
      "clang-tools"
      "fish-lsp"
      "go"
      "gopls"
      "just-lsp"
      "lua-language-server"
      "marksman"
      "nixd"
      "nixfmt"
      "pyright"
      "rust-analyzer"
      "rustc"
      "rustfmt"
      "typescript-language-server"
      "vscode-css-languageserver"
      "vscode-html-languageserver"
      "vscode-json-languageserver"
      "yaml-language-server"
    ];
    mini = [
      "git"
      "fortune"
      "ripgrep"
      "fd"
    ];
    nvim-lint = [
      "deadnix"
      "eslint"
      "fish"
      "golangci-lint"
      "jq"
      "markdownlint-cli"
      "ruff"
      "selene"
      "shellcheck"
      "statix"
      "yamllint"
    ];
    # The health check requires the CLI, though the parsers come from nix.
    treesitter = [
      "tree-sitter"
    ];
    yazi = [
      "yazi"
    ];
  };

  # nixd calls ParseCommandLineOptions with the pre-LLVM-23 argument order.
  packageOverrides = {
    nixd = pkgs.nixd.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ../patches/nixd-llvm23.patch ];
    });
  };

  packagesFor =
    names:
    map (
      name:
      packageOverrides.${name} or (lib.getAttrFromPath (lib.splitString "." name) pkgs)
    ) names;

  registrationFor =
    name: lua: /* lua */ ''
      do
        local pname = ${builtins.toJSON name}
        local spec = (function(pname)
      ${lua}
        end)(pname)
        spec[1] = pname
        local user_after = spec.after
        local setup = spec.setup
        spec.setup = nil
        spec.after = function()
          if setup ~= false then
            local modname = type(setup) == "string" and setup or pname
            local ok, mod = pcall(require, modname)
            if ok and type(mod) == "table" and type(mod.setup) == "function" then
              mod.setup {}
            end
          end
          if user_after then user_after() end
        end
        table.insert(specs, spec)
      end
    '';

  # One `lz.n.load` call for every spec: each call re-runs handler init and
  # post-load hooks, which costs ~1.5ms per plugin.
  registrations = /* lua */ ''
    do
      local specs = {}
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList registrationFor (
        lib.filterAttrs (_: lua: lua != null) (lib.genAttrs pluginNames luaFor)
      )
    )}
      require("lz.n").load(specs)
    end
  '';

  mkSpec =
    name:
    let
      override = specOverrides.${name} or { };
      runtimePkgs = packagesFor (runtimePackageNames.${name} or [ ]);
    in
    {
      data = override.data or config.nvim-lib.neovimPlugins.${name};
      lazy = true;
    }
    // lib.optionalAttrs (runtimePkgs != [ ]) { inherit runtimePkgs; }
    // override;
in
{
  config.specs = lib.genAttrs pluginNames mkSpec // {
    lz-n-load = {
      data = null;
      config = registrations;
    };
  };
}
