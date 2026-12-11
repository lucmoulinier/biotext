# Runs a tests/*.tcl file under TkAqua wish from SSH. Without a tty, Aqua
# wish sends stdout/stderr to its console window: they are written to
# <test>.out instead. In a directory holding the tests and libtkbiotext.so:
#   perl -e 'alarm 90; exec @ARGV' ~/tclAqua/bin/wish8.6 aqua_run.tcl test_misc

# Runner: TkAqua wish (no tty) sends stdout/stderr to its console window;
# send them to <test>.out instead.
set ::test [lindex $argv 0]
set ::argv [lrange $argv 1 end]
set ::out [open $::test.out w]
rename puts ::_puts
proc puts {args} {
    set nl 1
    if {[lindex $args 0] eq "-nonewline"} { set nl 0; set args [lrange $args 1 end] }
    if {[llength $args] == 1} { set ch stdout } else { set ch [lindex $args 0] }
    set s [lindex $args end]
    if {$ch in {stdout stderr}} { set ch $::out }
    if {$nl} { ::_puts $ch $s } else { ::_puts -nonewline $ch $s }
    if {$ch eq $::out} { flush $::out }
}
catch {console hide}
if {[catch {uplevel #0 [list source $::test.tcl]} m]} {
    puts "RUNNER ERROR: $m\n$::errorInfo"
}
exit
