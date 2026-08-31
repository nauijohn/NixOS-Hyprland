{ pkgs
, inputs
, host
, ...
}: {

  services.power-profiles-daemon.enable = true;

  # Enable Flatpak
  services.flatpak.enable = true;

  programs = {
    hyprland = {
      enable = true;
      withUWSM = false;
      package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
      portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;

      #portalPackage = pkgs.xdg-desktop-portal-hyprland; # xdph none git
      xwayland.enable = true;
    };
    zsh.enable = true;
    firefox.enable = false;
    waybar.enable = false; #started by Hyprland dotfiles. Enabling causes two waybars
    hyprlock.enable = true;
    dconf.enable = true;
    seahorse.enable = true;
    fuse.userAllowOther = true;
    mtr.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    git.enable = true;
    tmux.enable = true;
    nm-applet.indicator = true;
    neovim = {
      enable = true;
      defaultEditor = false;
    };

    thunar.enable = true;
    thunar.plugins = with pkgs; [
      xfce4-exo
      mousepad
      thunar-archive-plugin
      thunar-volman
      tumbler
    ];
  };
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    gsettings-desktop-schemas # provides org.gnome.desktop.interface schema (font-name) for GTK4/portal
    alejandra
    onefetch
    atop
    go #needed for waybar-weather compile 

    # Update flkake script
    (pkgs.writeShellScriptBin "update" ''
      cd ~/NixOS-Hyprland
      nh os switch -u -H ${host} .
    '')

    # Rebuild flkake script
    (pkgs.writeShellScriptBin "rebuild" ''
      cd ~/NixOS-Hyprland
      nh os switch -H ${host} .
    '')

    # clean up old generations
    (writeShellScriptBin "ncg" ''
      nix-collect-garbage --delete-old && sudo nix-collect-garbage -d && sudo /run/current-system/bin/switch-to-configuration boot
    '')

    # Hyprland Stuff
    hypridle
    hyprpolkitagent
    pyprland
    #uwsm
    hyprlang
    hyprshot
    hyprcursor
    mesa
    nwg-displays
    nwg-look
    waypaper
    waybar
    waybar-weather
    hyprland-qt-support # for hyprland-qt-support

    #  Apps
    power-profiles-daemon
    loupe
    appimage-run
    bc
    brightnessctl
    (btop.override {
      cudaSupport = true;
      rocmSupport = true;
    })
    bottom
    baobab
    btrfs-progs
    cmatrix
    distrobox
    dua
    duf
    cava
    cargo
    clang
    cmake
    cliphist
    cpufrequtils
    curl
    dysk
    eog
    eza
    findutils
    figlet
    ffmpeg
    fd
    feh
    file-roller
    glib # for gsettings to work
    gsettings-qt
    git
    google-chrome
    gnome-system-monitor
    fastfetch
    jq
    gcc
    git
    gnumake
    grim
    grimblast
    gtk-engine-murrine # for gtk themes
    inxi
    imagemagick
    killall
    kdePackages.qt6ct
    kdePackages.qtwayland
    kdePackages.qtstyleplugin-kvantum # kvantum
    lazydocker
    lazygit
    libappindicator
    libnotify
    libsForQt5.qtstyleplugin-kvantum # kvantum
    libsForQt5.qt5ct
    (mpv.override { scripts = [ mpvScripts.mpris ]; }) # with tray
    nvtopPackages.full
    openssl # required by Rainbow borders
    pciutils
    networkmanagerapplet
    #nitrogen
    #nvtopPackages.full
    pamixer
    pavucontrol
    playerctl
    #polkit
    # polkit_gnome
    kdePackages.polkit-kde-agent-1
    # qt6ct
    #qt6.qtwayland
    #qt6Packages.qtstyleplugin-kvantum # kvantum
    # gsettings-qt
    rofi
    slurp
    swappy
    serie #git cli tool
    swaynotificationcenter
    # `swww` was renamed to `awww` in nixpkgs 26.11 (v0.12.1), and its binaries
    # became `awww`/`awww-daemon`. Hyprland autostart + the wallpaper scripts all
    # call `swww`/`swww-daemon`, so expose those names alongside the new ones.
    (symlinkJoin {
      name = "swww-compat";
      paths = [ awww ];
      postBuild = ''
        ln -s $out/bin/awww $out/bin/swww
        ln -s $out/bin/awww-daemon $out/bin/swww-daemon
      '';
    })
    unzip
    wallust
    wdisplays
    wl-clipboard
    wlr-randr
    wlogout
    wget
    xarchiver
    yad
    yazi
    xdg-user-dirs #needed for copy.sh 
    yt-dlp

    (inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default)
    (inputs.ags.packages.${pkgs.stdenv.hostPlatform.system}.default)

    # Utils
    #browsr # file browser   # Fails python build 11/14/2025
    ctop # container top
    erdtree # great tree util run: erd
    frogmouth # cli markdown renderer A
    lstr # another tree util
    lolcat
    lsd # ls replacement util
    macchina # fetch tool
    mcat # show images in terminal
    mdcat # Markdown tool
    parallel-disk-usage # fast disk space tool run: pdu
    pik # Interactive process killer
    oh-my-posh
    ncdu # disk usage tool
    ncftp
    netop # network mon tool run: sudo netop
    ripgrep
    socat
    starship
    trippy # trace tool like mtr  run  sudo trip host/IP
    tldr
    tuptime # better uptime tool
    ugrep
    unrar
    v4l-utils
    obs-studio
    zoxide

    # Hardware related
    alsa-tools # includes hda-verb for audio configuration
    atop # monitoring tool
    bandwhich # network monitor run with sudo
    caligula # burn ISOs at cli FAST
    cpufetch
    cpuid
    cpu-x
    cyme #list USB devices - very handy
    gdu # Dusk usage
    glances # system monitor tool
    gping # Graphical ping tool
    htop # system monitor tool
    hyfetch
    ipfetch
    pfetch
    smartmontools
    lm_sensors
    mission-center

    # Development related
    luarocks
    nh

    # Internet
    discord

    # Virtuaizaiton
    virt-viewer
    libvirt

    # Video
    vlc

    # Terminals
    kitty
    wezterm

    firefox
    alacritty
    vscode
    jetbrains-toolbox
    # github-desktop
    docker
    (inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default)
    postman
    github-cli
  ];
  environment.variables = {
    JAKOS_NIXOS_VERSION = "0.0.5";
    JAKOS = "true";
  };

  # Expose the GSettings schemas (org.gnome.desktop.interface, etc.) on a bare
  # Hyprland WM. nixpkgs ships these under share/gsettings-schemas/<name>/, which
  # isn't on XDG_DATA_DIRS by default, so `gsettings` and xdg-desktop-portal can't
  # find them — that's why GTK4/Wayland apps ignored the font set via nwg-look.
  # NixOS concatenates this with the default XDG_DATA_DIRS, so nothing is clobbered.
  environment.sessionVariables.XDG_DATA_DIRS = [
    "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
  ];
}
