if {![file exists work]} {vlib work}
vmap work work
vlog -sv {*}[glob rtl/*.sv tb/*.sv]
foreach width {8 16 32 64 128} {
    for {set a 1} {$a <= 6} {incr a} {
        vsim -gARCH=$a -gOPERAND_WIDTH=$width work.tb_core
        onfinish stop
        run -all
        quit -sim
    }
}
for {set a 1} {$a <= 6} {incr a} {
    foreach {reset_width max_width} {64 128 16 64} {
        vsim -gARCH=$a -gOPERAND_WIDTH=$reset_width -gMAX_OPERAND_WIDTH=$max_width work.tb_uart
        onfinish stop
        run -all
        quit -sim
    }
}
