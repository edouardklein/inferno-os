#!/dis/sh

#fn start_wm_irc {
#	args := $*
#	domain := ''
#	conn := ''
#	(arg
#		d+	{domain = $arg}
#		a+	{conn = $arg}
#		- $args)
#	db := $home/data/irc/$domain
	# where do we read the user credentials from? factotum, should be. by
	# that logic, this "social" menu should be populated based on your
	# accounts instead of assuming stuff.
#	{
		#mkdir -p $home/data/irc/freenode
		#mount {mntgen} /mnt/irc
		#mount {
		#	ircfs_connect := (-a net!irc.freenode.net!6667)
		#	ircfs_options := (-l $home/data/irc/freenode)
		#	ircfs -d -a $conn -l $db freenode >/chan/wmstdout >[2=1]
		#} /mnt/irc/$domain
		#wmrun wm/irc /mnt/irc/$domain
#	}
#}
