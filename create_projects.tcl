package require ::quartus::project
set root [file dirname [file normalize [info script]]]
for {set a 1} {$a <= 6} {incr a} {
    set dir [file join $root builds A$a]; file mkdir $dir; cd $dir
    project_new A$a -overwrite
    set_global_assignment -name FAMILY "Cyclone IV E"
    set_global_assignment -name DEVICE EP4CE22F17C6
    set_global_assignment -name TOP_LEVEL_ENTITY uart_divider_top
    set_parameter -name ARCH $a
    foreach f [glob [file join $root rtl *.sv]] {set_global_assignment -name SYSTEMVERILOG_FILE $f}
    set_global_assignment -name SDC_FILE [file join $root clock.sdc]
    set_location_assignment PIN_R8 -to CLOCK_50
    set_location_assignment PIN_J15 -to KEY0
    foreach p {CLOCK_50 KEY0 UART_RX UART_TX} {set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $p}
    export_assignments; project_close
}
