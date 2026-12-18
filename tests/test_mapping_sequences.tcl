# biotext : couleurs des résidus (mapping) après "sequences" et "mapping" (2026-12-17)
# Les lignes du widget sont réutilisées par "sequences" (même longueur), et "mapping" ne relit plus les
# séquences quand seules les couleurs changent. Après chaque commande, l'image du widget doit être celle
# d'un widget neuf qui reçoit les mêmes séquences et les mêmes couleurs.
# Capture : import (ImageMagick), test sauté sans lui. usage : wish test_mapping_sequences.tcl
load ./libtkbiotext.so Biotext
set Echecs 0
proc bgerror {m} {puts "FAIL bgerror $m"; incr ::Echecs}
if {[auto_execok import] eq ""} {puts "SKIP pas de commande import" ; puts "BILAN 0" ; exit 0}
wm geometry . 700x400+0+0
expr {srand(5)}
proc Seqs {n lg {alpha ACDEFGHIKLMNPQRSTVWYXacd*..}} {
    set L {}
    for {set i 0} {$i < $n} {incr i} {
	set s ""
	for {set j 0} {$j < $lg} {incr j} {append s [string index $alpha [expr {int(rand()*[string length $alpha])}]]}
	lappend L $s
    }
    return $L
}
proc Table {lettres decal} {
    set Lc {red green blue orange cyan pink gold violet white gray yellow magenta}
    set L {}
    set i $decal
    foreach c [split $lettres ""] {
	lappend L [list $c black [lindex $Lc [expr {$i % 12}]]]
	incr i
    }
    return $L
}
set cap [file join [pwd] cap_mapping.png]
proc Widget {w} {
    biotext $w -width 60 -height 20
    $w configure -state normal
    place $w -x 0 -y 0 -relwidth 1 -relheight 1
}
proc Image {w} {
    raise $w
    $w configure -relief [$w cget -relief]
    update ; after 30 ; update
    exec import -window [winfo id $w] $::cap
    lindex [exec md5sum $::cap] 0
}
proc Juge {ok titre} {
    puts "[expr {$ok ? {[ OK ]} : {[FAIL]}}] $titre"
    if {! $ok} {incr ::Echecs}
}
# map : table de couleurs en cours
proc Pas {titre cmd} {
    uplevel #0 $cmd
    update
    set vu [Image .b]
    catch {destroy .ref}
    Widget .ref
    .ref sequences [.b output all]
    .ref mapping $::map
    .ref map [.b map]
    .ref xview moveto [lindex [.b xview] 0]
    .ref yview moveto [lindex [.b yview] 0]
    Juge [expr {$vu eq [Image .ref]}] $titre
    destroy .ref
}
set L1 [Seqs 60 200] ; set L2 [Seqs 60 200] ; set L3 [Seqs 40 200] ; set L4 [Seqs 70 200] ; set L5 [Seqs 70 150]
set A "ACDEFGHIKLMNPQRSTVWYX. "
Widget .b
Pas "mapping puis sequences"          {set map [Table $A 0] ; .b mapping $map ; .b map on ; .b sequences $L1}
set i1 [Image .b]
Pas "memes lettres, autres couleurs"  {set map [Table $A 3] ; .b mapping $map}
Juge [expr {[Image .b] ne $i1}] "les couleurs ont change"
Pas "meme table"                      {.b mapping $map}
Pas "lettres dans un autre ordre"     {set map [Table [string reverse $A] 3] ; .b mapping $map}
Pas "moins de lettres"                {set map [Table ". ACD" 1] ; .b mapping $map}
Pas "lettre en double"                {set map [Table ". ACDA" 1] ; .b mapping $map}
Pas "autre table"                     {set map [Table $A 5] ; .b mapping $map}
Pas "autres sequences, meme taille"   {.b sequences $L2}
Pas "moins de sequences"              {.b sequences $L3}
Pas "plus de sequences"               {.b sequences $L4}
Pas "sequences plus courtes"          {.b sequences $L5}
Pas "sequences plus longues"          {.b sequences $L1}
Pas "ligne 0 effacee puis sequences"  {.b delete rows 0 ; .b mapping $map ; .b sequences $L2}
Pas "tout efface puis sequences"      {.b delete rows all ; .b mapping $map ; .b sequences $L1}
Pas "inserer des colonnes"            {.b insert cols 5 ; .b insert cols 5}
Pas "puis sequences"                  {.b sequences $L4}
Pas "effacer une colonne"             {.b delete cols 7}
Pas "inserer des lignes"              {.b insert rows 3}
Juge [string is print [join [.b output all] ""]] "lignes inserees : des blancs, pas des caracteres de controle"
Pas "puis mapping"                    {set map [Table $A 2] ; .b mapping $map}
Pas "puis sequences"                  {.b sequences $L2}
Pas "ecrire des lettres"              {.b sequences $L2 ; .b chars A 2.3 4}
Pas "puis mapping"                    {set map [Table $A 4] ; .b mapping $map}
Pas "effacer des lettres"             {.b delchars 3.5 2}
Pas "pousser"                         {catch {.b push right 4.5}}
Pas "couper et coller"                {.b cut {2 3} ; .b paste 10}
Pas "copier, autre ordre, coller"     {.b copy {2 3} ; set map [Table [string reverse $A] 4] ; .b mapping $map ; .b paste 1}
Pas "puis mapping"                    {.b mapping $map}
Pas "inserer une sequence"            {.b insert rows 1 ; .b mapping $map}
set map [Table $A 4] ; .b mapping $map
# "map clean" : tout en couleur de '.', jusqu'au prochain mapping ou sequences
.b map clean
Juge [expr {[Image .b] ne [.b sequences $L2 ; Image .b]}] "map clean efface les couleurs"
.b map clean
Pas "map clean puis la meme table"    {.b mapping $map}
Pas "map clean puis sequences"        {.b map clean ; .b sequences $L1 ; .b mapping $map}
Pas "sans table puis la meme"         {.b mapping {} ; .b mapping $map}
Pas "sans table, sequences, table"    {.b mapping {} ; .b sequences $L3 ; .b mapping $map}
Pas "clean, table, sequences"         {.b clean ; .b mapping $map ; .b sequences $L1}
Pas "defile a droite et en bas"       {.b xview moveto 0.5 ; .b yview moveto 0.5}
# refus : le widget garde ses sequences
set avant [.b output all]
Juge [catch {.b sequences [list AAAA AAA]} m] "longueurs differentes refusees : $m"
Juge [catch {.b sequences [list "" ""]} m] "longueur nulle refusee : $m"
Juge [expr {[.b output all] eq $avant}] "les sequences sont toujours la"
Pas "et les couleurs aussi"           {update}
# repetition : pas de fuite
proc Rss {} {lindex [exec ps -o rss= -p [pid]] 0}
set G [Seqs 300 5000 ACDE.] ; set P [Seqs 200 5000 ACDE.]
.b mapping $map
foreach k {1 2} {.b sequences $G ; .b sequences $P ; .b sequences $L1}
set r0 [Rss]
for {set i 0} {$i < 30} {incr i} {.b sequences $G ; .b sequences $P ; .b mapping $map ; .b sequences $L1}
set r1 [Rss]
Juge [expr {$r1 - $r0 < 5000}] "memoire : $r0 puis $r1 Ko"
puts "BILAN $Echecs"
exit $Echecs
