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
    if {~ `{ls -l $arg} 'd*'} {     # <-- for syntax highlighting`
        result = 1
    } {
        result = 0
    }
}

subfn install_file {
    (fname tempdir) = $*

    if {~ ${isdir $fname} 0} {
        (dir name) = ${splitpath $fname}
        destdir = $tempdir^'/'^$dir
        destpath = $destdir^'/'^$name
        #echo $fname $destdir $destpath
        mkdir -p $destdir
        cp $fname $destpath
    }
}

args = $*

opt_wm = opt_draw = opt_tk = 0
files = ()

for arg in $* {
    if {~ $arg '-w'} {
        opt_wm = 1
    } {~ $arg '-d'} {
        opt_draw = 1
    } {~ $arg '-t'} {
        opt_tk = 1
    } {
        # Store the files in reverse order.
        files = $arg $files
    }
}

#echo $files
#exit

if {~ ${expr $#files 2 lt} 1} {
    echo 'usage: package.sh [-w] [-d] [-t] file... directory'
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

# Install all the files in the output directory.
for fname in $allfiles {
    ${install_file $fname $outdir}
}

# Also install icons and fonts, if requested.
if {or {~ $opt_tk 1} {~ $opt_wm 1}} {
    for fname in `{ls /icons/tk} {      # `
        ${install_file $fname $outdir}
    }
    for fname in `{ls /fonts/pelm} {    # `
        ${install_file $fname $outdir}
    }
}

# Write a sample invocation to a script in the output directory.
echo 'emu -r . '^$runargs^' '^$appname > $outdir^'/run'
