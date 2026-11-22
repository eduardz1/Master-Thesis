= Summary

This thesis investigates ways to improve the performance of HAWEN, an open-source software for simulating wave propagation in a media (the _forward problem_) and for estimating the properties of the media from measurements (_inverse problem_).

HAWEN uses the Hybridizable Discontinuous Galerkin (HDG) method to solve the wave equation. The HDG method is a finite element method that allows for efficient parallelization of local operations and a reduction of the global problem size. This inherent parallelism suggests HAWEN as a good candidate for GPU acceleration.

This work presents a first exploration of methods to accelerate HAWEN using CUDA. The profiling work helps us identify in the process two important bottlenecks that are solved by rewriting the equation as local linear solves rather than explicitly materializing matrix inverses and reordering loops and data structures to improve memory access patterns.

The resulting GPU offloading code remains experimental due to some limitations in compilers and libraries, but it shows promising results. The BLAS and data-oriented optimizations, instead, have currently been integrated into the main HAWEN codebase.