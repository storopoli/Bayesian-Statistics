// colors
#let julia-purple = rgb("#9558b2")
#let julia-blue = rgb("#4063d8")
#let julia-green = rgb("#389826")
#let julia-red = rgb("#cb3c33")

// functions
#let binormal(x, y, μ_a, σ_a, μ_b, σ_b, ρ) = (
  calc.exp(
    -(
      calc.pow((x - μ_a) / σ_a, 2)
        + calc.pow((y - μ_b) / σ_b, 2)
        - (2 * ρ)
          * (
            (x - μ_a) / σ_a
          )
          * ((y - μ_b) / σ_b)
    )
      / (2 * (1 - calc.pow(ρ, 2))),
  )
    / (
      2 * calc.pi * σ_a * σ_b * calc.pow(1 - calc.pow(ρ, 2), 0.5)
    )
)
#let conditionalbinormal(x, y_c, μ_a, σ_a, μ_b, σ_b, ρ) = (
  gaussian(
    x,
    μ_a + ρ * (σ_a / σ_b) * (y_c - μ_b),
    σ_a * calc.sqrt(1 - calc.pow(ρ, 2)),
  )
)
#let discreteuniform(a, b) = 1 / (b - a + 1)
#let binomial(x, n, p) = (
  calc.fact(n)
    / (calc.fact(x) * calc.fact(n - x))
    * calc.pow(p, x)
    * calc.pow(
      1 - p,
      n - x,
    )
)
#let poisson(x, λ) = calc.pow(λ, x) * calc.exp(-λ) / calc.fact(x)
#let negativebinomial(x, r, p) = (
  calc.fact(x + r - 1)
    / (calc.fact(r - 1) * calc.fact(x))
    * (
      calc.pow(1 - p, x) * calc.pow(p, r)
    )
)
#let continuousuniform(a, b) = 1 / (b - a)
#let gaussian(x, μ, σ) = (
  1
    / (σ * calc.sqrt(2 * calc.pi))
    * calc.exp(
      -(calc.pow(x - μ, 2))
        / (
          2 * calc.pow(σ, 2)
        ),
    )
)
#let sumtwonormals(x_a, x_b, μ_a, σ_a, w_a, μ_b, σ_b, w_b) = (
  (w_a * gaussian(x_a, μ_a, σ_a)) + (w_b * gaussian(x_b, μ_b, σ_b))
)
#let lognormal(x, μ, σ) = (
  1
    / (x * σ * calc.sqrt(2 * calc.pi))
    * calc.exp(
      -(
        calc.pow(calc.ln(x) - μ, 2)
      )
        / (2 * calc.pow(σ, 2)),
    )
)
#let exponential(x, λ) = λ * calc.exp(-λ * x)
#let gamma(z) = {
  // Lanczos approximation (g = 7, n = 9)
  let p = (
    0.99999999999980993,
    676.5203681218851,
    -1259.1392167224028,
    771.32342877765313,
    -176.61502916214059,
    12.507343278686905,
    -0.13857109526572012,
    9.9843695780195716e-6,
    1.5056327351493116e-7,
  )
  if z < 0.5 {
    // reflection formula
    calc.pi / (calc.sin(calc.pi * z) * gamma(1 - z))
  } else {
    let w = z - 1
    let x = p.at(0)
    for i in range(1, 9) { x += p.at(i) / (w + i) }
    let t = w + 7.5
    calc.sqrt(2 * calc.pi) * calc.pow(t, w + 0.5) * calc.exp(-t) * x
  }
}
#let gammadist(x, α, θ) = (
  calc.pow(x, α - 1) * calc.exp(-x / θ) / (gamma(α) * calc.pow(θ, α))
)
#let student(x, ν) = (
  gamma((ν + 1) / 2)
    / (calc.sqrt(ν * calc.pi) * gamma(ν / 2))
    * calc.pow(
      1 + (calc.pow(x, 2) / ν),
      (-(ν + 1) / 2),
    )
)
#let cauchy(x, μ, σ) = 1 / (calc.pi * σ * (1 + (calc.pow((x - μ) / σ, 2))))
#let beta(x, α, β) = (
  calc.pow(x, α - 1)
    * calc.pow(1 - x, β - 1)
    / (
      (gamma(α) * gamma(β)) / gamma(α + β)
    )
)
#let logistic(x) = 1 / (1 + calc.exp(-x))
#let normcdf(x, μ, σ) = (
  1
    / (
      1 + calc.exp(-0.07056 * calc.pow(((x - μ) / σ), 3) - 1.5976 * (x - μ) / σ)
    )
)
#let logodds(p) = calc.ln(p / (1 - p))
#let laplace(x, b) = (1 / (2 * b)) * calc.exp(-calc.abs(x) / b)
#let hs(x, λ, τ) = gaussian(x, 0, calc.sqrt(calc.pow(λ, 2) * calc.pow(τ, 2)))
// exp(x) E_1(x) for x > 0, where E_1 is the exponential integral
#let expe1(x) = {
  if x <= 1 {
    // power series: E_1(x) = -γ - ln(x) - sum_(k >= 1) (-x)^k / (k k!)
    let s = 0.0
    let term = 1.0
    for k in range(1, 25) {
      term *= -x / k
      s -= term / k
    }
    calc.exp(x) * (-0.5772156649015329 - calc.ln(x) + s)
  } else {
    // continued fraction 1 / (x + 1 - 1 / (x + 3 - 4 / (x + 5 - ...)))
    let f = 0.0
    for k in range(80, 0, step: -1) {
      f = k * k / (x + 2 * k + 1 - f)
    }
    1 / (x + 1 - f)
  }
}
// marginal density of the horseshoe prior, i.e. hs(x, λ, τ) with
// λ ~ Cauchy⁺(0, 1) integrated out: exp(z) E_1(z) / (τ sqrt(2 π³)) with
// z = x² / (2 τ²). It is unbounded at x = 0.
#let horseshoe(x, τ) = {
  let z = calc.max(calc.pow(x / τ, 2) / 2, 1e-12)
  expe1(z) / (τ * calc.sqrt(2 * calc.pow(calc.pi, 3)))
}
#let f2jacobian(x) = calc.pow(x, -2)
#let f2exponential(x, λ) = λ * calc.exp(-λ * (1 / x - 1))
#let shrinkagelaplace(x, ρ) = f2exponential(x, ρ) * f2jacobian(x)
