.PHONY: test example decoder hardware-test rtl sim host plots

test: decoder
	python3 -m unittest discover -s software/tests -v

example:
	python3 software/examples/roundtrip.py

decoder:
	bash software/build_decoder.sh

hardware-test:
	bash hardware/scripts/test.sh

rtl:
	cd hardware && sbt 'runMain flowsz.emit.EmitRTL registered generated/registered'

sim:
	bash platforms/u280/sim/run.sh

host:
	bash platforms/u280/scripts/build_host.sh

plots:
	python3 evaluation/scripts/plot_results.py
