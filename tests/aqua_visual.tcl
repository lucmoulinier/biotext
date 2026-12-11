# Visual check of the Aqua drawing (macos/tkBioMac.c). Run from the Mac
# Terminal, inside the graphical session:
#   ~/tclAqua/bin/wish8.6 tests/aqua_visual.tcl build-aqua/libbiotext1.0.dylib
#   /opt/homebrew/bin/wish9.0 tests/aqua_visual.tcl build-aqua9/libtcl9biotext1.0.dylib
# Letters must sit centered in their colored cells (no drift to the right
# along a row), and nothing must be drawn past the last column of .b3.

load [lindex $argv 0] Biotext
set png [lindex $argv 1]  ;# optional: PNG file to capture (needs Screen Recording permission)
wm geometry . +80+80
set seqs {}
set aa ACDEFGHIKLMNPQRSTVWY
expr {srand(7)}
for {set i 0} {$i < 8} {incr i} {
    set s ""
    for {set j 0} {$j < 75} {incr j} {
        if {rand() < 0.15} {append s .} else {append s [string index $aa [expr {int(rand()*20)}]]}
    }
    lappend seqs $s
}
set map {{A white red} {C black yellow} {D white blue} {E white navy} {F black green}
    {G black orange} {H white purple} {I black cyan} {K white magenta} {L black lightgreen}
    {M black pink} {N black wheat} {P white brown} {Q black khaki} {R white darkred}
    {S black salmon} {T black plum} {V black aquamarine} {W white black} {Y black gold}
    {. gray50 gray90} {{ } gray gray}}
label .l1 -text "plain, Courier 12" -anchor w ; pack .l1 -fill x
biotext .b1 -width 60 -height 4 -background white -foreground black; pack .b1
.b1 sequences $seqs
label .l4 -text "mapping, Courier New 12 (fractional advance: drawn char by char)" -anchor w ; pack .l4 -fill x
biotext .b4 -width 60 -height 4 -background white -foreground black; pack .b4
.b4 sequences $seqs ; .b4 mapping $map ; .b4 map on
.b4 font family {Courier New}
label .l2 -text "mapping, Courier 12 (integer advance: drawn by runs)" -anchor w ; pack .l2 -fill x
biotext .b2 -width 60 -height 8 -background white -foreground black; pack .b2
.b2 sequences $seqs ; .b2 mapping $map ; .b2 map on
label .l3 -text "mapping + tags, Menlo 14 bold, scrolled to the end" -anchor w ; pack .l3 -fill x
biotext .b3 -width 40 -height 8 -background white -foreground black; pack .b3
.b3 sequences $seqs ; .b3 mapping $map ; .b3 map on
.b3 font family Menlo ; .b3 font size 14 ; .b3 font weight bold
.b3 tag configure hot -foreground yellow -background black
.b3 tag add hot 2.60 2.74 ; .b3 tag add hot 5.30 5.45
.b3 tag state 1
.b3 xview moveto 1.0
update ; after 800 ; update
foreach w {.b1 .b4 .b2 .b3} {
    puts "$w font=[$w font family]/[$w font size]/[$w font weight] metrics=[$w font metrics] xview=[$w xview]"
}
if {$png ne ""} {
    set x [winfo rootx .] ; set y [winfo rooty .]
    exec screencapture -x -R$x,$y,[winfo width .],[winfo height .] $png
    exit
}
