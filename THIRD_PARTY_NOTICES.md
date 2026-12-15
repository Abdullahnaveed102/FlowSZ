# Acknowledgments and dependencies

FlowSZ adapts prediction and bit-plane coding techniques from Jiajun Huang's
[FSZ paper](https://arxiv.org/abs/2607.15413). The format and decoder are
specific to FlowSZ. This repository does not distribute the upstream CUDA
implementation.

The hardware build and tests use Scala, sbt, Chisel, chiseltest, ScalaTest,
json4s and Verilator. Board builds require AMD Vivado, Vitis, XRT and U280
platform files. These tools and libraries are distributed separately under
their own licenses.

The optional [board benchmarks](u280/README.md#benchmark-scientific-fields)
use scientific fields from [SDRBench](https://sdrbench.github.io/).
