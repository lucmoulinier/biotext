# Mesure du temps de défilement (scroll) du widget biotext, pour comparer
# le rendu Xft (Unix/X11) et le rendu Aqua (macOS).
#
# 300 séquences de 3000 caractères, mapping de couleurs actif, deux scrollbars.
#
# Usage :
#   wish bench_scroll.tcl ?options?
#     -lib  <fichier>   bibliothèque à charger (sinon : package require biotext)
#     -steps <nombre>   nombre de pas par mesure (défaut 200)
#     -auto 1           lance les mesures puis quitte (défaut : reste ouvert)
#     -out  <fichier>   fichier de résultats (défaut bench_scroll-<plateforme>.txt)
#     -map  0|1         mapping de couleurs (défaut 1)
#
# Exemples :
#   Linux  : /home/moumou/tcl/bin/wish8.6 bench_scroll.tcl -lib ../build-tcl8/libbiotext1.0.so -auto 1
#   Mac X11: DISPLAY=127.0.0.1:99 /Users/luc/tcl/bin/wish8.6 bench_scroll.tcl -lib ../libbiotext1.0.dylib -auto 1
#   Mac Aqua (Terminal du Mac) :
#            ~/tclAqua/bin/wish8.6 bench_scroll.tcl -lib ../build-aqua/libbiotext1.0.dylib -auto 1
#
# Chaque pas = une commande xview/yview, puis "update idletasks" (le widget
# redessine dans un idle handler), puis un aller-retour avec le serveur
# d'affichage ("winfo pointerx", XQueryPointer sous X11) pour que le temps
# compte aussi le travail du serveur X (rendu XRender de Xft), qui est
# asynchrone. Sous Aqua l'aller-retour ne coûte presque rien.
#
# En mode interactif, les mouvements faits à la main avec les scrollbars,
# la molette ou les flèches sont aussi chronométrés ; le bouton
# "Stats manuelles" affiche leur bilan.

# L'option s'appelait -n jusqu'au 2026-11-20. Mais wish analyse argv avant
# le script et accepte les abréviations de ses propres options : "-n 20"
# était pris pour "-name 20" (nom de l'application) et retiré de argv, donc
# le nombre de pas restait toujours à 200. -steps n'est l'abréviation
# d'aucune option de wish (-colormap -display -geometry -name -sync -use
# -visual) ; -n reste accepté s'il arrive jusqu'ici (tclsh + package require Tk).
array set opt {-lib "" -steps 200 -auto 0 -out "" -map 1}
array set opt $argv
if {[info exists opt(-n)]} { set opt(-steps) $opt(-n) }

if {$opt(-lib) ne ""} {
    load $opt(-lib) Biotext
} else {
    package require biotext
}

set ws [tk windowingsystem]
set plat "$tcl_platform(os)-$tcl_platform(machine)-$ws-Tk[info patchlevel]"
if {$opt(-out) eq ""} {
    set opt(-out) "bench_scroll-$tcl_platform(os)-$ws.txt"
}
set outfd [open $opt(-out) w]
proc out {s} {
    puts $::outfd $s ; flush $::outfd
    catch {puts $s}
}

# ---------- données : 300 x 3000, graine fixe pour comparer les plateformes
set NSEQ 300
set LSEQ 3000
expr {srand(12345)}
set aa ACDEFGHIKLMNPQRSTVWY
set t0 [clock milliseconds]
set seqs {}
for {set i 0} {$i < $NSEQ} {incr i} {
    set s ""
    for {set j 0} {$j < $LSEQ} {incr j} {
        if {rand() < 0.12} {
            append s .
        } else {
            append s [string index $aa [expr {int(rand()*20)}]]
        }
    }
    lappend seqs $s
}
set tgen [expr {[clock milliseconds] - $t0}]

set map {{A white red} {C black yellow} {D white blue} {E white navy} {F black green}
    {G black orange} {H white purple} {I black cyan} {K white magenta} {L black lightgreen}
    {M black pink} {N black wheat} {P white brown} {Q black khaki} {R white darkred}
    {S black salmon} {T black plum} {V black aquamarine} {W white black} {Y black gold}
    {. gray50 gray90} {{ } gray gray}}

# ---------- interface
wm title . "biotext bench scroll"
wm geometry . +40+40
frame .f
biotext .f.b -width 120 -height 40 -background white -foreground black \
    -xscrollcommand {.f.sx set} -yscrollcommand {.f.sy set}
scrollbar .f.sy -orient vertical   -command {timedView y}
scrollbar .f.sx -orient horizontal -command {timedView x}
grid .f.b  .f.sy -sticky news
grid .f.sx x     -sticky ew
grid rowconfigure    .f 0 -weight 1
grid columnconfigure .f 0 -weight 1
pack .f -fill both -expand 1
frame .c
button .c.run   -text "Lancer les mesures" -command runBench
button .c.stats -text "Stats manuelles"    -command manualStats
button .c.quit  -text "Quitter"            -command exit
label  .c.info  -text "" -anchor w
pack .c.run .c.stats .c.quit -side left
pack .c.info -side left -fill x -expand 1
pack .c -fill x

set t0 [clock microseconds]
.f.b sequences $seqs
set tload [expr {([clock microseconds] - $t0) / 1000.0}]
set t0 [clock microseconds]
.f.b mapping $map
if {$opt(-map)} {.f.b map on}
set tmap [expr {([clock microseconds] - $t0) / 1000.0}]
unset seqs

# aller-retour avec le serveur d'affichage
proc sync {} { winfo pointerx . }

# ---------- mesures manuelles (scrollbars / molette / flèches)
set manual {}
proc timedView {dir args} {
    set t0 [clock microseconds]
    .f.b ${dir}view {*}$args
    update idletasks
    sync
    lappend ::manual [expr {[clock microseconds] - $t0}]
}
bind .f.b <MouseWheel>       {timedView y scroll [expr {-%D/abs(%D)}] units}
bind .f.b <Shift-MouseWheel> {timedView x scroll [expr {-%D/abs(%D)}] units}
bind .f.b <Button-4>         {timedView y scroll -1 units}
bind .f.b <Button-5>         {timedView y scroll  1 units}
bind . <Key-Down>  {timedView y scroll  1 units}
bind . <Key-Up>    {timedView y scroll -1 units}
bind . <Key-Right> {timedView x scroll  1 units}
bind . <Key-Left>  {timedView x scroll -1 units}
bind . <Key-Next>  {timedView y scroll  1 pages}
bind . <Key-Prior> {timedView y scroll -1 pages}

proc stats {name lus} {
    set n [llength $lus]
    if {$n == 0} { return "$name : aucune mesure" }
    set s [lsort -integer $lus]
    set tot 0
    foreach v $s { incr tot $v }
    set moy [expr {$tot / 1000.0 / $n}]
    set med [expr {[lindex $s [expr {$n/2}]] / 1000.0}]
    set p95 [expr {[lindex $s [expr {int($n*0.95)}]] / 1000.0}]
    set mn  [expr {[lindex $s 0] / 1000.0}]
    set mx  [expr {[lindex $s end] / 1000.0}]
    set fps [expr {$moy > 0 ? 1000.0 / $moy : 0}]
    return [format "%-28s n=%4d  moy=%7.2f  med=%7.2f  p95=%7.2f  min=%7.2f  max=%7.2f ms  (%6.1f img/s)" \
                $name $n $moy $med $p95 $mn $mx $fps]
}

proc manualStats {} {
    set r [stats "manuel" $::manual]
    out $r
    .c.info configure -text $r
    set ::manual {}
}

# Un pas : commande de vue + redessin + aller-retour serveur
proc step {cmd} {
    set t0 [clock microseconds]
    .f.b {*}$cmd
    update idletasks
    sync
    return [expr {[clock microseconds] - $t0}]
}

proc measure {name n cmdgen} {
    set lus {}
    for {set i 0} {$i < $n} {incr i} {
        lappend lus [step [{*}$cmdgen $i]]
    }
    set r [stats $name $lus]
    out $r
    .c.info configure -text $r
    update
}

# générateurs de commandes
proc downUnits  {i} { return {yview scroll 1 units} }
proc rightUnits {i} { return {xview scroll 1 units} }
proc yPages     {i} { if {($i/5) % 2} {return {yview scroll -1 pages}} {return {yview scroll 1 pages}} }
proc xPages     {i} { if {($i/20) % 2} {return {xview scroll -1 pages}} {return {xview scroll 1 pages}} }
proc diagonal   {i} {
    # xview puis yview dans le même pas : deux redessins demandés, un seul fait
    .f.b xview scroll 1 units
    return {yview scroll 1 units}
}
proc randJump   {i} {
    if {$i % 2} {return [list yview moveto [expr {rand()}]]}
    return [list xview moveto [expr {rand()}]]
}
proc noop       {i} { return {xview scroll 0 units} }

proc home {} {
    .f.b xview moveto 0 ; .f.b yview moveto 0 ; update
}

proc runBench {} {
    global opt
    .c.run configure -state disabled
    set n $opt(-steps)
    expr {srand(999)}
    out "--- [clock format [clock seconds] -format {%Y-%m-%d %H:%M:%S}]  n=$n  map=[.f.b map]  taille=[winfo width .f.b]x[winfo height .f.b] px  police=[.f.b font family]/[.f.b font size]"
    home ; measure "sans changement (scroll 0)"  $n noop
    home ; measure "vertical 1 ligne"           $n downUnits
    home ; measure "horizontal 1 colonne"       $n rightUnits
    home ; measure "diagonale 1+1"              $n diagonal
    home ; measure "vertical 1 page (aller-retour)"   $n yPages
    home ; measure "horizontal 1 page (aller-retour)" $n xPages
    home ; measure "sauts aléatoires (moveto)" $n randJump
    home
    .c.run configure -state normal
}

update
out "=== biotext bench scroll : $plat"
out "lib=$opt(-lib)  [winfo screenwidth .]x[winfo screenheight .] écran, profondeur [winfo depth .]"
out [format "génération %d ms, chargement (sequences) %.1f ms, mapping %.1f ms" $tgen $tload $tmap]
out "biotext [winfo width .f.b]x[winfo height .f.b] px, [.f.b font metrics]"

if {$opt(-auto)} {
    after 300 {runBench ; close $::outfd ; exit}
} else {
    .c.info configure -text "Prêt. Résultats dans $opt(-out)"
}
