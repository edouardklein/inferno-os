# start inferno with remote fs (unauthenticated)
# inferno fs server should do:
#    styxlisten -A 'tcp!*!styx' export /
mount -A tcp!192.168.23.8!6666 /
cd /usr/miller
sh -i
