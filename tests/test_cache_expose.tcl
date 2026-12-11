# biotext : image gardée entre deux dessins (2026-12-11)
# Après chaque commande qui change l'affichage, une fenêtre est posée puis retirée sur le widget
# (Expose : l'image gardée est recopiée) ; l'image du widget doit être celle d'un dessin complet,
# obtenu ensuite en reconfigurant le widget. Capture : import (ImageMagick), test sauté sans lui.
# Sans effet sous Aqua (pas de double tampon). usage : wish test_cache_expose.tcl
load ./libtkbiotext.so Biotext
set Echecs 0
if {[auto_execok import] eq ""} {puts "SKIP pas de commande import" ; puts "BILAN 0" ; exit 0}
wm geometry . 700x400+0+0
biotext .b -width 60 -height 20
pack .b -fill both -expand 1
set seqs {}
expr {srand(3)}
for {set i 0} {$i < 60} {incr i} {
    set s ""
    for {set j 0} {$j < 200} {incr j} {append s [string index "ACDEFGHIKLMNPQRSTVWY.." [expr {int(rand()*22)}]]}
    lappend seqs $s
}
set cap [file join [pwd] cap_cache_expose.png]
proc Image {} {
    exec import -window [winfo id .b] $::cap
    lindex [exec md5sum $::cap] 0
}
proc Pas {cmd} {
    catch {uplevel #0 $cmd}
    update
    frame .ov -bg magenta
    place .ov -in .b -x 15 -y 15 -width 250 -height 150
    update ; after 30 ; update
    destroy .ov
    update ; after 30 ; update
    set apresExpose [Image]
    # dessin complet
    .b configure -relief [.b cget -relief]
    update ; after 30 ; update
    set complet [Image]
    set ok [expr {$apresExpose eq $complet}]
    puts "[expr {$ok ? {OK  } : {FAIL}}] $cmd"
    if {! $ok} {incr ::Echecs}
}
Pas {.b sequences $seqs}
Pas {.b configure -state normal}
Pas {.b mapping {{A red white} {C yellow black} {. gray gray} {{ } white white}}}
Pas {.b map on}
Pas {.b map off}
Pas {.b tag state 1}
foreach k {0 1 2 3 4 5 6 7} {
    Pas [list .b tag configure T$k -foreground black -background [lindex {red green blue orange cyan pink gold violet} $k]]
    Pas [list .b tag add T$k [expr {$k+1}].[expr {$k*3}] [expr {$k+1}].[expr {$k*3+10}] [expr {$k+3}].2 [expr {$k+3}].30]
}
Pas {.b tag configure T2 -background black -foreground white}
Pas {.b tag raise T0}
Pas {.b tag remove T3 4.0 4.199}
Pas {.b tag delete T4}
Pas {.b tag state 0}
Pas {.b tag state 1}
Pas {.b xview moveto 0.3}
Pas {.b yview moveto 0.2}
Pas {.b xview moveto 0.0}
Pas {.b yview moveto 0.0}
Pas {.b cursor 3.5}
Pas {.b chars X 1}
Pas {.b insert cols 4 2}
Pas {.b insert rows end 3}
Pas {.b delete cols end}
Pas {.b delete rows end}
Pas {.b delete colsgaps}
Pas {.b copy {2}}
Pas {.b cut {1}}
Pas {.b paste 1}
Pas {.b push right}
Pas {.b push left}
Pas {.b group -new 1 {0 1}}
Pas {.b font size 16}
Pas {.b font weight bold}
Pas {.b configure -background lightblue}
Pas {.b configure -foreground darkgreen}
Pas {.b configure -state disabled}
Pas {.b lock on}
Pas {.b lock off}
Pas {.b see 50.150}
Pas {.b delchars 2.3 2.8}
Pas {.b clean}
Pas {.b sequences [lrange $seqs 0 9]}
Pas {wm geometry . 500x300}
Pas {.b delete rows all}
file delete $cap
puts "BILAN $Echecs"
exit [expr {$Echecs > 0}]
