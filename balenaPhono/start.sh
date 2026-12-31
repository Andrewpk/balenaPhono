#!/bin/sh
## balenaPhono/start.sh ##
# Runs Icecast, Darkice and the nightly reboot timer, and restarts any that stop.

cd "$(dirname "$0")" || exit 1
. ./config.sh

# Stop everything when balena stops the container
trap 'trap - TERM INT; kill 0; exit 0' TERM INT

# Run a command forever
keep_running() {
  while true; do
    "$@"
    echo "$1 stopped (exit code $?), restarting it in 5 seconds"
    sleep 5
  done
}

# Containers only see the devices that existed when they started. Point /dev/snd
# at the host's live device list so audio devices can be plugged in at any time.
follow_sound_devices() {
  grep -q ' /dev devtmpfs ' /proc/mounts && return
  mkdir -p /run/hostdev
  if mount -t devtmpfs none /run/hostdev; then
    rm -rf /dev/snd
    ln -s /run/hostdev/snd /dev/snd
  else
    echo "Can't follow sound devices, plug them in before starting"
  fi
}

# List the USB devices that can record, as plughw:<card>,<device>.
# (arecord lists inputs such as turntables, aplay would list outputs.)
usb_inputs() {
  arecord -l 2>/dev/null | grep '^card .*USB' |
    sed -n 's/^card \([0-9]*\):.*, device \([0-9]*\):.*/plughw:\1,\2/p'
}

# Print DARKICE_DEVICE if it is one of the given devices, otherwise the first one
choose_input() {
  for input in "$@"; do
    if [ "${input#plug}" = "${DARKICE_DEVICE#plug}" ]; then
      echo "$DARKICE_DEVICE"
      return
    fi
  done
  echo "$1"
}

follow_sound_devices

# Nightly reboot
if [ -n "$TZ" ] && [ ! -e "/usr/share/zoneinfo/$TZ" ]; then
  echo "Unknown timezone TZ=$TZ, times will be in UTC"
fi
echo "${INCREMENT:-0} ${REBOOT_TIME:-4} * * * sh $PWD/reboot.sh > /proc/1/fd/1 2>&1" > /etc/crontabs/root
echo "Nightly reboot: hour ${REBOOT_TIME:-4}, minute ${INCREMENT:-0}. The time is now $(date)"
keep_running crond -f &

# Icecast
set_passwords /data/admin-password
write_icecast_config /etc/icecast.xml
keep_running icecast -c /etc/icecast.xml &
sleep 2

# Darkice gets realtime priority so other work can't cause skips
priority=""
for try in "chrt -f 4" "nice -n -15"; do
  if $try true 2>/dev/null; then
    priority="$try"
    break
  fi
done
echo "Darkice priority: ${priority:-normal}"

waiting=""
while true; do
  if [ "$BYPASS_DEVICE_CHECK" = "true" ]; then
    device="${DARKICE_DEVICE:-plughw:0,0}"
    echo "Device check bypassed, using $device"
  else
    inputs=$(usb_inputs)
    if [ -z "$inputs" ]; then
      [ -n "$waiting" ] || echo "Waiting for a USB sound device. For other sound cards set DARKICE_DEVICE, and BYPASS_DEVICE_CHECK to true"
      waiting=yes
      sleep 5 & wait $!
      continue
    fi
    waiting=""
    device=$(choose_input $inputs)
    echo "USB sound devices found:" $inputs "- using $device"
  fi

  write_darkice_config /run/darkice.cfg "$device"
  $priority darkice -c /run/darkice.cfg &
  wait $!
  echo "darkice stopped (exit code $?), checking the sound device again in 5 seconds"
  sleep 5 & wait $!
done
