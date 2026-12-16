# 2026-12-16 : view beyond the end after "sequences" with a shorter alignment (SIGSEGV in BiotextDrawAlignment).
load ./libtkbiotext.so Biotext
proc bgerror {msg} {puts "  (bgerror caught: $msg)"}
set failures 0
proc check {desc cond} {
    set ok [uplevel 1 [list expr $cond]]
    puts "  \[[expr {$ok ? { OK } : {FAIL}}]\] $desc"
    if {! $ok} {incr ::failures}
}
proc Seqs {n l} {lrepeat $n [string repeat ACDEFGHIKL [expr {$l/10}]]}
set Map {{A white red} {C black green} {. black white} {{ } black white}}
foreach map {0 1} {
    foreach {nom cmd} {
	"shorter"          {.b sequences [Seqs 300 1000]}
	"narrower than the window" {.b sequences [Seqs 300 20]}
	"fewer rows"       {.b sequences [Seqs 3 3000]}
	"smaller in both"  {.b sequences [Seqs 3 20]}
	"clean, then shorter" {.b clean; update; .b sequences [Seqs 300 1000]}
    } {
	foreach y {0.0 1.0} {
	    biotext .b -width 80 -height 20
	    pack .b
	    update
	    if {$map} {.b mapping $Map; .b map on}
	    .b sequences [Seqs 400 3000]
	    .b xview moveto 1.0
	    .b yview moveto $y
	    update
	    eval $cmd
	    update
	    lassign [.b xview] x1 x2
	    lassign [.b yview] y1 y2
	    check "map $map, $nom, y $y : view in the alignment" {$x1 >= 0 && $x1 < 1 && $x2 <= 1 && $y1 >= 0 && $y1 < 1 && $y2 <= 1}
	    destroy .b
	}
    }
}
puts "Total failures: $failures"
exit [expr {$failures > 0}]
