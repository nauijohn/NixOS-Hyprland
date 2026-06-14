{ config, pkgs, username, ... }:

{
  # System-level service for HDA verb commands (runs as root)
  systemd.services.sound-driver-update = {
    description = "Update sound driver settings on boot";
    after = [ "sound.target" "systemd-udev-settle.service" ];
    wantedBy = [ "multi-user.target" ];

    path = [ pkgs.alsa-tools ]; # Provides hda-verb

    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeShellScript "sound-driver-update" ''
        # Run hda-verb commands with proper NixOS paths
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x7 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x7 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x10 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x10 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x10 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x400 0xe20 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x10 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x400 0xe20 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x22 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x400 0x10 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x22 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x400 0x10 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x52 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x400 0xd191 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x500 0x52 || true
        hda-verb /dev/snd/hwC1D0 0x20 0x400 0xd191 || true
        echo "Sound driver update completed"
      ''}";
      RemainAfterExit = true;
      # Run with root privileges (needed for hda-verb)
      User = "root";
    };
  };

  # User-level service to set default microphone (runs as user in PipeWire session)
  systemd.user.services.set-default-microphone = {
    description = "Set Digital Microphone as default input";
    after = [ "pipewire.service" "wireplumber.service" ];
    wants = [ "pipewire.service" "wireplumber.service" ];
    wantedBy = [ "default.target" ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeShellScript "set-default-mic" ''
        # Wait for PipeWire/WirePlumber to be ready
        sleep 3

        # Find the Digital Microphone device ID
        MIC_ID=$(${pkgs.wireplumber}/bin/wpctl status | \
          grep -i "Digital Microphone" | \
          grep -oP '^\s*\K\d+' | head -1)

        if [ -n "$MIC_ID" ]; then
          # Unmute and set Digital Microphone as default
          ${pkgs.wireplumber}/bin/wpctl set-mute "$MIC_ID" 0 || true
          ${pkgs.wireplumber}/bin/wpctl set-default "$MIC_ID" || true
          echo "Default microphone set to Digital Microphone (ID: $MIC_ID)"
        else
          echo "Warning: Digital Microphone not found"
        fi
      ''}";
      RemainAfterExit = true;
    };
  };
}
