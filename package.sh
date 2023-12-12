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

subfn install_file {
    (fname tempdir) = $*
    (dir name) = ${splitpath $fname}
    destdir = $tempdir^'/'^$dir
    destpath = $destdir^'/'^$name
    #echo $fname $destdir $destpath
    mkdir -p $destdir
    cp $fname $destpath
}

args = $*

opt_wm = opt_draw = opt_tk = 0
files = ()

for arg in $* {
    if {~ $arg '--wm'} {
        opt_wm = 1
    } {~ $arg '--draw'} {
        opt_draw = 1
    } {~ $arg '--tk'} {
        opt_tk = 1
    } {
        # Store the files in reverse order.
        files = $arg $files
    }
}

if {~ $#files 0} {
    echo 'no input or output files specified'
    exit 1
} {~ $#files 1} {
    echo 'no input files specified'
    exit 1
}

# Pop the output file.
outfile = ${hd $files}
files = ${tl $files}

# Make a temporary directory.
tempdir = '/tmp/standalone'
mkdir -p $tempdir^'/dis'

allfiles = ()

if {~ $opt_tk 1} {
    allfiles = $allfiles '/dis/lib/tkclient.dis'
}

for fname in $files {
    if {~ $fname '*.dis'} {
        allfiles = $allfiles $fname
        for deppath in `{disdep $fname} {
            allfiles = $allfiles $deppath
        }
    }
}

for fname in $allfiles {
    if {~ $fname '*.dis'} {
#        dispath = `{ echo $fname | sed 's/\.b$/\.dis/' }
        ${install_file $fname $tempdir}
    }
}

if {~ $opt_tk 1} {
    for fname in `{ls /icons/tk} {
        ${install_file $fname $tempdir}
    }
}
