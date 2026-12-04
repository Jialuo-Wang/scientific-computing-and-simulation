source("coursework/Part3_model.R")

job_id <- suppressWarnings(as.integer(Sys.getenv("PBS_ARRAY_INDEX")))
stopifnot(!is.na(job_id), job_id %in% seq_len(20L))

args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)
output_dir <- if (length(args)) args[[1]] else "results/part3_cluster"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

advantages <- c(0, 0.02, 0.05, 0.10)
n_replicates <- 50L
n_steps <- 2000L
initial_community <- c(rep(1L, 5), rep(2L, 95))

# A fixed master seed generates a different seed for every simulation.
set.seed(301L)
runs_per_job <- length(advantages) * n_replicates
seeds <- sample.int(.Machine$integer.max, 20L * runs_per_job)
outcomes <- data.frame(
  job_id = job_id,
  advantage = rep(advantages, each = n_replicates),
  replicate = rep(seq_len(n_replicates), times = length(advantages)),
  seed = seeds[(job_id - 1L) * runs_per_job + seq_len(runs_per_job)]
)
outcomes$extinction_step <- NA_integer_

start_time <- proc.time()[["elapsed"]]
for (i in seq_len(nrow(outcomes))) {
  set.seed(outcomes$seed[i])
  run <- simulate_focal_species(initial_community, n_steps, outcomes$advantage[i])
  outcomes$extinction_step[i] <- run$extinction_step
}

output_file <- file.path(output_dir, sprintf("part3_job_%02d.rds", job_id))
saveRDS(outcomes, output_file)
cat("Saved:", output_file, "\n")
cat("Elapsed seconds:", proc.time()[["elapsed"]] - start_time, "\n")
