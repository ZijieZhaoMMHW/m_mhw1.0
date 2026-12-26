# Contributing to m_mhw

Please open [issues](https://github.com/ZijieZhaoMMHW/m_mhw1.0/issues) and [pull requests](https://github.com/ZijieZhaoMMHW/m_mhw1.0/pulls) in `m_mhw1.0`. Let us know if you are using the current version or [`v1.0-legacy`](https://github.com/ZijieZhaoMMHW/m_mhw1.0/tree/v1.0-legacy). Include the MATLAB release, operating system, entry point and a small reproducible example. Remove private paths and any data that should stay local.

For a detector change, run [`setup_mhw`](../setup_mhw.m), `addpath('testing','-end')` and [`test_mhw()`](../testing/test_mhw.m) from the toolbox root. If a C++ compiler is available, run `build_mhw_mex` and `test_mhw(true)`. Keep event definitions in the shared MATLAB code. If a scientific definition changes, document it explicitly and add a test that demonstrates the change. Leave the previous reference implementation unchanged.

See the [code of conduct](Code_of_Conduct.md).
