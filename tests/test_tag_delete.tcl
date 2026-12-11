# biotext : "tag delete" (2026-12-10)
#  - la liste d'ordre des tags était perdue sans être libérée à chaque suppression (une liste de
#    tous les tags par tag supprimé : Ordalie tué en masquant une feature de 65000 tags) ;
#  - plusieurs tags en une commande : une seule passe ;
#  - un nom absent : erreur, rien n'est supprimé ; "tag raise" : le tag passe en dernier.
# usage : wish test_tag_delete.tcl   (charge ./libtkbiotext.so, comme les autres tests)
load ./libtkbiotext.so Biotext
set Echecs 0
proc V {tag ok {info ""}} {
    set ok [uplevel 1 [list expr $ok]]
    puts "[expr {$ok ? {OK  } : {FAIL}}] $tag $info"
    if {! $ok} {incr ::Echecs}
}
proc rss {} {lindex [exec ps -o rss= -p [pid]] 0}
biotext .b -width 80 -height 20; pack .b; update
.b sequences [lrepeat 2000 [string repeat ACDEFGHIKL 50]]
for {set t 0} {$t < 6000} {incr t} {
    .b tag configure U$t -foreground black -background red
    .b tag add U$t [expr {$t%2000+1}].5 [expr {$t%2000+1}].20
}
update
set r0 [rss]
foreach t [lrange [.b tag names] 0 999] {.b tag delete $t}
set r1 [rss]
V "1000 suppressions une par une sans fuite" {$r1 - $r0 < 20000} "[expr {($r1-$r0)/1024}] Mo"
set t0 [clock milliseconds]
.b tag delete {*}[lrange [.b tag names] 0 2999]
V "3000 tags d'un coup" {[llength [.b tag names]] == 2000 && [clock milliseconds] - $t0 < 2000} "[expr {[clock milliseconds]-$t0}] ms"
V "restent U4000..U5999" {[lindex [.b tag names] 0] eq "U4000" && [lindex [.b tag names] end] eq "U5999"}
V "nom absent : erreur" {[catch {.b tag delete U4001 pasla}]}
V "nom absent : rien supprimé" {"U4001" in [.b tag names] && [llength [.b tag names]] == 2000}
.b tag raise U4500
V "raise" {[lindex [.b tag names] end] eq "U4500" && [llength [.b tag names]] == 2000}
V "ranges intactes" {[.b tag ranges U5999] eq "2000.5 2000.20"}
update
puts "BILAN $Echecs"
exit $Echecs
