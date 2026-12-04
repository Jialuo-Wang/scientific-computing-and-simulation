# With no arguments, plot the local trial. Pass the directory containing
# the 20 downloaded cluster results to produce the formal panel.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)

local_test <- length(args) == 0L
results_dir <- if (local_test) "coursework" else args[[1]]
job_ids <- if (local_test) 1L else seq_len(20L)
files <- file.path(results_dir, sprintf("part1_b_job_%02d.RDA", job_ids))
if (any(!file.exists(files))) {
  stop("Missing result files: ", paste(files[!file.exists(files)], collapse = ", "))
}

initial_sizes <- c(3L, 10L, 30L, 100L)
size_labels <- as.character(initial_sizes)
totals <- data.frame(
  initial_adults = initial_sizes,
  simulations = 0L,
  extinctions = 0L
)

for (i in seq_along(files)) {
  job <- new.env()
  load(files[[i]], envir = job)
  counts <- job$results_by_size
  if (!isTRUE(job$job_id == job_ids[[i]]) ||
      !is.list(counts) ||
      !identical(sort(names(counts)), sort(size_labels))) {
    stop("Unexpected job ID or population groups in ", files[[i]])
  }

  counts <- counts[size_labels]
  valid <- vapply(counts, function(x) {
    is.logical(x) && length(x) == 40L && !anyNA(x)
  }, logical(1))
  if (!all(valid)) {
    stop("Expected 40 valid extinction outcomes per group in ", files[[i]])
  }

  totals$simulations <- totals$simulations + lengths(counts)
  totals$extinctions <- totals$extinctions + vapply(counts, sum, integer(1))
}

totals$extinction_probability <- totals$extinctions / totals$simulations
print(totals, row.names = FALSE)

plot_file <- if (local_test) {
  "coursework/part1_panel_b_local_test.png"
} else {
  "coursework/part1_panel_b.png"
}

draw_part1_panel_b <- function() {
  plot(
    totals$initial_adults, totals$extinction_probability,
    pch = 19, log = "x", xaxt = "n", ylim = c(0, if (local_test) 1 else max(0.05, max(totals$extinction_probability) * 1.1)),
    xlab = "Initial number of adults",
    ylab = "Probability of extinction by step 120",
    main = if (local_test) "Local test (40 simulations per initial size)" else ""
  )
  axis(1, at = initial_sizes)
}

png(plot_file, width = 900, height = 600, res = 120)
draw_part1_panel_b()
invisible(dev.off())
cat("Saved:", plot_file, "\n")


if (!local_test) {
  source("coursework/Part1_panel_a.R")
  dir.create("results", showWarnings = FALSE)
  figure_file <- "results/part1_demographic_population.pdf"
  cairo_pdf(figure_file, width = 10, height = 4.6)
  par(mfrow = c(1, 2), mar = c(4.3, 4.6, 2.1, 0.9), las = 1)
  draw_part1_panel_a()
  mtext("(a)", side = 3, adj = 0, font = 2, line = 0.5)
  draw_part1_panel_b()
  mtext("(b)", side = 3, adj = 0, font = 2, line = 0.5)
  invisible(dev.off())
  cat("Saved:", figure_file, "\n")
}
