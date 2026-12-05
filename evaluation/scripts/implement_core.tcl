# U280 part-only OOC characterization for the isolated matched replay control.
if {[llength $argv] != 3 && [llength $argv] != 4} {
  error "usage: <rtl.v> <period-ns> <output-directory> ?top?"
}
set rtl [file normalize [lindex $argv 0]]
set period [lindex $argv 1]
set output [file normalize [lindex $argv 2]]
if {![file isfile $rtl]} { error "missing RTL: $rtl" }
if {![string is double -strict $period] || $period <= 0} {
  error "period must be positive"
}
file mkdir $output
set part xcu280-fsvh2892-2L-e
set top BufferedInputRegisteredHarness
if {[llength $argv] == 4} { set top [lindex $argv 3] }
set_param general.maxThreads 8
puts "FLOWSZ_BUFFERING_START vivado=[version -short] part=$part top=$top period=$period"

set xdc [file join $output clock.xdc]
set stream [open $xdc w]
puts $stream [format {create_clock -name clock -period %s [get_ports clock]} $period]
puts $stream {set_false_path -from [get_ports reset]}
close $stream

read_verilog $rtl
read_xdc $xdc
synth_design -top $top -part $part -mode out_of_context -flatten_hierarchy full
report_timing_summary -delay_type max -max_paths 20 -file [file join $output post_synth_setup.rpt]
report_utilization -file [file join $output post_synth_util.rpt]
write_checkpoint -force [file join $output post_synth.dcp]

opt_design
place_design -directive Explore
phys_opt_design -directive AggressiveExplore
route_design -directive Explore
phys_opt_design -directive AggressiveExplore
route_design -directive Explore
report_timing_summary -delay_type max -max_paths 50 -file [file join $output post_route_setup.rpt]
report_timing_summary -delay_type min -max_paths 50 -file [file join $output post_route_hold.rpt]
report_utilization -file [file join $output post_route_util.rpt]
report_utilization -hierarchical -hierarchical_depth 4 -file [file join $output post_route_hierarchical_util.rpt]
report_route_status -file [file join $output route_status.rpt]
report_drc -file [file join $output drc.rpt]
set checks [check_timing -verbose -return_string]
set stream [open [file join $output check_timing.rpt] w]
puts -nonewline $stream $checks
close $stream
write_checkpoint -force [file join $output post_route.dcp]

set setup [get_timing_paths -delay_type max -max_paths 1]
set hold [get_timing_paths -delay_type min -max_paths 1]
set wns [get_property -quiet SLACK [lindex $setup 0]]
set whs [get_property -quiet SLACK [lindex $hold 0]]
set estimated_fmax [expr {1000.0 / ($period - $wns)}]
set summary [open [file join $output summary.tsv] w]
puts $summary "period_ns\ttarget_mhz\twns_ns\twhs_ns\testimated_fmax_mhz\tpart\ttop"
puts $summary "$period\t[expr {1000.0 / $period}]\t$wns\t$whs\t$estimated_fmax\t$part\t$top"
close $summary
puts "FLOWSZ_BUFFERING_RESULT period=$period wns=$wns whs=$whs estimated_fmax_mhz=$estimated_fmax"
