FROM i386/ubuntu

RUN apt-get -y update
RUN apt-get install -y libx11-dev libxext-dev libxt-dev libc6-dev gcc libfontconfig1-dev unzip

# if on i386 there's no need for multilib
#RUN apt-get install -y libc6-dev-i386
#RUN apt-get install -y libx11-6:i386, libxext-dev:i386
#RUN apt-get install -y gcc-multilib

ENV TOMO_IROOT=/opt/tomo

# build p9p
ADD https://github.com/9fans/plan9port/archive/master.zip /usr/local/port.zip
WORKDIR /usr/local
RUN unzip port.zip && mv plan9port-master plan9 && rm port.zip
WORKDIR /usr/local/plan9
RUN ./INSTALL

# build emu
COPY . $TOMO_IROOT
WORKDIR $TOMO_IROOT
RUN ./utils/tomo-dev.sh build-Linux

# set envs
ENV PLAN9="/usr/local/plan9"
ENV PATH="$TOMO_IROOT/Linux/386/bin:${PATH}:$PLAN9/bin"

# -c1 is broken
# <https://src.ix.cyb.red/xjix/tomo-el-fuego/tktview?name=c235634a81>
CMD [ "emu", "-r/opt/tomo", "-c0" ]
