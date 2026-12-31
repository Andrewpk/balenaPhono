# <img src="logo.png" alt="turntable image" width="60" /> balenaPhono
## A turntable phono/AUX/USB network streamer

balenaPhono is a project for Raspberry Pi that takes the audio output from a turntable or any other audio device and creates a shoutcast/icecast network stream. This project is great for anyone looking for a cheap and simple way to play vinyl on [Sonos](https://www.sonos.com/en-us/home) or [Ikea Symfonisk](https://www.ikea.com/us/en/cat/wi-fi-speakers-46194/) speakers.

## Setup

**Start here:** plug the turntable's USB cable into the Pi. Leave the Pi's power off.

Setup takes about 30 minutes, and much of that is waiting for downloads.

You need:
* A Raspberry Pi with wifi or ethernet, and its power supply. A Pi Zero also needs a micro USB to USB-A (OTG) adapter for the turntable.
* A microSD card, 2GB or larger. __Everything on it will be erased.__
* A turntable with USB output, or any other player with a [USB phono preamp](https://www.amazon.com/s?k=usb+phono+preamp) or [USB audio capture card](https://www.amazon.com/s?k=usb+audio+capture+card). The turntable I use: audio-technica [AT-LP60XUSB](https://www.audio-technica.com/en-us/turntables/best-for/new-to-vinyl/at-lp60xusb)
* A free [balenaCloud account](https://dashboard.balena-cloud.com/signup)
* [balenaEtcher](https://etcher.balena.io/) installed on your computer

### Part 1 of 3: Get the Pi running
1. Click this button, choose your exact Pi model as the device type, and create the fleet.

    [![balena deploy button](https://www.balena.io/deploy.svg)](https://dashboard.balena-cloud.com/deploy?repoUrl=https://github.com/Andrewpk/balenaPhono)

2. In your new fleet click __Add device__. Choose _Wifi + Ethernet_ and enter your wifi name and password.
3. Click __Flash__ and write the image to the microSD card with balenaEtcher.
4. Put the card in the Pi and connect the power.

✅ __Done when:__ the Pi shows up in your fleet after a minute or two, and its logs then show `USB sound devices found`.

If the logs show `Waiting for a USB sound device`, unplug the turntable's USB cable and plug it back in.

### Part 2 of 3: Set your timezone
The Pi restarts every night at 4am to keep the stream stable. Without this step that is 4am UTC, which can be in the middle of your evening.

1. Open your device in the balenaCloud dashboard and select _Device Variables_.
2. Click _Add variable_ and name it `TZ`. The value is your timezone from [this list](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones#List), for example `America/Los_Angeles`.

✅ __Done when:__ the logs show `Nightly reboot: hour 4, minute 0` with the correct time after it.

To restart at another hour, add `REBOOT_TIME` with a number from 0 to 23.

### Part 3 of 3: Play a record
1. Copy the device's local IP address from the balenaCloud dashboard.
2. Start a record.
3. Open `http://<device-ip>/phono.mp3` in a browser. Replace `<device-ip>` with the address you copied.

✅ __Done when:__ you hear the record.

### Add it to Sonos
In the Sonos phone app:
1. Go to _Browse > TuneIn > My Radio Stations_.
2. Tap `...` at the top, then _Add New Radio Station_.
3. Enter `http://<device-ip>/phono.mp3` as the streaming URL and `balenaPhono` as the name, then tap _OK_.

<details>
<summary>My Sonos app doesn't have "My Radio Stations"</summary>

These steps are from [TuneIn's help page](https://help.tunein.com/en/support/solutions/articles/151000172376-what-is-a-custom-url-and-how-can-i-add-it-to-sonos-) and haven't been tested with balenaPhono.
1. In the Sonos app, add the _TuneIn (new)_ service and sign in.
2. In the TuneIn phone app, sign in with the same account.
3. In TuneIn go to _Library_, tap the custom URL option and enter `http://<device-ip>/phono.mp3`.
4. While it plays, tap the heart and save it as a favorite station.
5. In the Sonos app, open _TuneIn (new)_ and pick it from your favorites.
</details>

<details>
<summary>I use the unofficial Sonos controller for Linux</summary>

Choose _Player > Play URL_, enter `http://<device-ip>/phono.mp3` and click _OK_.
</details>

---
## Install a new version
1. Install the [balena CLI](https://docs.balena.io/reference/balena-cli/latest/) and run `balena login`. You only do this once.
2. Get the code:

    ```
    git clone https://github.com/Andrewpk/balenaPhono.git
    ```

    If you already have it, run `git pull` in the `balenaPhono` folder instead.
3. In the `balenaPhono` folder, run this with the name of your fleet:

    ```
    balena push <your-fleet-name>
    ```

✅ __Done when:__ a unicorn appears in the terminal. Your Pi then downloads the new version by itself.

---
## Fix a problem
Open your device in the balenaCloud dashboard and look at the logs first.

| What you see | What to do |
|---|---|
| `Waiting for a USB sound device` | Unplug the turntable's USB cable and plug it back in. On a Pi Zero, check that it's in the USB port and not the power port. |
| The wrong sound device is used | Follow the steps below. |
| The stream plays but is silent | Check that the record is playing and that the turntable or preamp is switched on. |
| The Pi restarts at the wrong time | Set `TZ`, see [Part 2](#part-2-of-3-set-your-timezone). |

#### Choose the sound device yourself
1. On the device's page in the balenaCloud dashboard, find _Terminal_, select `balenaPhono` and start a session.
2. Run `arecord -l`.
3. Find your device's card and device numbers. `card 1: ... device 0:` becomes `plughw:1,0`.
4. Add a `DARKICE_DEVICE` device variable with that value.
5. If the sound device isn't USB, also set `BYPASS_DEVICE_CHECK` to `true`.

---
### Available Device Variables:
You only need `TZ`. The defaults work for everything else.

| Variable | Example Value | Note |
|---|---|---|
| BYPASS_DEVICE_CHECK | true | To bypass the automagical DARKICE_DEVICE setup, set this variable to `true` (be sure to also set DARKICE_DEVICE to match your audio hardware.) | 
| REBOOT_TIME | 4 | Default is 4 (reboot every 24 hours at [4:00am](https://github.com/SamEureka/balenaPhono/issues/5) in the timezone set with `TZ`). Acceptable values are 0 through 23 representing the hour you want the device to reboot every day. Darkice audio streams have a tendency to get corrupted after a few days of up time. A small script triggered by cron reboots the host once a day to keep things clean. Looking for a better way... if you have ideas. |
| TZ | `America/Los_Angeles` | Sets the timezone. Look up your timezone [here](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones#List). Default is UTC |
| ICECAST_LOCATION | Interwebs | Where your stream is hosted from or where you are located. |
| ICECAST_ADMIN_EMAIL | balenaAdmin@localhost | Used for the Icecast status page, doesn't need to be real |
| ICECAST_CLIENTS | 10 | How many clients can connect to your stream. Keep it low if you are using a Pi Zero |
| ICECAST_SOURCE_PASSWORD | random | Password used by Darkice to connect to Icecast. You only need to set it if something else also streams to this Icecast server. |
| ICECAST_RELAY_PASSWORD | random | Lets another Icecast server copy your stream. You only need to set it if you use that. |
| ICECAST_ADMIN_NAME | balenaAdmin | Username for logging into the admin portal. |
| ICECAST_ADMIN_PASSWORD | random | Password for the admin portal at `http://<device-ip>/admin/`. To find the random one, look for `Icecast admin login` in the logs after a restart. |
| ICECAST_HOSTNAME | balenaPhono | Hostname for the Icecast server |
| ICECAST_PORT | 80 | Port that Icecast server listens on. |
| ICECAST_MOUNT_POINT | phono.mp3 | The last part of the stream address. Should end in .mp3 for MP3 streams and .ogg for Ogg Vorbis encoding |
| ICECAST_STREAM_NAME | balenaPhono | Name of your stream. |
| ICECAST_STREAM_DESC | A stream from AUX/Phono | Description of your stream. |
| ICECAST_GENRE | Vinyl | The genre of your stream. |
| DARKICE_DURATION | 0 | Duration of the stream in seconds. Set this to 0 to disable. |
| DARKICE_BUFFER_SECONDS | 1 | How many seconds the stream buffers before playing. Minimum value: 1 (seems to work fine) |
| DARKICE_RECONNECT | yes | Automatically re-connect to Icecast |
| DARKICE_DEVICE | plughw:0,0 | Source device for your stream. Very hard to find information on this setting. Try this [man page](http://manpages.ubuntu.com/manpages/bionic/man5/darkice.cfg.5.html). The default setting here worked on a pi zero w. On a pi3 I had to change it to plughw:1,0 Good Luck! |
| DARKICE_SAMPLE_RATE | 44100 | Sample rate of the source audio. You shouldn't need to change this. |
| DARKICE_BITS_PER_SAMPLE | 16 | Bits per sample. You shouldn't need to change this one either. |
| DARKICE_CHANNEL | 2 | How many channels. 2 for stereo... 1 for mono |
| DARKICE_BITRATE_MODE | cbr | Accepts cbr, abr, vbr. Read the [man page](http://manpages.ubuntu.com/manpages/bionic/man5/darkice.cfg.5.html) for more info |
| DARKICE_FORMAT | mp3 | Format of the stream sent to the IceCast2 server. Supported formats are 'mp3', 'vorbis' and 'opus' |
| DARKICE_BITRATE | 320 | Bit rate to encode to in kBits / sec (e.g. 320). Only used when cbr or abr bitrate modes are specified. |
| DARKICE_SERVER | localhost | Icecast server address or url |
| DARKICE_PORT | same as ICECAST_PORT | Icecast port. You only need this when Darkice streams to another Icecast server. |
| DARKICE_PASSWORD | same as ICECAST_SOURCE_PASSWORD | Icecast source password. You only need this when Darkice streams to another Icecast server. |
| DARKICE_MOUNT_POINT | same as ICECAST_MOUNT_POINT | Icecast mount point. You only need this when Darkice streams to another Icecast server. |
| DARKICE_NAME | same as ICECAST_STREAM_NAME | Name of the stream. |

---
## What changed
> [!CAUTION]
> Updated: 5/29/2024
> 
> wifi-connect block has been removed. Please note that wifi-connect in balenaPhono was broken. wifi-connect will not retain your wifi settings between restarts requiring you to go through the setup again after every restart. For a system that restarts every 24 hours... that is no good! I could not find a configuration of wifi-connect that would fix this undesired behavior so I removed it. You will have to setup wifi when you create the device image or [manually later](https://docs.balena.io/reference/OS/network/). I welcome anyone more familiar with balena wifi-connect to fix and create a pull request. For now... no wifi-connect.   

### _*UPDATE! 5.2.1*_:
* Fixes Darkice not reaching Icecast (`connect error [111]` in the logs) on systems where `localhost` is an IPv6 address.

### _*UPDATE! 5.2.0*_:
* The default passwords are gone, because anyone could read them here. Passwords you haven't set yourself are now random. The admin password is in the logs after each start, and stays the same after a restart or an update.
* If something else streams to your Icecast server with the old default password, set `ICECAST_SOURCE_PASSWORD`.

### _*UPDATE! 5.1.0*_:
* The port, password, mount point and stream name only need to be set once, with the `ICECAST_` variables. If you set the `DARKICE_` ones too they still work. If you had only set `ICECAST_MOUNT_POINT`, it now changes the stream address.

### _*UPDATE! 5.0.0*_:
* The image is now about 25MB instead of about 470MB. It uses the official Alpine Linux image, because the old balenalib images no longer get updates.
* There is one container instead of two. The nightly reboot now runs inside the main container.
* All device variables keep their names and defaults. The one format no longer supported is `mp2`.
* USB audio devices that can only record are now found, a second USB audio device no longer breaks the startup, and `BYPASS_DEVICE_CHECK` works without a USB device.
* Icecast and Darkice are restarted if either one stops.

### _*UPDATE! 1/3/2024*_:
* There are breaking changes.
* The stream mount point is now named phono.mp3 by default. You can change it by setting `ICECAST_MOUNT_POINT` to 'your-cool-mount.mp3'. __Existing Sonos Stations and browser bookmarks will need to be updated.__
* I have updated the startup script. It will now attempt to discover your USB Audio device and set the `DARKICE_DEVICE` variable. The detection logic is not :100: accurate, you may need to adjust.
* The rough flow of the detection is: List the USB devices that can record. If `DARKICE_DEVICE` is one of them it is used, otherwise the first one is. There is always one stream, even with several devices. If the detection is flawed, or your sound card isn't USB, set `BYPASS_DEVICE_CHECK` to `true` and set `DARKICE_DEVICE` manually. To see your devices run `arecord -l` in the container's terminal.

---
### Reference:
* [Darkice man page](http://manpages.ubuntu.com/manpages/bionic/man5/darkice.cfg.5.html)
* [Darkice REPO](https://github.com/rafael2k/darkice)
* [Darkice Homepage](http://www.darkice.org/)
* [Icecast Homepage](https://icecast.org/)
* [BalenaBlocks/wifi-connect](https://github.com/balenablocks/wifi-connect)
---
### Credits:
* https://forums.balena.io/t/reboot-balenasound-with-cron/297717/8
* https://github.com/niedfelj/balena-rpi-audio-streaming
* https://www.instructables.com/id/Add-Aux-to-Sonos-Using-Raspberry-Pi/
* Icon made by [Freepik](https://www.freepik.com "Freepik") from [www.flaticon.com](https://www.flaticon.com/ "Flaticon")


