#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *

#new-section-slide("Backup Slides")

#slide(title: [How the Normal distribution arose
  #footnote[Origins can be traced back to Abraham de Moivre in 1738. A better explanation
    can be found by
    #link("http://www.stat.yale.edu/~pollard/Courses/241.fall2014/notes2014/Bin.Normal.pdf")[clicking here].]])[
  #text(size: 16pt)[

    $
      P(K = k) &= binom(n, k) p^k (1-p)^(n-k) \
      n! &≈ sqrt(2 π n) (n / e)^n \
      binom(n, k) p^k (1-p)^(n-k) &≈
      1 / (sqrt(2 π n p q)) e^(-((k - n p)^2) / (2 n p q)) quad "(for large" n")"
    $

    We know that in the binomial (with $q = 1 - p$): $op("E") = n p$ and
    $op("Var") = n p q$; hence replacing $op("E")$ by $μ$ and $op("Var")$ by $σ^2$:

    $
      binom(n, k) p^k (1-p)^(n-k) & ≈ 1 / (σ sqrt(2 π)) e^(-((k - μ)^2) / (2 σ^2))
                                    quad "(for large" n")"
    $
  ]
]

#slide(title: [QR Decomposition])[
  #text(size: 12pt)[
    In Linear Algebra 101, we learn that any matrix (even non-square ones) can be
    decomposed into a product of two matrices:

    - $bold(Q)$: an orthogonal matrix (its columns are orthogonal unit vectors, $bold(Q)^T bold(Q) = bold(I)$)
    - $bold(R)$: an upper-triangular matrix

    Now, we incorporate the QR decomposition into the linear regression model. Here
    I use the *thin* QR ($bold(Q)$ is $n × k$, $bold(R)$ is $k × k$), and
    additionally scale $bold(Q)$ and $bold(R)$ by $sqrt(n-1)$ so the columns of
    $bold(Q)^*$ have unit mean square (and unit sample variance when the columns
    of $bold(X)$ are centered); this is numerically more stable. Mathematically,
    the scaled thin QR decomposition is:

    $
      bold(X) &= bold(Q)^* bold(R)^* \
      bold(Q)^* &= bold(Q) dot sqrt(n - 1) \
      bold(R)^* &= 1 / (sqrt(n - 1)) dot bold(R) \
      bold(μ) &= α + bold(X) dot bold(β) \
      &= α + bold(Q)^* dot bold(R)^* dot bold(β) \
      &= α + bold(Q)^* dot (bold(R)^* dot bold(β)) \
      &= α + bold(Q)^* dot tilde(bold(β)), quad bold(β) = bold(R)^(*-1) tilde(bold(β))
    $

    Note that placing a weakly informative prior directly on $tilde(bold(β))$
    (denoted $bold(θ)$ in the Stan and Turing scripts) changes the implied prior
    on $bold(β)$ when the columns of $bold(X)$ are correlated; if an exact prior
    on $bold(β)$ is required, apply it to $bold(R)^(*-1) tilde(bold(β))$ instead.
  ]
]
