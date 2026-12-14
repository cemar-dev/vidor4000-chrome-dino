
create_clock -name iCLK -period 20.833 [get_ports {iCLK}]

derive_pll_clocks
derive_clock_uncertainty
