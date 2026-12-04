source("coursework/Part3_model.R")

set.seed(123)
before <- c(1L, 1L, 2L, 2L)
trial <- weighted_step(before, advantage = 0.02)

print(trial)

stopifnot(
  length(trial$community) == length(before),
  trial$dead != trial$parent,
  trial$community[trial$dead] == before[trial$parent],
  identical(trial$weights, ifelse(before[trial$eligible_parents] == 1L, 1.02, 1))
)

cat("Weighted replacement test passed\n")
initial_community <- c(rep(1L, 5), rep(2L, 95))
n_steps <- 2000L

set.seed(456)
trial_run <- simulate_focal_species(initial_community, n_steps, advantage = 0.02)

stopifnot(
  trial_run$focal_count[1] == 5L,
  length(trial_run$focal_count) == n_steps + 1L,
  all(abs(diff(trial_run$focal_count)) <= 1L)
)

cat("Initial A count:", trial_run$focal_count[1], "\n")
cat("Final A count:", tail(trial_run$focal_count, 1), "\n")
cat("First extinction step:", trial_run$extinction_step, "\n")

n_replicates <- 50L
advantages <- c(0, 0.02, 0.05, 0.10)

set.seed(789)
extinction_steps <- lapply(advantages, function(advantage) {
  replicate(n_replicates, {
    simulate_focal_species(
      initial_community, n_steps, advantage = advantage
    )$extinction_step
  })
})

extinction_counts <- vapply(
  extinction_steps,
  function(steps) sum(!is.na(steps)),
  integer(1)
)

print(data.frame(
  advantage = advantages,
  simulations = n_replicates,
  extinctions = extinction_counts,
  extinction_probability = extinction_counts / n_replicates
), row.names = FALSE)
