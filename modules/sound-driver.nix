{ config, pkgs, username, ... }:

let
  hdaVerb = "${pkgs.alsa-tools}/bin/hda-verb";

  # Wake the ALC298 amp (vendor coefficient init on node 0x20) AND unmute the
  # internal speaker pin 0x17 — the coefficient init alone leaves 0x17 muted,
  # which is why the laptop speakers stayed silent. Shared by the boot service
  # and the resume-from-suspend hook (the amp resets across suspend).
  soundInit = pkgs.writeShellScript "sound-driver-update" ''
    C=/dev/snd/hwC1D0
    # wait for the codec device to appear (boot/resume race)
    for _ in $(seq 1 20); do [ -e "$C" ] && break; sleep 0.5; done

    # ALC298 vendor amp coefficient init
    ${hdaVerb} $C 0x20 0x500 0x7 || true
    ${hdaVerb} $C 0x20 0x500 0x7 || true
    ${hdaVerb} $C 0x20 0x500 0x10 || true
    ${hdaVerb} $C 0x20 0x500 0x10 || true
    ${hdaVerb} $C 0x20 0x500 0x10 || true
    ${hdaVerb} $C 0x20 0x400 0xe20 || true
    ${hdaVerb} $C 0x20 0x500 0x10 || true
    ${hdaVerb} $C 0x20 0x400 0xe20 || true
    ${hdaVerb} $C 0x20 0x500 0x22 || true
    ${hdaVerb} $C 0x20 0x400 0x10 || true
    ${hdaVerb} $C 0x20 0x500 0x22 || true
    ${hdaVerb} $C 0x20 0x400 0x10 || true
    ${hdaVerb} $C 0x20 0x500 0x52 || true
    ${hdaVerb} $C 0x20 0x400 0xd191 || true
    ${hdaVerb} $C 0x20 0x500 0x52 || true
    ${hdaVerb} $C 0x20 0x400 0xd191 || true

    # Unmute the internal speaker pin 0x17 + speaker mixer node 0x03
    ${hdaVerb} $C 0x17 0x707 0x40 || true   # pin 0x17: enable OUT
    ${hdaVerb} $C 0x17 0x300 0xb000 || true # pin 0x17 out-amp: unmute L+R
    ${hdaVerb} $C 0x03 0x300 0xb07a || true # node 0x03 Speaker vol: unmute L+R

    echo "Sound driver update completed"
  '';
in
{
  # System-level service for HDA verb commands (runs as root)
  systemd.services.sound-driver-update = {
    description = "Update sound driver settings on boot";
    after = [ "sound.target" "systemd-udev-settle.service" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${soundInit}";
      RemainAfterExit = true;
      # Run with root privileges (needed for hda-verb)
      User = "root";
    };
  };

  # Re-apply after resume from suspend (amp coefficients reset on suspend).
  powerManagement.resumeCommands = "${soundInit}";

  # Audio output toggle: the Razer Blade has a single combo jack whose
  # headphone-detect is broken under SOF, so auto-switching never happens.
  # This flips the analog output between SPEAKERS (pin 0x17) and HEADPHONES
  # (pin 0x21) by toggling the codec pin mutes. Bound to SUPER+ALT+A.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "audio-toggle" ''
      C=/dev/snd/hwC1D0
      state=$(${pkgs.gnugrep}/bin/grep -A4 '^Node 0x17 ' /proc/asound/card1/codec#0 | ${pkgs.gnugrep}/bin/grep -m1 'Amp-Out vals')
      case "$state" in
        *0x80*)   # speaker muted => on headphones => switch to SPEAKERS
          ${hdaVerb} $C 0x17 0x300 0xb000
          ${hdaVerb} $C 0x21 0x300 0xb080
          echo Speakers ;;
        *)        # speaker active => switch to HEADPHONES
          ${hdaVerb} $C 0x21 0x300 0xb000
          ${hdaVerb} $C 0x17 0x300 0xb080
          echo Headphones ;;
      esac
    '')
  ];

  # Let the audio-toggle keybind run hda-verb without a password prompt.
  security.sudo.extraRules = [{
    users = [ "${username}" ];
    commands = [{
      command = "/run/current-system/sw/bin/audio-toggle";
      options = [ "NOPASSWD" ];
    }];
  }];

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
