args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)
input_dir <- if (length(args)) args[[1]] else "results/part3_cluster"

advantages <- c(0, 0.02, 0.05, 0.10)
job_ids <- seq_len(20L)
files <- file.path(input_dir, sprintf("part3_job_%02d.rds", job_ids))
if (any(!file.exists(files))) {
  stop("Missing cluster outputs: ", paste(basename(files[!file.exists(files)]), collapse = ", "))
}

jobs <- lapply(job_ids, function(id) {
  job <- readRDS(files[[id]])
  if (nrow(job) != 200L || !all(job$job_id == id) ||
      !identical(sort(job$advantage), rep(advantages, each = 50L)) ||
      anyNA(job$seed) || anyDuplicated(job$seed) ||
      !all(is.na(job$extinction_step) | job$extinction_step %in% seq_len(2000L))) {
    stop("Unexpected simulation records in ", files[[id]])
  }
  job
})
outcomes <- do.call(rbind, jobs)
stopifnot(!anyDuplicated(outcomes$seed))

steps_by_advantage <- split(outcomes$extinction_step, outcomes$advantage)
simulations <- lengths(steps_by_advantage)
extinctions <- vapply(steps_by_advantage, function(x) sum(!is.na(x)), integer(1))
intervals <- mapply(function(events, total) {
  binom.test(events, total)$conf.int
}, extinctions, simulations)

summary <- data.frame(
  advantage = advantages, simulations = unname(simulations),
  extinctions = unname(extinctions), probability = unname(extinctions / simulations),
  lower_95 = intervals[1, ], upper_95 = intervals[2, ], row.names = NULL
)
print(summary, row.names = FALSE)
write.csv(summary, file.path(input_dir, "part3_extinction_summary.csv"), row.names = FALSE)

colours <- c("#313131", "#205CA4", "#287F6A", "#B8342B")
time_steps <- 0:2000
cumulative_extinction <- vapply(steps_by_advantage, function(steps) {
  findInterval(time_steps, sort(steps, na.last = NA)) / length(steps)
}, numeric(length(time_steps)))

# Keep all replicates in the denominator at every checkpoint.
checkpoints <- c(200L, 500L, 1000L, 2000L)
checkpoint_probabilities <- t(cumulative_extinction[match(checkpoints, time_steps), ])
colnames(checkpoint_probabilities) <- paste0("extinction_by_step_", checkpoints)
step_at_50_percent <- apply(cumulative_extinction, 2, function(proportions) {
  time_steps[match(TRUE, proportions >= 0.5)]
})
timing_summary <- data.frame(
  advantage = advantages,
  checkpoint_probabilities,
  step_at_50_percent = step_at_50_percent,
  row.names = NULL
)
print(timing_summary, row.names = FALSE)
write.csv(timing_summary, file.path(input_dir, "part3_extinction_timing.csv"), row.names = FALSE)

cairo_pdf(file.path(input_dir, "part3_extinction.pdf"), width = 10, height = 4.6)
par(mfrow = c(1, 2), mar = c(4.3, 4.5, 2.1, 0.9), las = 1)
matplot(
  time_steps, cumulative_extinction, type = "n", xaxt = "n", ylim = c(0, 1),
  xlab = "Death-replacement events", ylab = "Cumulative extinction proportion"
)
abline(v = checkpoints, col = "grey85", lty = 3)
abline(h = 0.5, col = "grey70", lty = 2)
matlines(time_steps, cumulative_extinction, type = "s", lty = 1:4, lwd = 2,
         col = colours)
axis(1, at = c(0L, checkpoints))
legend("bottomright", legend = paste0(100 * advantages, "% advantage"),
       col = colours, lty = 1:4, lwd = 2, bty = "n")
mtext("(a)", side = 3, adj = 0, font = 2, line = 0.5)

group_positions <- seq_along(advantages)
plot(
  group_positions, step_at_50_percent, type = "n",
  xlim = c(0.5, length(advantages) + 0.5), ylim = c(0, 2300),
  xaxt = "n", yaxt = "n",
  xlab = "Reproductive advantage (%)", ylab = "First event at which A reaches zero"
)
axis(1, at = group_positions, labels = 100 * advantages)
axis(2, at = seq(0, max(time_steps), by = 500))
abline(h = max(time_steps), col = "grey70", lty = 2)
text(mean(group_positions), 2230, "Runs with A still present at event 2,000", cex = 0.8)

# Spread the points horizontally for legibility without changing event times.
set.seed(1L)
for (i in group_positions) {
  observed <- steps_by_advantage[[i]]
  extinct <- observed[!is.na(observed)]
  points(group_positions[i] + runif(length(extinct), -0.26, 0.26), extinct,
         pch = 16, cex = 0.42, col = adjustcolor(colours[i], alpha.f = 0.34))
  text(group_positions[i], 2090, sum(is.na(observed)), col = colours[i], cex = 0.83)
}
mtext("(b)", side = 3, adj = 0, font = 2, line = 0.5)
invisible(dev.off())
