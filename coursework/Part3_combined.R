source("coursework/Part3_mechanisms.R")

args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)
mode <- if (length(args)) args[[1]] else "local"
stopifnot(mode %in% c("local", "batch", "summarise"))
combined_dir <- "results/part3_combined_cluster"

# Draw a new seed pool excluding the original formal experiment's seeds.
original_seeds <- make_seeds(724L, n_jobs * runs_per_job)
set.seed(833L)
total_runs <- n_jobs * runs_per_job
pool <- sample.int(.Machine$integer.max, total_runs + length(original_seeds))
combined_seeds <- head(pool[!pool %in% original_seeds], total_runs)

simulate_combined <- function(seeds) {
  vapply(seeds, function(seed) {
    set.seed(seed)
    first_local_loss(combined_mechanism)
  }, integer(1))
}

if (mode == "batch") {
  job_id <- suppressWarnings(as.integer(Sys.getenv("PBS_ARRAY_INDEX")))
  stopifnot(job_id %in% seq_len(n_jobs))
  seeds <- combined_seeds[batch_rows(job_id)]
  dir.create(combined_dir, recursive = TRUE, showWarnings = FALSE)
  file <- file.path(combined_dir, sprintf("combined_job_%02d.rds", job_id))
  saveRDS(list(id = job_id, design = design, seeds = seeds,
               steps = simulate_combined(seeds)), file)
  cat("Saved:", file, "\n")
} else {
  job_ids <- seq_len(n_jobs)
  original_dir <- "results/part3_grassland_cluster"
  original <- lapply(job_ids, function(id) {
    file <- file.path(original_dir, sprintf("grassland_job_%02d.rds", id))
    batch <- readRDS(file)
    stopifnot(identical(batch$job_id, id), identical(batch$design, design),
              identical(batch$seeds, original_seeds[batch_rows(id), , drop = FALSE]))
    batch$extinction_steps
  })
  baseline <- do.call(rbind, original)

  if (mode == "local") {
    combined <- simulate_combined(combined_seeds)
    label <- "Combined scenario run locally"
    stem <- "results/part3_combined_local"
  } else {
    batches <- lapply(job_ids, function(id) {
      file <- file.path(combined_dir, sprintf("combined_job_%02d.rds", id))
      batch <- readRDS(file)
      stopifnot(identical(batch$id, id), identical(batch$design, design),
                identical(batch$seeds, combined_seeds[batch_rows(id)]),
                is.integer(batch$steps), length(batch$steps) == runs_per_job,
                all(is.na(batch$steps) | (batch$steps >= 1L & batch$steps <= n_steps)))
      batch$steps
    })
    combined <- unlist(batches, use.names = FALSE)
    label <- "All scenarios run on HPC"
    stem <- file.path(combined_dir, "part3_combined")
  }

  outcomes <- cbind(baseline, combined)
  colnames(outcomes) <- c(mechanisms, combined_mechanism)
  title <- sprintf("Grassland recruitment (%s runs per scenario). %s",
                   format(nrow(outcomes), big.mark = ","), label)
  write_results(outcomes, stem, title, scenario_column = "scenario")
}
