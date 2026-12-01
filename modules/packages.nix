{ config, lib, pkgs, ... }:
let
  # Python 包必须通过 withPackages 挂进解释器，直接列在 systemPackages 里
  # 只会链接到 sw/lib，解释器的 sys.path 看不到。
  pythonEnv = pkgs.python3.withPackages (ps: with ps; [
    numpy
    torch-bin
    torchvision-bin
    jupyterlab
    notebook
    ipython
    matplotlib
    pandas
    tqdm
    transformers
    huggingface-hub
    tokenizers
    safetensors
    jinja2
    regex
  ]);
in
{
  nixpkgs.config.allowUnfree = true;

  # ventoy 1.1.12 被标为 insecure。它只在本机做启动盘，风险可接受。
  nixpkgs.config.permittedInsecurePackages = [ "ventoy-1.1.12" ];

  programs.steam = {
    enable = true;
    # Steam 跑在 32 位容器里，显式指定 CJK 字体，避免 UI 中文显示为方块。
    fontPackages = with pkgs; [
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      wqy_zenhei
    ];
  };
  programs.dconf.enable = true;

  # 允许运行预编译的动态链接程序。VSCodium Remote 的 server 需要它。
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    # 基础工具
    _7zz
    git
    gnumake
    unzip
    ripgrep
    fd
    fzf
    nix-output-monitor
    direnv
    alsa-tools
    alsa-utils
    bmon
    btrfs-progs
    dosfstools
    hdparm
    htop
    fastfetch
    lsof
    man-db
    mtools
    ntfs3g
    ntfsprogs
    tree
    jq
    wget
    rsync
    vim
    neovim

    # 开发工具
    clang
    gcc
    gdb
    cmake
    ninja
    clang-tools
    just
    github-cli
    ruff
    pyright
    platformio-core
    nodejs
    pnpm
    uv
    tmux

    # KDE 应用
    kdePackages.ark
    kdePackages.dolphin
    kdePackages.konsole
    kdePackages.filelight
    kdePackages.gwenview
    kdePackages.kio-admin

    # 桌面
    kitty
    blueman
    fuzzel

    # 图形与媒体
    gimp
    inkscape
    blender
    freecad

    # 国民应用
    qq
    wechat
    vscodium
    firefox
    chromium

    # 代理与网络
    clash-party
    tailscale

    # 游戏。steam 与 steam-run 由 programs.steam 模块安装，勿在此重复，
    # 否则会用不含字体的裸包覆盖模块配置的版本。
    wine
    winetricks

    # 3D 打印
    bambu-studio-bin
    orca-slicer

    # 硬件工具
    i7z
    s-tui
    linuxPackages.turbostat
    hashcat
    john
    wchisp

    # AI 与数据处理
    micromamba
    pythonEnv
    (writeShellScriptBin "python" "exec ${pythonEnv}/bin/python3 \"$@\"")

    # 虚拟化
    qemu
    libguestfs

    # 启动盘工具
    ventoy

    # 输入法
    fcitx5
    fcitx5-gtk
    qt6Packages.fcitx5-qt
    qt6Packages.fcitx5-configtool
  ];
}
