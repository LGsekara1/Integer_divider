package require ::quartus::project
set root [file dirname [file normalize [info script]]]
set operand_width 64
set max_operand_width ""
if {[llength $quartus(args)] >= 1} {
    set operand_width [lindex $quartus(args) 0]
}
if {[llength $quartus(args)] >= 2} {
    set max_operand_width [lindex $quartus(args) 1]
}
if {[llength $quartus(args)] > 2 || $operand_width ni {8 16 32 64 128} ||
    ($max_operand_width ne "" &&
     ($max_operand_width ni {8 16 32 64 128} || $operand_width > $max_operand_width))} {
    error "Usage: quartus_sh -t create_projects.tcl ?reset_width? ?max_width? (8, 16, 32, 64, or 128)"
}
for {set a 1} {$a <= 6} {incr a} {
    set project_max_width $max_operand_width
    if {$project_max_width eq ""} {
        # The existing 128-bit reciprocal datapaths exceed the DE0-Nano's capacity.
        set project_max_width [expr {$a in {2 3} ? max(64, $operand_width) : 128}]
    }
    set dir [file join $root builds A$a]; file mkdir $dir; cd $dir
    project_new A$a -overwrite
    set_global_assignment -name FAMILY "Cyclone IV E"
    set_global_assignment -name DEVICE EP4CE22F17C6
    set_global_assignment -name TOP_LEVEL_ENTITY uart_divider_top
    set_parameter -name ARCH $a
    set_parameter -name OPERAND_WIDTH $operand_width
    set_parameter -name MAX_OPERAND_WIDTH $project_max_width
    foreach f [glob -tails -directory [file join $root rtl] *.sv] {
        set_global_assignment -name SYSTEMVERILOG_FILE [file join .. .. rtl $f]
    }
    set_global_assignment -name SDC_FILE ../../clock.sdc
    set_location_assignment PIN_R8 -to CLOCK_50
    set_location_assignment PIN_J15 -to KEY0
    set_location_assignment PIN_C3 -to UART_TX
    set_location_assignment PIN_D3 -to UART_RX
    foreach p {CLOCK_50 KEY0 UART_RX UART_TX} {set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $p}
    export_assignments; project_close
}
