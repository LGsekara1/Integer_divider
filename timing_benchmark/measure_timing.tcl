package require ::quartus::project
package require ::quartus::sta

set arch [lindex $quartus(args) 0]
set periods [lrange $quartus(args) 1 end]
if {$arch eq "" || [llength $periods] == 0} {
    error "Usage: quartus_sta -t measure_timing.tcl <project> <period> ..."
}

project_open $arch
create_timing_netlist
read_sdc

set name timing
if {[llength $periods] > 1} {
    set name "timing_[lindex $periods 0]-[lindex $periods end]ns"
}
set output [open "$name.tsv" w]
set headings {architecture period_ns corner check arrival_or_pulse_width_ns required_ns slack_ns from to}
puts $output [join $headings \t]
set violations ""
if {[lsearch -exact $periods 20] >= 0} {
    set violations [open violations.tsv w]
    puts $violations [join $headings \t]
}

proc write_path {file arch period corner check path} {
    set arrival [get_path_info -arrival_time $path]
    set required [get_path_info -required_time $path]
    set slack [get_path_info -slack $path]
    set from [get_node_info -name [get_path_info -from $path]]
    set to [get_node_info -name [get_path_info -to $path]]
    puts $file [join [list $arch $period $corner $check $arrival $required $slack $from $to] \t]
}

foreach_in_collection condition [get_available_operating_conditions] {
    set_operating_conditions $condition
    set corner [get_operating_conditions_info -display_name $condition]
    foreach period $periods {
        create_clock -name CLOCK_50 -period $period [get_ports {CLOCK_50}]
        update_timing_netlist
        foreach check {setup hold recovery removal} {
            foreach_in_collection path [get_timing_paths -$check -npaths 1] {
                write_path $output $arch $period $corner $check $path
                if {$violations ne "" && $period == 20 && [get_path_info -slack $path] < 0} {
                    foreach_in_collection failing [get_timing_paths -$check -npaths 100000 -nworst 1 -less_than_slack 0] {
                        write_path $violations $arch $period $corner $check $failing
                    }
                }
            }
        }
        foreach pulse [get_min_pulse_width -nworst 1] {
            lassign $pulse slack actual required edge clock clock_edge target
            puts $output [join [list $arch $period $corner pulse_width $actual $required $slack $clock $target] \t]
        }
    }
}
close $output
if {$violations ne ""} {
    close $violations
}
delete_timing_netlist
project_close
