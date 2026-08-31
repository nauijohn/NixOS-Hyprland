{pkgs, ...}: {
  # Extra Portal Configuration
  # Note: xdg-desktop-portal-hyprland is already added automatically via
  # programs.hyprland.portalPackage in packages.nix. We only need to add
  # xdg-desktop-portal-gtk here for file chooser, URI handling, etc.
  # Do NOT add xdg-desktop-portal-wlr — it does not implement OpenURI,
  # which breaks OAuth callbacks (e.g. GitHub Desktop auth).
  xdg.portal = {
    enable = true;
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
    config = {
      common = {
        default = ["hyprland" "gtk"];
        "org.freedesktop.impl.portal.OpenURI" = ["gtk"];
        "org.freedesktop.impl.portal.FileChooser" = ["gtk"];
      };
    };
  };
}
