if {$argc != 3} {
  puts stderr "usage: package_kernel.tcl PROJECT_ROOT WORK_DIR XO_PATH"
  exit 2
}

set project_root [file normalize [lindex $argv 0]]
set work_dir [file normalize [lindex $argv 1]]
set xo_path [file normalize [lindex $argv 2]]
set u280_dir [file join $project_root platforms u280]
set ip_dir [file join $work_dir ip]
set kernel_xml [file join $u280_dir config kernel.xml]
set core_rtl [file join $project_root hardware rtl FlowSZRegisteredCore.v]
if {[info exists ::env(FLOWSZ_RTL)]} { set core_rtl [file normalize $::env(FLOWSZ_RTL)] }
set wrapper_rtl [list \
  [file join $u280_dir rtl FlowSZWriteAligner.sv] \
  [file join $u280_dir rtl FlowSZCoreAligned.sv] \
  [file join $u280_dir rtl FlowSZAxiReadEngine.sv] \
  [file join $u280_dir rtl FlowSZBufferedWriteEngine.sv] \
  [file join $u280_dir rtl FlowSZWideFifo.sv] \
  [file join $u280_dir rtl FlowSZControl.sv] \
  [file join $u280_dir rtl FlowSZKernel.sv]]

foreach path [concat [list $core_rtl $kernel_xml] $wrapper_rtl] {
  if {![file exists $path]} {
    puts stderr "missing input: $path"
    exit 2
  }
}
file mkdir $work_dir
file mkdir [file dirname $xo_path]

create_project flowsz_kernel [file join $work_dir vivado_project] \
    -part xcu280-fsvh2892-2L-e -force
set_property target_language Verilog [current_project]
add_files -norecurse [concat [list $core_rtl] $wrapper_rtl]
set_property top FlowSZKernel [current_fileset]
update_compile_order -fileset sources_1

ipx::package_project -root_dir $ip_dir -vendor flowsz -library kernel \
    -name FlowSZKernel -version 1.0 -taxonomy /KernelIP \
    -import_files -set_current true -force
set core [ipx::current_core]
set_property display_name {FlowSZ U280 compression kernel} $core
set_property description {Dual-HBM batched wrapper around one FlowSZ core} $core
set_property sdx_kernel true $core
set_property sdx_kernel_type rtl $core
ipx::infer_bus_interfaces {} $core

proc get_bus_nocase {wanted core} {
  foreach bus [ipx::get_bus_interfaces -of_objects $core] {
    if {[string equal -nocase [get_property name $bus] $wanted]} { return $bus }
  }
  error "missing inferred bus interface $wanted"
}

set control_bus [get_bus_nocase s_axi_control $core]
set input_even_bus [get_bus_nocase m_axi_input_even $core]
set input_odd_bus [get_bus_nocase m_axi_input_odd $core]
set output_bus [get_bus_nocase m_axi_output $core]
set clock_bus [get_bus_nocase ap_clk $core]
set reset_bus [get_bus_nocase ap_rst_n $core]
set_property name S_AXI_CONTROL $control_bus

if {[get_property slave_memory_map_ref $control_bus] eq ""} {
  set memory_map [ipx::add_memory_map S_AXI_CONTROL $core]
  set block [ipx::add_address_block Reg $memory_map]
  set_property base_address 0 $block
  set_property range 4096 $block
  set_property width 32 $block
  set_property usage register $block
  set_property slave_memory_map_ref S_AXI_CONTROL $control_bus
}

foreach triple [list \
    [list $input_even_bus InputEvenSpace READ_ONLY] \
    [list $input_odd_bus InputOddSpace READ_ONLY] \
    [list $output_bus OutputSpace WRITE_ONLY]] {
  lassign $triple bus space_name rw_mode
  if {[get_property master_address_space_ref $bus] eq ""} {
    set space [ipx::add_address_space $space_name $core]
    set_property range 16E $space
    set_property width 64 $space
    set_property master_address_space_ref $space_name $bus
  }
  set mode_parameter [ipx::add_bus_parameter READ_WRITE_MODE $bus]
  set_property value $rw_mode $mode_parameter
  set narrow_parameter [ipx::add_bus_parameter SUPPORTS_NARROW_BURST $bus]
  set_property value 0 $narrow_parameter
  set burst_parameter [ipx::add_bus_parameter HAS_BURST $bus]
  set_property value 1 $burst_parameter
  set max_burst [ipx::add_bus_parameter MAX_BURST_LENGTH $bus]
  set_property value 64 $max_burst
}
foreach bus [list $input_even_bus $input_odd_bus] {
  set outstanding [ipx::add_bus_parameter NUM_READ_OUTSTANDING $bus]
  set_property value 2 $outstanding
}
set output_outstanding [ipx::add_bus_parameter NUM_WRITE_OUTSTANDING $output_bus]
set_property value 32 $output_outstanding

set reset_polarity [ipx::add_bus_parameter POLARITY $reset_bus]
set_property value ACTIVE_LOW $reset_polarity
foreach busname [list S_AXI_CONTROL m_axi_input_even m_axi_input_odd m_axi_output] {
  ipx::associate_bus_interfaces -busif $busname -clock ap_clk \
      -reset ap_rst_n $core
}

ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::save_core $core
ipx::check_integrity -kernel $core

package_xo -force -xo_path $xo_path -kernel_name FlowSZKernel \
    -kernel_xml $kernel_xml -ip_directory $ip_dir
puts "FLOWSZ_XO=$xo_path"
exit
