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

# Read the task number supplied by PBS
job_id <- as.integer(Sys.getenv("PBS_ARRAY_INDEX"))
stopifnot(!is.na(job_id), job_id >= 1L, job_id <= 20L)

initial_sizes <- c(3, 10, 30, 100)
n_repeats <- 40
simulation_length <- 120
results_by_size <- list()

set.seed(job_id)
start_time <- proc.time()[["elapsed"]]

for (n_adults in initial_sizes) {
  extinct <- replicate(n_repeats, {
    trial <- stochastic_simulation(
      initial_state = c(0, 0, 0, n_adults),
      growth_matrix = growth_matrix,
      reproduction_matrix = reproduction_matrix,
      clutch_distribution = clutch_distribution,
      simulation_length = simulation_length
    )

    stopifnot(length(trial) == simulation_length + 1, trial[1] == n_adults)
    trial[simulation_length + 1] == 0
  })

  results_by_size[[as.character(n_adults)]] <- extinct
}

output_file <- sprintf("coursework/part1_b_job_%02d.RDA", job_id)
save(results_by_size, job_id, file = output_file)

cat("Saved:", output_file, "\n")
cat("Elapsed seconds:", proc.time()[["elapsed"]] - start_time, "\n")