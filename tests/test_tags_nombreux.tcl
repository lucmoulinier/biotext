# Beaucoup de tags sur beaucoup de lignes (2026-12-10, test de charge d'Ordalie) :
#  - mémoire d'un tag : une ligne sans zone ne coûte plus un Tcl_Obj (liste vide partagée) ;
#  - "tag remove" sans argument libère les anciennes coordonnées (fuite : la mémoire doublait
#    à chaque réaffichage d'Ordalie) ;
#  - recherche des tags par table de hachage : noms et index justes après tag delete,
#    tag delete de tous, clean, sequences ;
#  - dessin : seules les lignes visibles sont parcourues (temps d'un pas de défilement).
# Usage : wish8.6 test_tags_nombreux.tcl [nlignes ntags]   (libtkbiotext.so dans le dossier courant)
load ./libtkbiotext.so Biotext
proc R {} {set f [open /proc/self/statm]; lassign [read $f] a b; close $f; expr {$b*4/1024}}
set NL [expr {[llength $argv] > 0 ? [lindex $argv 0] : 2000}]
set NT [expr {[llength $argv] > 1 ? [lindex $argv 1] : 10000}]
set echecs 0
proc V {tag ok {info ""}} {puts "[expr {$ok ? {OK  } : {FAIL}}] $tag $info"; if {! $ok} {incr ::echecs}}
set seq [string repeat ACDEFGHIKLMNPQRSTVWY 50]
biotext .b -width 100 -height 40
pack .b
update
set Ls [lrepeat $NL $seq]
.b sequences $Ls
.b configure -state normal
.b tag state 1
expr {srand(42)}
set r0 [R]
set t0 [clock milliseconds]
# une zone par tag, sur une ligne au hasard (comme les features d'Ordalie, un tag par note)
set Z {}
for {set k 0} {$k < $NT} {incr k} {
    set r [expr {1 + int(rand()*$NL)}]
    set c [expr {int(rand()*900)}]
    .b tag configure T$k -foreground black -background [format "#%06x" [expr {int(rand()*0xffffff)}]]
    .b tag add T$k $r.$c $r.[expr {$c + 20}]
    lappend Z [list T$k $r $c]
}
update
set ms [expr {[clock milliseconds]-$t0}]
set r1 [R]
puts "INFO $NT tags sur $NL lignes : création $ms ms, mémoire +[expr {$r1-$r0}] Mo"
V "noms des tags" [expr {[llength [.b tag names]] == $NT}] [llength [.b tag names]]
set ok 1
foreach z [lrange $Z 0 199] {
    lassign $z t r c
    if {[.b tag ranges $t] ne [list $r.$c $r.[expr {$c + 20}]]} {set ok 0; puts "  $t : [.b tag ranges $t]"; break}
}
V "zones des tags" $ok

# réaffichage d'Ordalie : tag remove (tous), puis tag add de nouveau ; la mémoire ne doit pas doubler
set Lr {}
for {set i 0} {$i < 6} {incr i} {
    .b tag remove
    foreach z $Z {lassign $z t r c; .b tag add $t $r.$c $r.[expr {$c + 20}]}
    update
    lappend Lr [R]
}
# pas de croissance du 3e au 6e cycle (les premiers remplissent les listes libres de l'allocateur)
set r2 [lindex $Lr end]
V "tag remove + tag add x6 : mémoire stable" [expr {$r2 - [lindex $Lr 2] < 0.05*($r1 - $r0) + 20}] "$r1 -> $Lr Mo"
set ok 1
foreach z [lrange $Z 0 199] {
    lassign $z t r c
    if {[.b tag ranges $t] ne [list $r.$c $r.[expr {$c + 20}]]} {set ok 0; break}
}
V "zones après tag remove + tag add" $ok

# défilement : temps d'un pas
set T {}
.b yview moveto 0
update
for {set i 0} {$i < 30} {incr i} {
    set t0 [clock microseconds]
    .b yview scroll 1 pages
    update
    lappend T [expr {([clock microseconds]-$t0)/1000.0}]
}
set T [lsort -real $T]
puts "INFO défilement vertical : médiane [format %.1f [lindex $T 15]] ms par pas"

# tags à un index (la ligne d'un tag pris au hasard)
lassign [lindex $Z 17] t r c
V "tag names à un index" [expr {$t in [.b tag names $r.[expr {$c + 5}]]}] [.b tag names $r.[expr {$c + 5}]]

# suppression d'une partie des tags : noms et index justes ensuite
set Lsup {}
for {set k 0} {$k < $NT} {incr k 3} {lappend Lsup T$k}
.b tag delete {*}$Lsup
set n [llength [.b tag names]]
V "tag delete d'un tiers" [expr {$n == $NT - [llength $Lsup]}] $n
V "tag supprimé inconnu" [catch {.b tag add T0 1.1 1.2}]
lassign [lindex $Z 1] t r c
V "tag gardé intact" [expr {[.b tag ranges $t] eq [list $r.$c $r.[expr {$c + 20}]]}] [.b tag ranges $t]
.b tag configure T0 -foreground white -background black
.b tag add T0 1.1 1.2
V "tag recréé" [expr {[.b tag ranges T0] eq {1.1 1.2} && [lindex [.b tag names] end] eq "T0"}]
.b tag configure T1 -foreground white -background blue
V "reconfiguration : pas de doublon" [expr {[llength [lsearch -all [.b tag names] T1]] == 1}]

# delete de tous, puis nouveaux tags
.b tag delete
V "tag delete de tous" [expr {[.b tag names] eq {}}]
.b tag configure A -foreground black -background red
.b tag add A 2.1 2.3
V "nouveau tag après delete de tous" [expr {[.b tag names] eq {A} && [.b tag ranges A] eq {2.1 2.3}}]

# sequences : les tags sont libérés, les noms réutilisables
.b sequences [lrepeat 50 $seq]
.b configure -state normal
.b tag configure A -foreground black -background red
.b tag add A 3.1 3.2
V "tag après sequences" [expr {[.b tag names] eq {A} && [.b tag ranges A] eq {3.1 3.2}}]

# clean
.b clean
.b sequences [lrepeat 10 $seq]
.b configure -state normal
.b tag configure B -foreground black -background red
.b tag add B 1.1 1.2
V "tag après clean" [expr {[.b tag names] eq {B} && [.b tag ranges B] eq {1.1 1.2}}]

puts "BILAN $echecs"
exit $echecs
