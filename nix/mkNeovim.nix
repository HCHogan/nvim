{
  pkgs,
  lib,
}: {
  profile,
  plugins,
  configDir,
  devMode ? false,
  extraEnv ? {},
  withRuby ? false,
  withPython3 ? false,
  withNodeJs ? false,
  binName ? "nvim",
  diffbanditPlugin ? null,
}: let
  nvimConfigPkg = pkgs.stdenvNoCC.mkDerivation {
    pname = "hank-nvim-config";
    version = "0.13";
    src = configDir;
    dontBuild = true;
    installPhase = ''
      mkdir -p $out
      cp -r . $out/
    '';
  };

  allPlugins =
    plugins
    ++ lib.optionals (!devMode) [
      {
        plugin = nvimConfigPkg;
        optional = false;
      }
    ];

  # Hermetic startup: strip ~/.config/nvim from rtp so stale files never shadow the Nix store config.
  hermeticLuaRC = ''
    vim.loader.enable()
    vim.g.nix_managed = true
    vim.g.my_profile = "${profile}"
    vim.g.my_config_dir = "${nvimConfigPkg}"
    do
      local std_cfg = vim.fn.stdpath("config")
      vim.opt.rtp:remove(std_cfg)
      vim.opt.rtp:remove(std_cfg .. "/after")
    end
    dofile("${nvimConfigPkg}/init.lua")
  '';

  # Live dev mode: load the repo root directly from $NVIM_DEV_DIR or the current working directory.
  liveDevLuaRC = ''
    vim.loader.enable()
    vim.g.nix_managed = true
    vim.g.my_profile = "${profile}"
    do
      local dev_dir = vim.env.NVIM_DEV_DIR or vim.fn.getcwd()
      local std_cfg = vim.fn.stdpath("config")
      vim.opt.rtp:remove(std_cfg)
      vim.opt.rtp:remove(std_cfg .. "/after")
      vim.opt.rtp:prepend(dev_dir)
      vim.opt.rtp:append(dev_dir .. "/after")
      vim.g.my_config_dir = dev_dir
      dofile(dev_dir .. "/init.lua")
    end
  '';

  envWrapperArgs = lib.concatLists (
    lib.mapAttrsToList (name: value: ["--set" name value]) extraEnv
  );

  wrapped = pkgs.wrapNeovimUnstable pkgs.neovim-unwrapped {
    inherit withRuby withPython3 withNodeJs;
    plugins = allPlugins;
    wrapRc = true;
    # External tools (LSPs, formatters, python, etc.) come from project devshells / host PATH.
    autowrapRuntimeDeps = false;
    luaRcContent =
      if devMode
      then liveDevLuaRC
      else hermeticLuaRC;
    wrapperArgs = envWrapperArgs;
  };
  final =
    if binName == "nvim" && diffbanditPlugin == null
    then wrapped
    else
      pkgs.symlinkJoin {
        name = "${binName}-${pkgs.neovim-unwrapped.version}";
        paths = [wrapped];
        nativeBuildInputs = lib.optionals (diffbanditPlugin != null) [pkgs.makeWrapper];
        meta = (wrapped.meta or {}) // {mainProgram = binName;};
        postBuild =
          lib.optionalString (binName != "nvim") ''
            mv "$out/bin/nvim" "$out/bin/${binName}"
          ''
          + lib.optionalString (diffbanditPlugin != null) ''
            makeWrapper "${diffbanditPlugin}/bin/diffbandit" "$out/bin/diffbandit" \
              --set-default DIFFBANDIT_NVIM "$out/bin/${binName}"
            ln -s diffbandit "$out/bin/git-diffbandit"
          '';
      };
in
  # Consumers (the VS Code extension in nix-config) read the snippets from here, not from the repo layout.
  final.overrideAttrs (old: {
    passthru = (old.passthru or {}) // {snippets = "${nvimConfigPkg}/snippets";};
  })
