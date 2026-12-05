# Acknowledgments and dependencies

FlowSZ builds on the prediction and bit-plane coding ideas of
[FSZ](https://github.com/JiajunHuang1999/FSZ). It uses a separate stream format
and does not include the upstream CUDA implementation.

Chisel, chiseltest, Scala, sbt, and Verilator are external build/test dependencies.
AMD Vivado, Vitis, XRT, and U280 platform files are installed separately.
Their licenses remain with their respective distributions. Dataset acquisition
is documented in [evaluation](docs/evaluation.md).
