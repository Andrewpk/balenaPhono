#!/bin/sh
## balenaPhono/reboot.sh ##
# Asks the balena supervisor to reboot the device. Run nightly by crond.

echo "Nightly reboot: asking the balena supervisor to reboot"
wget -q -O /dev/null -T 30 \
  --header "Content-Type: application/json" --post-data "{}" \
  "$BALENA_SUPERVISOR_ADDRESS/v1/reboot?apikey=$BALENA_SUPERVISOR_API_KEY" ||
  echo "Nightly reboot: the request failed"
