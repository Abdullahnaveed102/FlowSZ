.PHONY: example test decoder hardware-test rtl sim host

CORES ?= 1
RTL_TOP = $(if $(filter 1,$(CORES)),FlowSZCore,FlowSZCoreArray$(CORES))

example:
	python3 -B software/examples/roundtrip.py

test: decoder
	python3 -B -m unittest discover -s software/tests -v

decoder:
	bash software/build_decoder.sh

hardware-test:
	bash hardware/scripts/test.sh

rtl:
	@case "$(CORES)" in 1|2|4|8) ;; *) echo "CORES must be 1, 2, 4, or 8" >&2; exit 2 ;; esac
	cd hardware && sbt 'runMain flowsz.emit.EmitRTL $(CORES) generated/$(CORES)core'
	@sed -i 's|[[:blank:]]*// @\[.*$$||' hardware/generated/$(CORES)core/$(RTL_TOP).v

sim:
	bash u280/sim/run.sh

host:
	bash u280/scripts/build_host.sh
