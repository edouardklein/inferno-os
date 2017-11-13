#!/bin/sh

# gain permissions firstly
adb root
adb remount

echo "This script will automatically modify your hardware! Use with caution!"
echo "After running this script, your phone should automatically boot into Inferno, if you have /data/inferno installed"
echo "If you do not wish to take this step, press Ctrl-C in the next 10 seconds"
echo "Waiting 5 seconds..."
sleep 5
echo "Going for it!"
echo Grabbing the current boot image...
# we assume that boot.img is ready in /data/boot.img. Don't know
# where to get it from manually, but we'll figure it out.
adb pull /data/boot.img work-e4/boot.img

echo Pushing the startup script
# changed original from "mount -o remount,rw /system" to
# "mount -o rw,remount /system". Not sure why remount,rw wouldn't work
adb shell "mount -o rw,remount /system"
adb push ./inferno.sh /system/bin/inferno.sh

echo Pushing the boot chooser
adb push ./bootpicker/picker /data/picker

echo Pushing the audio libraries
adb push audio/libaudioflinger_inferno.so /system/lib/
adb push audio/libinfernoaudio.so /system/lib

echo Pushing the custom mediaserver
adb push audio/mediaserver-inferno /system/bin

echo Unpacking, modifying, and repacking the boot image
cd work-e4
# need to gain permission to run script
sudo ../unpack-bootimg.pl boot.img
sudo cp ../init.rc boot.img-ramdisk/init.rc
sudo ../repack-bootimg.pl boot.img-kernel.gz boot.img-ramdisk boot-inferno.img

echo Rebooting into the bootloader
adb reboot-bootloader
echo Flashing the ROM
fastboot flash boot boot-inferno.img

echo Cleaning up. Will leave boot-inferno.img just in case.
rm -r boot.img*
