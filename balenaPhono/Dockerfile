## balenaPhono/Dockerfile ##

# Official Alpine image. It is tiny, still gets updates and covers every Pi
# (armv6, armv7 and arm64).
FROM alpine:3.23 AS build

RUN apk add --no-cache alsa-utils util-linux-misc \
  g++ make alsa-lib-dev lame-dev libvorbis-dev opus-dev

# Darkice is compiled here because Alpine's package often crashes when it
# starts: its encoder thread reads its own thread id before musl has stored it.
# The sed line is the fix made upstream in Darkice 1.8. Once Alpine ships 1.8 or
# later this can be replaced with "apk add darkice".
WORKDIR /build
RUN wget -O darkice.tar.gz https://github.com/rafael2k/darkice/releases/download/v1.5/darkice-1.5.tar.gz && \
  echo "18b4c4573a7ccfe09c1094eb5798159e2a9892106ea62d753933f6f2a746058e  darkice.tar.gz" | sha256sum -c && \
  tar xzf darkice.tar.gz --strip-components=1 && \
  sed -i '/pthread_[gs]etschedparam/s/threadData->thread/pthread_self()/' src/MultiThreadedConnector.cpp && \
  ./configure --with-alsa --with-lame --with-vorbis --with-opus \
    CXXFLAGS="-O2 -include cstdint" LDFLAGS="-s -static-libstdc++ -static-libgcc" && \
  make

FROM alpine:3.23

RUN apk add --no-cache icecast tzdata alsa-lib lame-libs libvorbis opus

COPY --from=build /build/src/darkice /usr/bin/darkice
# arecord and aplay are the same program, it checks which name it was run as.
# Copying just these two programs saves about 7MB over installing the packages.
COPY --from=build /usr/bin/aplay /usr/bin/arecord
COPY --from=build /usr/bin/chrt /usr/bin/chrt

COPY mime.types /etc/mime.types
COPY *.sh /balenaPhono/

CMD ["sh", "/balenaPhono/start.sh"]
