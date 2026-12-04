# Part One: Demographic population model

# Load the demographic model functions
source("coursework/Demographic.R")
# 1. Growth matrix
growth_matrix <- matrix(
  c(
    0.1, 0.0, 0.0, 0.0,
    0.5, 0.4, 0.0, 0.0,
    0.0, 0.4, 0.7, 0.0,
    0.0, 0.0, 0.25, 0.4
  ),
  nrow = 4,
  ncol = 4,
  byrow = TRUE
)

# 2. Reproduction matrix
reproduction_matrix <- matrix(
  c(
    0.0, 0.0, 0.0, 2.6,
    0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 0.0
  ),
  nrow = 4,
  ncol = 4,
  byrow = TRUE
)

# 3. Projection matrix
projection_matrix <- growth_matrix + reproduction_matrix

# 4. Clutch-size probability distribution
clutch_distribution <- c(
  0.06, 0.08, 0.13, 0.15, 0.16,
  0.18, 0.15, 0.06, 0.03
)

draw_part1_panel_a <- function(simulation_length = 24L) {
  det_result <- deterministic_simulation(
    initial_state = c(0, 0, 0, 10),
    projection_matrix = projection_matrix,
    simulation_length = simulation_length
  )

  # Calculate the deterministic trajectory for 100 adults
  det_result_100 <- deterministic_simulation(
    initial_state = c(0, 0, 0, 100),
    projection_matrix = projection_matrix,
    simulation_length = simulation_length
  )

  # The first value is at time 0
  time_steps <- 0:simulation_length

  set.seed(123)

  simulate_stochastic <- function(n_adults) {
    stochastic_simulation(
      initial_state = c(0, 0, 0, n_adults),
      growth_matrix = growth_matrix,
      reproduction_matrix = reproduction_matrix,
      clutch_distribution = clutch_distribution,
      simulation_length = simulation_length
    )
  }

  stoch_10 <- replicate(3, simulate_stochastic(10))
  stoch_100 <- replicate(3, simulate_stochastic(100))

  # Zeros cannot be plotted on a logarithmic axis
  stoch_10_plot <- replace(stoch_10, stoch_10 == 0, NA)
  stoch_100_plot <- replace(stoch_100, stoch_100 == 0, NA)

  colours <- c("#205CA4", "#B8342B")


  plot(
    time_steps, det_result,
    type = "l", col = colours[1], lwd = 2,
    log = "y",
    ylim = range(det_result, det_result_100,
               stoch_10_plot, stoch_100_plot, na.rm = TRUE),
    xlab = "Time step",
    ylab = "Total population size"
  )

  lines(time_steps, det_result_100, col = colours[2], lwd = 2)
  for (i in 1:3) {
    lines(time_steps, stoch_10_plot[, i], col = colours[1], lty = 2)
    lines(time_steps, stoch_100_plot[, i], col = colours[2], lty = 2)
  }

  legend(
    "topleft",
    legend = c("10 initial adults", "100 initial adults"),
    col = colours,
    lty = 1,
    lwd = 2, cex = 0.8, bty = "n"
  )

  legend(
    "bottomright",
    legend = c("Deterministic", "Stochastic"),
    col = "black",
    lty = c(1, 2),
    lwd = 2, cex = 0.8, bty = "n"
  )
}
