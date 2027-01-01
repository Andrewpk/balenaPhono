## balenaPhono/config.sh ##
# Writes the Icecast and Darkice config files. Every value comes from a balena
# device variable, or from the default next to it when the variable isn't set.
# Call set_passwords first, passwords have no default.

# Escape the characters that have a special meaning in XML
xml() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

random_password() {
  tr -dc 'a-zA-Z0-9' < /dev/urandom | head -c 16
}

# set_passwords <file>
# Make a random password for each one that isn't set. The admin password is kept
# in the file so it stays the same after a restart or an update.
set_passwords() {
  : "${ICECAST_SOURCE_PASSWORD:=${DARKICE_PASSWORD:-$(random_password)}}"
  : "${ICECAST_RELAY_PASSWORD:=$(random_password)}"
  [ -z "$ICECAST_ADMIN_PASSWORD" ] || return 0

  ICECAST_ADMIN_PASSWORD=$(cat "$1" 2>/dev/null)
  if [ -z "$ICECAST_ADMIN_PASSWORD" ]; then
    ICECAST_ADMIN_PASSWORD=$(random_password)
    (umask 077 && echo "$ICECAST_ADMIN_PASSWORD" > "$1") ||
      echo "Can't save the admin password, it will change at the next start"
  fi
  echo "Icecast admin login: ${ICECAST_ADMIN_NAME:-balenaAdmin}, password: $ICECAST_ADMIN_PASSWORD"
}

# write_icecast_config <file>
write_icecast_config() {
  mount_point="${ICECAST_MOUNT_POINT:-phono.mp3}"
  cat > "$1" <<EOF
<icecast>
    <location>$(xml "${ICECAST_LOCATION:-Interwebs}")</location>
    <admin>$(xml "${ICECAST_ADMIN_EMAIL:-balenaAdmin@localhost}")</admin>
    <hostname>$(xml "${ICECAST_HOSTNAME:-balenaPhono}")</hostname>

    <limits>
        <clients>$(xml "${ICECAST_CLIENTS:-10}")</clients>
        <sources>2</sources>
        <queue-size>524288</queue-size>
        <client-timeout>30</client-timeout>
        <header-timeout>15</header-timeout>
        <source-timeout>10</source-timeout>
        <!-- No burst: players start slower but the delay stays short -->
        <burst-on-connect>0</burst-on-connect>
        <burst-size>0</burst-size>
    </limits>

    <authentication>
        <source-password>$(xml "$ICECAST_SOURCE_PASSWORD")</source-password>
        <relay-password>$(xml "$ICECAST_RELAY_PASSWORD")</relay-password>
        <admin-user>$(xml "${ICECAST_ADMIN_NAME:-balenaAdmin}")</admin-user>
        <admin-password>$(xml "$ICECAST_ADMIN_PASSWORD")</admin-password>
    </authentication>

    <listen-socket>
        <port>$(xml "${ICECAST_PORT:-80}")</port>
        <shoutcast-mount>/$(xml "${mount_point#/}")</shoutcast-mount>
    </listen-socket>

    <http-headers>
        <header name="Access-Control-Allow-Origin" value="*" />
    </http-headers>

    <mount type="default">
        <public>0</public>
        <stream-name>$(xml "${ICECAST_STREAM_NAME:-balenaPhono}")</stream-name>
        <stream-description>$(xml "${ICECAST_STREAM_DESC:-A stream from AUX/Phono}")</stream-description>
        <genre>$(xml "${ICECAST_GENRE:-Vinyl}")</genre>
    </mount>

    <fileserve>1</fileserve>

    <paths>
        <basedir>/usr/share/icecast</basedir>
        <logdir>/var/log/icecast</logdir>
        <webroot>/usr/share/icecast/web</webroot>
        <adminroot>/usr/share/icecast/admin</adminroot>
        <alias source="/" destination="/status.xsl"/>
    </paths>

    <!-- "-" logs to the balena console instead of the SD card -->
    <logging>
        <accesslog>-</accesslog>
        <errorlog>-</errorlog>
        <loglevel>3</loglevel>
    </logging>

    <security>
        <chroot>0</chroot>
        <changeowner>
            <user>icecast</user>
            <group>icecast</group>
        </changeowner>
    </security>
</icecast>
EOF
}

# write_darkice_config <file> <sound device>
# Darkice has to match Icecast, so it uses the Icecast settings unless a DARKICE_
# variable overrides them.
write_darkice_config() {
  mount_point="${DARKICE_MOUNT_POINT:-${ICECAST_MOUNT_POINT:-phono.mp3}}"
  # Icecast only listens on IPv4. "localhost" can also mean the IPv6 address ::1,
  # and Darkice doesn't try a second address when the first one fails.
  server="${DARKICE_SERVER:-localhost}"
  [ "$server" != "localhost" ] || server=127.0.0.1
  cat > "$1" <<EOF
[general]
duration = ${DARKICE_DURATION:-0}
bufferSecs = ${DARKICE_BUFFER_SECONDS:-1}
reconnect = ${DARKICE_RECONNECT:-yes}
# Must stay off: Darkice's own realtime code crashes on Alpine (musl).
# start.sh sets the priority with chrt instead.
realtime = no

[input]
device = $2
sampleRate = ${DARKICE_SAMPLE_RATE:-44100}
bitsPerSample = ${DARKICE_BITS_PER_SAMPLE:-16}
channel = ${DARKICE_CHANNEL:-2}

[icecast2-0]
bitrateMode = ${DARKICE_BITRATE_MODE:-cbr}
format = ${DARKICE_FORMAT:-mp3}
bitrate = ${DARKICE_BITRATE:-320}
server = $server
port = ${DARKICE_PORT:-${ICECAST_PORT:-80}}
password = ${DARKICE_PASSWORD:-$ICECAST_SOURCE_PASSWORD}
mountPoint = ${mount_point#/}
name = ${DARKICE_NAME:-${ICECAST_STREAM_NAME:-balenaPhono}}
EOF
}
