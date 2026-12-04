if {![file exists work]} {vlib work}
vmap work work
vlog -sv rtl/*.sv tb/*.sv
for {set a 1} {$a <= 6} {incr a} {
    vsim -gARCH=$a work.tb_core
    onfinish stop
    run -all
    quit -sim
    vsim -gARCH=$a work.tb_uart
    onfinish stop
    run -all
    quit -sim
}
