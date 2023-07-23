FROM i386/ubuntu:devel

RUN apt-get -y update
RUN apt-get install -y libx11-dev \
	libxext-dev \
	libc6-dev \
	gcc

# if on i386 there's no need for multilib
#RUN apt-get install -y libc6-dev-i386
#RUN apt-get install -y libx11-6:i386, libxext-dev:i386
#RUN apt-get install -y gcc-multilib

ENV TOMO_IROOT=/opt/tomo
COPY . $TOMO_IROOT
WORKDIR $TOMO_IROOT

# build code
RUN ./utils/tomo-dev.sh build-Linux
ENV PATH="$TOMO_IROOT/Linux/386/bin:${PATH}"

# -c1 is broken
# <https://src.ix.cyb.red/xjix/tomo-el-fuego/tktview?name=c235634a81>
CMD [ "emu", "-r/opt/tomo", "-c0" ]
