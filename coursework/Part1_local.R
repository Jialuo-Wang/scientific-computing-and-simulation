source("coursework/Part1_panel_a.R")

# 5. Initial population: 10 adults
initial_state <- c(0, 0, 0, 10)

# 6. Simulation duration
simulation_length <- 24

# Test deterministic and stochastic simulations

set.seed(123)

# Deterministic simulation: 10 adults
det_result <- deterministic_simulation(
  initial_state = initial_state,
  projection_matrix = projection_matrix,
  simulation_length = 24
)

# Stochastic simulation: 10 adults
stoch_result <- stochastic_simulation(
  initial_state = initial_state,
  growth_matrix = growth_matrix,
  reproduction_matrix = reproduction_matrix,
  clutch_distribution = clutch_distribution,
  simulation_length = 24
)

# Check results
print(det_result)
print(stoch_result)

stopifnot(
  length(det_result) == 25,
  length(stoch_result) == 25,
  all(stoch_result >= 0),
  all(stoch_result == floor(stoch_result))
)
# Save the draft of panel a.
png("coursework/part1_panel_a_draft.png", width = 900, height = 600)
draw_part1_panel_a(simulation_length)
invisible(dev.off())

# Panel b: local test for four initial population sizes
set.seed(456)

initial_sizes <- c(3, 10, 30, 100)
n_repeats <- 10

results_by_size <- list()

for (n_adults in initial_sizes) {
  extinct <- replicate(n_repeats, {
    trial <- stochastic_simulation(
      initial_state = c(0, 0, 0, n_adults),
      growth_matrix = growth_matrix,
      reproduction_matrix = reproduction_matrix,
      clutch_distribution = clutch_distribution,
      simulation_length = 120
    )

    stopifnot(length(trial) == 121, trial[1] == n_adults)
    trial[121] == 0
  })
  results_by_size[[as.character(n_adults)]] <- extinct
  cat(
    "Initial adults:", n_adults,
    "| Extinct:", sum(extinct), "out of", n_repeats,
    "| Estimated probability:", mean(extinct), "\n"
  )
}
save(results_by_size, file = "coursework/part1_b_local_test.RDA")
