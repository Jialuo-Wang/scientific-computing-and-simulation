source("coursework/Part3_model.R")

community_size <- 100L
initial_focal_count <- 5L
n_steps <- 2000L
pilot_runs <- 100L
runs_per_job <- 50L
n_jobs <- 20L
active_advantage <- 0.10
grazing_frequency <- 0.5
bare_ground_steps <- 500L
checkpoints <- c(200L, 500L, 1000L)
checkpoints <- c(checkpoints[checkpoints < n_steps], n_steps)

mechanisms <- c("Neutral control", "Selective grazing", "Larger seeds", "Post-tillage bare ground")
combined_mechanism <- "Selective grazing + larger seeds"

recruitment_weights <- function(mechanism, step, grazing_event = FALSE) {
  switch(
    mechanism,
    "Neutral control" = c(focal = 1, background = 1),
    "Selective grazing" = c(focal = 1, background = if (grazing_event) 1 / (1 + active_advantage) else 1),
    "Larger seeds" = c(focal = 1 + active_advantage, background = 1),
    "Selective grazing + larger seeds" = c(
      focal = 1 + active_advantage,
      background = if (grazing_event) 1 / (1 + active_advantage) else 1
    ),
    "Post-tillage bare ground" = c(focal = if (step <= bare_ground_steps) 1 + active_advantage else 1,
                                   background = 1)
  )
}

# Check the grazing switch and the last event of the bare-ground window.
stopifnot(
  identical(recruitment_weights("Selective grazing", 1L), c(focal = 1, background = 1)),
  recruitment_weights("Selective grazing", 1L, TRUE)[["background"]] < 1,
  recruitment_weights("Larger seeds", n_steps)[["focal"]] == 1 + active_advantage,
  recruitment_weights("Post-tillage bare ground", bare_ground_steps)[["focal"]] == 1 + active_advantage,
  recruitment_weights("Post-tillage bare ground", bare_ground_steps + 1L)[["focal"]] == 1,
  identical(recruitment_weights(combined_mechanism, 1L), c(focal = 1 + active_advantage, background = 1)),
  isTRUE(all.equal(unname(Reduce(`/`, recruitment_weights(combined_mechanism, 1L, TRUE))),
                   (1 + active_advantage)^2))
)

first_local_loss <- function(mechanism) {
  community <- c(rep(1L, initial_focal_count), rep(2L, community_size - initial_focal_count))
  uses_grazing <- mechanism %in% c("Selective grazing", combined_mechanism)
  for (step in seq_len(n_steps)) {
    grazing_event <- uses_grazing && runif(1) < grazing_frequency
    weights <- recruitment_weights(mechanism, step, grazing_event)
    community <- weighted_step(community, weights[["focal"]] - 1, weights[["background"]])$community
    if (!any(community == 1L)) {
      return(step)
    }
    if (all(community == 1L)) {
      break
    }
  }
  NA_integer_
}

make_seeds <- function(master_seed, runs) {
  set.seed(master_seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  matrix(sample.int(.Machine$integer.max, runs * length(mechanisms)),
         nrow = runs, dimnames = list(NULL, mechanisms))
}

simulate_batch <- function(seeds) {
  vapply(mechanisms, function(mechanism) {
    vapply(seeds[, mechanism], function(seed) {
      set.seed(seed)
      first_local_loss(mechanism)
    }, integer(1))
  }, integer(nrow(seeds)))
}

batch_rows <- function(job_id) {
  (job_id - 1L) * runs_per_job + seq_len(runs_per_job)
}

# Persist the design with each job output so that incompatible batches are rejected.
design <- list(
  community_size = community_size,
  initial_focal_count = initial_focal_count,
  n_steps = n_steps,
  active_advantage = active_advantage,
  grazing_frequency = grazing_frequency,
  bare_ground_steps = bare_ground_steps,
  mechanisms = mechanisms
)

write_results <- function(extinction_steps, output_stem, figure_title,
                          scenario_column = "mechanism") {
  n_replicates <- nrow(extinction_steps)
  scenarios <- colnames(extinction_steps)
  positions <- seq_along(scenarios)
  time_steps <- 0:n_steps
  cumulative <- apply(extinction_steps, 2, function(steps) {
    findInterval(time_steps, sort(steps, na.last = NA)) / n_replicates
  })
  checkpoint_proportions <- t(cumulative[match(checkpoints, time_steps), , drop = FALSE])
  colnames(checkpoint_proportions) <- paste0("loss_by_event_", checkpoints)
  summary <- data.frame(
    mechanism = scenarios,
    runs = n_replicates,
    checkpoint_proportions,
    runs_present_at_end = colSums(is.na(extinction_steps)),
    row.names = NULL
  )
  names(summary)[1] <- scenario_column
  intervals <- vapply(summary$runs_present_at_end, function(n_present) {
    binom.test(n_replicates - n_present, n_replicates)$conf.int
  }, numeric(2))
  summary$lower_95_at_end <- intervals[1, ]
  summary$upper_95_at_end <- intervals[2, ]
  print(summary, row.names = FALSE)
  write.csv(summary, paste0(output_stem, ".csv"), row.names = FALSE)

  colours <- c("#333333", "#205CA4", "#287F6A", "#B8342B", "#79429B")[positions]
  cairo_pdf(paste0(output_stem, ".pdf"), width = 11, height = 5.4)
  par(mfrow = c(1, 2), mar = c(5.6, 4.7, 2.3, 1), oma = c(0, 0, 1.8, 0), las = 1)
  plot(time_steps, cumulative[, 1], type = "n", xaxt = "n", ylim = c(0, 1),
       xlab = "Death-replacement events", ylab = "Cumulative proportion of local loss")
  axis(1, at = c(0L, checkpoints))
  abline(v = checkpoints, col = "grey85", lty = 3)
  matlines(time_steps, cumulative, type = "s", col = colours, lty = positions, lwd = 2)
  legend("bottomright", legend = scenarios, col = colours, lty = positions, lwd = 2,
         bty = "n", cex = 0.78)
  mtext("(a)", side = 3, line = 0.45, adj = 0, font = 2)

  plot(positions, rep(0, length(positions)), type = "n",
       xlim = c(0.55, length(positions) + 0.45), ylim = c(0, n_steps * 1.165),
       xaxt = "n", yaxt = "n",
       xlab = "", ylab = "First event with no focal plants")
  axis(1, at = positions, labels = c("Neutral\ncontrol", "Selective\ngrazing",
                                    "Larger\nseeds", "Post-tillage\nbare ground",
                                    "Grazing +\nlarger seeds")[positions],
       cex.axis = 0.78)
  axis(2, at = seq(0, n_steps, by = 500))
  abline(h = n_steps, col = "grey70", lty = 2)
  text(mean(positions), n_steps * 1.125,
       sprintf("Focal plants present at event %s (runs / total)", format(n_steps, big.mark = ",")),
       cex = 0.76)
  set.seed(721L)
  for (i in positions) {
    observed <- extinction_steps[, i]
    observed <- observed[!is.na(observed)]
    points(i + runif(length(observed), -0.24, 0.24), observed,
           pch = 16, cex = 0.52, col = adjustcolor(colours[i], alpha.f = 0.45))
  }
  persistence_labels <- sprintf("%d/%s", summary$runs_present_at_end,
                                format(n_replicates, big.mark = ","))
  text(positions, n_steps * 1.048, persistence_labels, col = colours, cex = 0.83)
  mtext("(b)", side = 3, line = 0.45, adj = 0, font = 2)
  mtext(figure_title,
        side = 3, outer = TRUE, line = 0.3, font = 2, cex = 0.95)
  invisible(dev.off())
}

# Keep the command-line interface separate from the shared model functions.
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  stopifnot(length(args) <= 2L)
  mode <- if (length(args)) args[[1]] else "pilot"
  output_dir <- if (length(args) == 2L) args[[2]] else "results/part3_grassland_cluster"

  if (mode == "pilot") {
    stopifnot(length(args) <= 1L)
    dir.create("results", showWarnings = FALSE)
    pilot <- simulate_batch(make_seeds(720L, pilot_runs))
    write_results(pilot, "results/part3_grassland_pilot",
                  sprintf("Grassland recruitment mechanisms: local pilot (%d runs per scenario)", pilot_runs))
  } else if (mode %in% c("batch", "summarise")) {
    all_seeds <- make_seeds(724L, n_jobs * runs_per_job)

    if (mode == "batch") {
      job_id <- suppressWarnings(as.integer(Sys.getenv("PBS_ARRAY_INDEX")))
      stopifnot(length(job_id) == 1L, job_id %in% seq_len(n_jobs))
      seeds <- all_seeds[batch_rows(job_id), , drop = FALSE]
      start <- proc.time()[["elapsed"]]
      batch <- list(job_id = job_id, design = design, seeds = seeds,
                    extinction_steps = simulate_batch(seeds))

      dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
      output_file <- file.path(output_dir, sprintf("grassland_job_%02d.rds", job_id))
      saveRDS(batch, output_file)
      cat("Saved:", output_file, "\nElapsed seconds:", proc.time()[["elapsed"]] - start, "\n")
    } else {
      job_ids <- seq_len(n_jobs)
      files <- file.path(output_dir, sprintf("grassland_job_%02d.rds", job_ids))
      missing <- files[!file.exists(files)]
      if (length(missing)) {
        stop("Missing cluster outputs: ", paste(basename(missing), collapse = ", "))
      }

      results <- lapply(job_ids, function(id) {
        batch <- readRDS(files[[id]])
        steps <- batch$extinction_steps
        if (!identical(batch$job_id, id) || !identical(batch$design, design) ||
            !identical(batch$seeds, all_seeds[batch_rows(id), , drop = FALSE]) ||
            !is.integer(steps) || !identical(dim(steps), c(runs_per_job, length(mechanisms))) ||
            !identical(colnames(steps), mechanisms) ||
            !all(is.na(steps) | (steps >= 1L & steps <= n_steps))) {
          stop("Incompatible design or invalid extinction records in ", files[[id]])
        }
        steps
      })
      combined <- do.call(rbind, results)
      write_results(combined, file.path(output_dir, "part3_grassland"),
                    sprintf("Grassland recruitment mechanisms (%s runs per scenario)",
                            format(nrow(combined), big.mark = ",")))
    }
  } else {
    stop("Unknown mode. Use pilot, batch or summarise.")
  }
}
