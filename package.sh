#!/dis/sh

load std
load expr

subfn last {
    for piece in $* {
        result = $piece
    }
}

subfn splitpath {
    pieces = ${split '/' $*}
    dirpieces = ()
    l = $#pieces
    i = 1
    for piece in $pieces {
        if {! ~ $i $l} {
            dirpieces = $dirpieces $piece
        }
        i = ${expr $i 1 +}
    }
    dirpath = ${join '/' $dirpieces}
    # Add a leading separator if required.
    if {~ $* '/*'} {
        dirpath = '/'^$dirpath
    }
    result = $dirpath $piece
}

subfn isdir {
    arg = ${index 1 $*}
    res = `{ls -l -d $arg}  # <-- for syntax highlighting `

    if {~ $#res 0} {
        result = -1     # not found
    } {~ $res 'd*'} {
        result = 1      # directory
    } {
        result = 0      # file
    }
}

subfn install {
    (fname installpath) = $*
    (dir name) = ${splitpath $fname}
    destdir = $installpath^'/'^$dir
    destpath = $destdir^'/'^$name

    if {~ $opt_dryrun 1} {
        echo $fname ' -> ' $destpath
    } {
        mkdir -p $destdir
        d = ${isdir $fname}
        if {~ $d 1} {
            cp -r $fname $destpath
        } {~ $d 0} {
            cp $fname $destpath
        } {
            # Assume that non-existent source paths are directories to be created.
            mkdir $destpath
        }
    }
}

args = $*

opt_wm = opt_draw = opt_tk = opt_dryrun = opt_help = 0
files = ()

for arg in $* {
    if {~ $arg '-w'} {
        opt_wm = 1
    } {~ $arg '-d'} {
        opt_draw = 1
    } {~ $arg '-t'} {
        opt_tk = 1
    } {~ $arg '-n'} {
        opt_dryrun = 1
    } {~ $arg '-h'} {
        opt_help = 1
    } {
        # Store the files in reverse order.
        files = $arg $files
    }
}

#echo $files
#exit

if {or {~ ${expr $#files 2 lt} 1} {~ opt_help 1}} {
    echo 'usage: package.sh [-h] [-n] [-w] [-d] [-t] file... directory'
    exit 1
}

# Pop the output file.
outdir = ${hd $files}
files = '/dis/emuinit.dis' ${tl $files}

allfiles = ()
runargs = ()

if {~ $opt_tk 1} {
    files = '/dis/lib/tkclient.dis' $files
}

if {~ $opt_wm 1} {
    files = '/dis/wm/wm.dis' $files
    runargs = $runargs '/dis/wm/wm.dis'
} {
    runargs = ''
}

# Compile a list of all the specified files, including dis file dependencies.
for fname in $files {
    allfiles = $allfiles $fname
    if {~ $fname '*.dis'} {
        for deppath in `{disdep $fname} {   # `
            allfiles = $allfiles $deppath
        }
    }
}

# The last name should be the first path specified on the command line.
appname = $fname

# Copy all the files and directories found so far to the output directory.
for fname in $allfiles {
    ${install $fname $outdir}
}

# Also install icons and fonts, if requested.
if {or {~ $opt_tk 1} {~ $opt_wm 1}} {
    for fname in `{ls /icons/tk} {      # `
        if {~ ${isdir $fname} 0} {
            ${install $fname $outdir}
        }
    }
    for fname in `{ls /fonts/pelm} {    # `
        if {~ ${isdir $fname} 0} {
            ${install $fname $outdir}
        }
    }
}

if {~ $opt_dryrun 0} {
    # Write a sample invocation to a script in the output directory.
    echo 'emu -r . '^$runargs^' '^$appname > $outdir^'/run'
}
