#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node
#import "../resources/graphs/hawen_schema.typ": hawen-schema
#import "@preview/cetz:0.4.0"
#import "@preview/lilaq:0.4.0" as lq
#import "../resources/graphs/fem_dg_hdg.typ": fem-dg-hdg-graph
#import "@preview/physica:0.9.5": *
#import "../resources/algorithms/forward_acoustic_problem.typ": (
  forward-acoustic-problem-alg,
)
#import "@preview/algorithmic:1.0.3"
#import "../template/src/lib.typ": balance
#import algorithmic: algorithm-figure

#let flo(term, color: red) = {
  text(color, [Flo: #term])
}

#let marc(body) = text(fill: blue, [Marc: #body])

= Numerical Simulations of Wave Propagation <numerical-prop>

The study of the propagation of waves in a medium is a well established field, the solutions of what are known as the _wave equations_ serve as the basis for many applications in a plethora of different fields such as Earth imaging, medical imaging or non-destructive testing. In the field of seismology, many challenging problems are still open, such as the study of earthquakes and their prediction. In this field, both the simulation of the wave propagation and the reconstruction of the medium properties are of great interest. The @HAWEN:short software that we use in this report is a library that is designed to solve the wave equation in the frequency domain and treat the quantitative inverse problem for the reconstruction of physical properties from wave measurements. In @hawen-chapter we will give a brief overview of the software and its capabilities. In @hdg-section we will talk about the @HDG method that is used to solve the problem efficiently and in a scalable manner in the software. This method will serve as the basis for the performance analysis in this work, where we will try to improve the speed of the solution of the wave equation by tackling the bottlenecks in the @HDG pipeline.

== The HAWEN Open-source Software <hawen-chapter>

The @HAWEN software @x-HAWENRepo is a Fortran-based library designed to simulate the propagation of mechanical waves in a given medium (what we will call from now on the _forward problem_). It is also used to reconstruct the physical properties of a non-directly accessible medium (the _inverse problem_) for problems in the frequency domain @x-HAWEN @x-FloPhD.

In the inverse problem, waves are measured at the receiver and are used to characterize the medium through which they propagate. This context arises in several fields, applications of the software range from medial imaging, geophysics, helio-seismology, and more. In @hawen-scheme we provide a schematic representation of the steps involved in the solution of the inverse problem in @HAWEN; from here we can notice that optimizing the time necessary for solving the _forward problem_ is key also in reducing the time needed to solve the _inverse problem_. The algorithm follows a classical optimization problem, where we minimize the difference between the observed measurements and the simulations.

#figure(
  placement: top,
  hawen-schema(),
  kind: image,
  alt: "An initial model of the medium feeds the forward wave simulation. In the inverse loop, simulated and measured data are compared, the misfit drives optimization, and the updated model feeds the next simulation.",
  caption: [The @HAWEN:short pipeline. The *forward simulation* is in the orange box with a double border. The dashed blue boxes show the steps of the *inverse problem*. This work covers only the forward problem.]
    + context {
      if not state("in-outline").get() { linebreak(justify: true) }
    },
) <hawen-scheme>

@HAWEN is designed specifically with large scale problems in mind and it is currently deployed on supercomputers. It leverages a combination of @MPI:short and OpenMP to achieve a high level of parallelism on @CPU:short. An example of the problems the software is designed for can be seen in @earth-hawen @x-HAWENWebsite, where the @PREM:both @x-PREM model of our planet is used to simulate the propagation of elastic waves through the Earth.

A specificity of @HAWEN is the usage of the @HDG method @x-HDG for the discretization of the wave equation, which will be covered in more details in @hdg-section. More generally, we know that we can identify three computationally intensive steps in the @HAWEN pipeline:

- The *discretization* step, where the global matrix is built with the @HDG method from each cell of the mesh. In particular this step involves an embarrassingly parallel loop over all cells with local-to-the-cell dense matrix operations for the solution of the @HDG problem.

- The *factorization* step: the linear system that is computed in @hdg-section is solved using a sparse solver, @MUMPS:short (see @mumps-section for more details), the most expensive operation is really the factorization of the matrix, given that the code relies on a direct solver, rather than an iterative one. Once factorized, the actual solve step is relatively fast. This choice allows solving for multiple right-hand sides relatively cheaply (factorization only has to be performed once).

- The *save* step, where the results of the simulation are saved to disk.

This work focuses mainly on improving the efficiency of the first two steps. For the first step, the goal will be to reduce the complexity of the matrix creation and offload part it to the @GPU. For the second step, we will explore a new direct sparse solver by NVIDIA, cuDSS (see @cudss-section for more details).

Some specific configurations also highlight other inefficiencies in the code. For example, a known problem, is that finding in which cell belongs a position currently uses a brute force approach. This results in particularly long mapping times for large 3D elastic benchmarks, but is something that is already being worked on, in particular, using the Barycentric Walk algorithm @x-BaryWalk. This will also not be a focus in our analysis due to it not being used very often in the code anyway.

#figure(
  placement: top,
  image("../resources/imgs/global-earth_simu.png",
    alt: "Two views of a spherical Earth simulation show the interior wave field on a cutaway and the field over the outer surface.",
  ),
  caption: [Propagation of elastic waves in the Earth in three-dimensions, using the @PREM:short Earth models for P- and S-wave speeds, density, and quality factors. The system is comprised of 30 millions of unknowns and used 2.7TB for the matrix factorization. The total computational time was 18 minutes on 1260 cores (90 @MPI:short processes and 14 threads for each process). Courtesy of Florian Faucher.]
    + context {
      if not state("in-outline").get() { linebreak(justify: true) }
    },
) <earth-hawen>

#heading(level: 2, context if state(
  "in-outline",
).get() [HDG Methods Applied to the Acoustic Wave Problem] else [
  #set text(hyphenate: false)
  Hybridizable Discontinuous Galerkin Methods Applied to the Acoustic Wave Problem])  <hdg-section>

The software relies on the @HDG method for the discretization of the wave equation in the frequency domain. Let us consider the acoustic wave equation, given by the scalar pressure field $p$, solution to:

$
  - nabla dot 1/(rho(bold(x))) nabla p(bold(x)) - omega^2 / kappa(bold(x)) p(bold(x)) = g(bold(x)) .
$ <acoustic-wave-equation>

Here the medium is characterized by the density $rho$ and the bulk modulus $kappa$ while $g$ represents the source. The angular frequency is represented with $omega$ and corresponds to $2 pi f$, where $f$ is the frequency. //The symbol $p$ is used to represent the scalar pressure field.

To solve numerically the wave propagation problem, one needs to discretize the equation. Several methods exist for solving such @PDE:pl, common ways include:

/ @FDM:pl: a class of numerical methods for solving differential equations by approximating derivatives through finite differences using formulas derived by the Taylor expansion. For example $f'(x)$ can be approximated by $ f'(x) approx (f(x + Delta x) - f(x - Delta x)) / (2 Delta x), $ where $Delta x$ is the step size.

/ Galerkin Methods: instead of approximating derivatives directly, these methods approximate the solution itself by expressing it as a combination of basis functions and solving the variational formulation of the problem.

Once the domain is discretized into cells #footnote[In the case of @HAWEN, the domain is discretized into cells which are simplexes.], one approach to solve the @PDE using Galerkin methods would be the @FEM. As can be seen in @fem-dg-hdg, this method results in a mesh where each triangle's solution are coupled with the neighboring triangle, limiting the potential for concurrent computations.

A first approach to tackle this problem is the usage of @DG methods, a class of @FEM:pl using completely discontinuous basis functions which results in embarrassingly high parallel efficiency @x-DiscontinousGalerkin. This characteristic makes it a good target for @GPU acceleration, #cite(<x-GPUDG>, form: "prose") explore this with good success and high occupancy. @DG also enables $frak(p)$-adaptivity, meaning that each cell in a mesh can have a different order, a characteristic that is particularly useful when dealing with complex media. The high computational cost associated with @DG due to the higher @DOF count, however, makes it very expensive, compared to traditional methods. To address this issue, the @HDG:both method is introduced.

Compared to traditional @DG methods, @HDG reduces significantly the number of globally coupled #lower[@DOF:long:pl], which can allow for a substantial reduction in the computational cost and memory usage @x-HDG. We see in @fem-dg-hdg, how @HDG introduces additional #lower[@DOF:long:pl] at the border of each cell. By ignoring the inner #lower[@DOF:long] in the global linear system, this method results in a smaller global matrix when using high order basis functions.

More specifically, following the derivation of #cite(<x-AdjointHDG>, form: "prose", supplement: [p.~5]), the domain is discretized in the @HDG formulation over the medium $Omega$ using a non overlapping partition. This mesh is denoted $cal(T)$ and is composed of $N$ cells $K_e$ such that

$
  cal(T) = union.big_(e = 1)^N K_e,
$

with their faces $cal(f)$ as

$
  Sigma = union.big_(k = 1)^N_Sigma cal(f)_k .
$


#figure(
  placement: top,
  fem-dg-hdg-graph(),
  alt: "Three drawings of the same pair of triangles compare the degrees of freedom. FEM shares nodes on the common edge, DG gives each triangle its own nodes, and HDG couples the elements using trace unknowns on the edges.",
  caption: [Comparison of degrees of freedom in a mesh with the @FEM:short method, @DG:short and @HDG:short using the Lagrange basis function of order 4 for interpolation. In this case, we see that, by using only the degrees of freedom of the faces, we reduce the number of unknowns from, 30 #sym.arrow 25; the higher the polynomial order, the greater the benefit from the @HDG:short formulation.]
    + context {
      if not state("in-outline").get() { linebreak(justify: true) }
    },
) <fem-dg-hdg>

The @HDG method works with the first-order formulation, therefore, in the context of acoustic wave propagation, considering a domain $Omega in RR^"dim"$ with boundary $Gamma$, @acoustic-wave-equation is rewritten in terms of the scalar pressure field $p : Omega -> CC$ and the vectorial velocity $bold(v) : Omega -> CC^"dim"$. Following #cite(<x-AdjointHDG>, form: "prose", supplement: [p.~3-4]), we obtain a system with the following equations:

$
  cases(
    - i omega rho(bold(x)) bold(v)(bold(x)) + gradient p(bold(x)) & = 0 & "in" &Omega,
    - i omega p (bold(x)) kappa(bold(x))^(-1) + gradient dot bold(v)(bold(x)) &= g(bold(x)) &"in" &Omega,
    - p(bold(x)) (sqrt(kappa(bold(x)) rho(bold(x))))^(-1) + bold(v)(bold(x)) dot bold(nu) &= 0 &"on" &Gamma,
  ),
$ <first-order-system>

where $bold(x)$ denotes the space of coordinates, for example in 3D ($"dim" = 3$) $bold(x) = {x, y, z}$, and $bold(nu)$ is the normal direction.

After assuming that the source function $f in L^2(Omega)$, we can rewrite the system in its variational formulation, meaning we will integrate the first with a test function $phi(bold(x)) in L^2(Omega)$ and the second with $bold(psi(bold(x))) in (L^2(Omega))^2$, where the symbol #sym.macron denotes the conjugation. This gives

$
  cases(
    integral_K_e (- i omega rho bold(v) dot accent(bold(psi), macron) + gradient p dot accent(bold(psi), macron)) d K_e &= 0,
    integral_K_e (- i omega kappa^(-1) p accent(phi, macron) + (gradient dot bold(v)) accent(phi, macron)) d K_e &= integral_K_e g accent(phi, macron) d K_e .
  )
$

Using a piecewise polynomial to represent the solutions (blue points in @fem-dg-hdg)

$
  p(bold(x))^((e)) = sum^(N_"dof"^((e)))_(k = 1) "p"_k^((e)) phi_k (bold(x)), space space space bold(v)^((e))_circle.filled.small = sum^(N_"dof"^((e)))_(k = 1) "v"^((e))_circle.filled.small phi_k (bold(x)).
$

Where the notation #sub(sym.circle.filled) indicates that the representation is the same for all dimensions and $phi$ corresponds to the Lagrange basis function, commonly used to interpolate points in a given data set which ensures the lowest degree polynomial. Similarly, for the absorbing boundary condition, we can use

$
  lambda | cal(f) = sum_(k = 1)^(hat(N)_"dof"^((cal(f)))) lambda_(k)^(cal(f)) xi_k(bold(x)), forall cal(f) in Sigma,
$

to represent the unknowns for the faces (red points in @fem-dg-hdg). Here $hat(N)_"dof"^((cal(f)))$ refers to the number of #lower[@DOF:long] for the face $cal(f)$. In both cases, the number of #lower[@DOF:long] depends on the order of the polynomial. Following #cite(<x-AdjointHDG>, form: "prose", supplement: [p.~8-9]), the @HDG system is defined on each cell as

$
  cases(
    AA_e U_e + CC_e cal(R)_e Lambda & = SS_e,
    sum_e cal(R)_e^TT (BB_e U_e + LL_e cal(R)_e Lambda) & = 0,
  ).
$

In this system our unknowns are grouped inside the tensors $U_e$ and $Lambda$. The other tensors are derived from the discretization of the first-order formulation. In particular, for the 2D acoustic case, the tensors $AA_e$, $CC_e$ and the unknowns $U_e$ and $Lambda$ have the following structure:

$
  AA_e & = mat(
    - chevron.l i omega kappa^(-1) phi_i | phi_j chevron.r_K_e + tau chevron.l phi_i | phi_j chevron.r_(partial K_e), chevron.l partial_x phi_i | phi_j chevron.r_K_e, chevron.l partial_y phi_i | phi_j chevron.r_K_e;
    - chevron.l phi_i | partial_x phi_j chevron.r_K_e, - chevron.l i omega rho phi_i | phi_j chevron.r_K_e, 0;
    - chevron.l phi_i | partial_y phi_j chevron.r_K_e, 0, - chevron.l i omega rho phi_i | phi_j chevron.r_K_e
  ), \
  CC_e & = mat(
    - tau chevron.l xi_k | phi_j chevron.r_(cal(f)_1), - tau chevron.l xi_k | phi_j chevron.r_(cal(f)_2), - tau chevron.l xi_k | phi_j chevron.r_(cal(f)_3);
    chevron.l xi_k | phi_j nu_x chevron.r_(cal(f)_1), chevron.l xi_k | phi_j nu_x chevron.r_(cal(f)_2), chevron.l xi_k | phi_j nu_x chevron.r_(cal(f)_3);
    chevron.l xi_k | phi_j nu_y chevron.r_(cal(f)_1), chevron.l xi_k | phi_j nu_y chevron.r_(cal(f)_2), chevron.l xi_k | phi_j nu_y chevron.r_(cal(f)_3)
  ), \
  U_e & = mat("p"_1^((e)), "p"_2^((e)), ..., "p"_(N_"dof"^((e)))^((e)), "v"_(x, 1)^((e)), ..., "v"_(y, N_"dof"^((e)))^((e)))^TT, \
  Lambda & = mat(lambda_1^((cal(f_1))), lambda_2^((cal(f_1))), ..., lambda^(cal(f)_N_Sigma)_(hat(N)_"dof"^((cal(f)_k))))^TT = mat(lambda_1, lambda_2, ..., lambda_(hat(N)_"dof"^Sigma))^TT.
$ <matrices-hdg>

Here the symbol $chevron.l dot | dot chevron.r$ denotes the inner product $chevron.l phi_1 | phi_2 chevron.r_K_e = integral_K_e phi_1 macron(phi_2) d K_e$. The index $i$ represents the rows while the index $j$ the columns and their values range from $1$ to $N_"dof"^((e))$. These integrals in particular will be computed using Gaussian quadrature rules @x-GaussQuad, where integrals are approximated as

$
  integral f(x) d x approx sum^n_(i = 1) w_i f(x_i),
$ <gauss-leg>

where
- $n$ is number of points used for the approximation
- $w_i$ are the weights associated to each point
- $x_i$ are the positions of the quadrature points, for example with Gauss-Legendre quadrature in the 1D case with the integral over the interval $[-1, 1]$, they correspond to the roots of the $n$#super[th] Legendre polynomial @x-LegendrePoly.

Notice in @matrices-hdg that $Lambda$ only contains coefficients for the faces, $cal(R)_e$ is defined as the _connectivity map_ and serves to associate the #lower[@DOF:long] of the faces of the cell $e$ such that

$
  cal(R)_e Lambda = Lambda |_(partial K_e).
$

Rewriting the unknowns for the volume integrals $U_e$ as $AA_e^(-1)(-CC_e cal(R)_e Lambda + SS_e)$ means that we can rewrite the system as

$
  sum_e cal(R)_e^TT (BB_e AA_e^(-1) (SS_e - CC_e cal(R)_e Lambda) + LL_e cal(R)_e Lambda) &= 0 \
  underbrace(sum_e cal(R)_e^TT (LL_e - BB_e AA_e^(-1) CC_e) cal(R)_e, cal(A)) Lambda &= underbrace(-sum_e cal(R)_e^TT BB_e AA_e^(-1) SS_e, cal(B)) \
  cal(A) Lambda &= cal(B).
$

Here we see the benefit of @HDG: by rewriting the system in a way that depends only on the #lower[@DOF:long] of the faces ($Lambda$), we can significantly reduce the size of the unknowns in the sparse system that is fed to the sparse solver, a topic that we discussed in @sparse-solvers. A summary of the algorithm can be seen in @forward-problem. The final system results in a very sparse matrix, solving it efficiently is one of the most challenging aspects of @HDG. As an example, #cite(<x-GPUHDG>, form: "prose") take advantage of the sparsity structure inherent in their problem to write an optimized _ad-hoc_ kernel to solve the system iteratively.

#block(breakable: false, forward-acoustic-problem-alg())

We will not discuss the @HDG method in any more detail as that would be out of scope for this work. Further reading and references can be found in the bibliography, in particular in the works of #cite(<x-AdjointHDG>, form: "prose") and #cite(<x-HDG>, form: "prose"). The performance analysis will specifically focus on the first two matrices $AA_e$ and $CC_e$ with the others being relatively inexpensive to compute. As a final remark, the key to an efficient @HDG implementation is a performant construction of the various matrices necessary to build the final system and optimized operations between the matrices.
