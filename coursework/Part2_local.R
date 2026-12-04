# Part Two: neutral community model
community_size <- 100L
generations <- 200L
speciation_rate <- 0.1
burn_in <- 50L
n_replicates <- 30L
random_seed <- 456L

stopifnot(
  community_size >= 2, community_size == floor(community_size),
  generations > 0, generations == floor(generations),
  burn_in >= 0, burn_in < generations, burn_in == floor(burn_in),
  n_replicates >= 1, n_replicates == floor(n_replicates),
  speciation_rate >= 0, speciation_rate <= 1
)

neutral_step <- function(community, speciation_rate = 0.1) {
  positions <- seq_along(community)

  dead <- sample(positions, size = 1)
  survivors <- positions[positions != dead]
  parent <- survivors[sample.int(length(survivors), size = 1)]

  if (runif(1) < speciation_rate) {
    community[dead] <- max(community) + 1
  } else {
    community[dead] <- community[parent]
  }

  community
}

set.seed(123)
before <- c(1, 1, 2, 2, 3)

without_speciation <- neutral_step(before, speciation_rate = 0)
with_speciation <- neutral_step(before, speciation_rate = 1)

print(before)
print(without_speciation)
print(with_speciation)

stopifnot(
  length(without_speciation) == length(before),
  length(with_speciation) == length(before),
  all(without_speciation %in% before),
  sum(!with_speciation %in% before) == 1
)
simulate_generation <- function(community, speciation_rate = 0.1) {
  steps_per_generation <- length(community) %/% 2

  for (step in seq_len(steps_per_generation)) {
    community <- neutral_step(community, speciation_rate)
  }

  community
}

before_generation <- c(1, 1, 2, 2, 3, 3)

set.seed(123)
after_generation <- simulate_generation(before_generation)

# Repeat the same three events by calling neutral_step() directly.
set.seed(123)
after_three_steps <- before_generation
for (step in 1:3) {
  after_three_steps <- neutral_step(after_three_steps)
}

stopifnot(
  length(after_generation) == 6,
  identical(after_generation, after_three_steps)
)

print(after_generation)
cat("Generation test passed\n")

species_octaves <- function(community) {
  abundances <- as.integer(table(community))
  bins <- floor(log2(abundances)) + 1L
  n_bins <- floor(log2(length(community))) + 1L

  tabulate(bins, nbins = n_bins)
}

# Five species with 1, 2, 3, 4 and 8 individuals.
test_community <- rep(1:5, times = c(1, 2, 3, 4, 8))
test_octaves <- species_octaves(test_community)

print(test_octaves)
stopifnot(identical(test_octaves, c(1L, 2L, 1L, 1L, 0L)))

simulate_community <- function(community, generations, speciation_rate, burn_in) {
  richness <- integer(generations + 1L)
  richness[1] <- length(unique(community))
  octave_totals <- integer(length(species_octaves(community)))

  for (generation in seq_len(generations)) {
    community <- simulate_generation(community, speciation_rate)
    richness[generation + 1L] <- length(unique(community))
    if (generation > burn_in) {
      octave_totals <- octave_totals + species_octaves(community)
    }
  }

  list(richness = richness, mean_octaves = octave_totals / (generations - burn_in))
}

mean_community <- function(initial_community, seeds) {
  runs <- lapply(seeds, function(seed) {
    set.seed(seed)
    simulate_community(initial_community, generations, speciation_rate, burn_in)
  })

  list(
    richness = Reduce(`+`, lapply(runs, `[[`, "richness")) / length(seeds),
    mean_octaves = Reduce(`+`, lapply(runs, `[[`, "mean_octaves")) / length(seeds)
  )
}

# Assign a distinct, reproducible seed to every run across both conditions.
set.seed(random_seed)
seeds <- sample.int(.Machine$integer.max, 2L * n_replicates)
low <- mean_community(rep(1L, community_size), head(seeds, n_replicates))
high <- mean_community(seq_len(community_size), tail(seeds, n_replicates))

stopifnot(
  length(low$richness) == generations + 1L,
  length(high$richness) == generations + 1L,
  low$richness[1] == 1L,
  high$richness[1] == community_size
)

lower <- 2^(seq_along(low$mean_octaves) - 1L)
upper <- pmin(2 * lower - 1L, community_size)
octave_labels <- ifelse(lower == upper, lower, paste(lower, upper, sep = "-"))

colours <- c("#205CA4", "#B8342B")
initial_condition_labels <- c("One species initially", "All individuals distinct initially")

draw_richness <- function() {
  plot(
    0:generations, low$richness,
    type = "l", col = colours[1], lwd = 1.8,
    ylim = range(low$richness, high$richness),
    xlab = "Generation", ylab = "Mean species richness"
  )
  lines(0:generations, high$richness, col = colours[2], lwd = 1.8)
}

draw_abundance <- function() {
  barplot(
    rbind(low$mean_octaves, high$mean_octaves),
    beside = TRUE, names.arg = octave_labels, cex.names = 0.75, col = colours, border = NA,
    xlab = "Individuals per species", ylab = "Mean number of species",
    legend.text = initial_condition_labels,
    args.legend = list(x = "topright", bty = "n", cex = 0.78)
  )
}

dir.create("results", showWarnings = FALSE)
cairo_pdf("results/part2_neutral_community.pdf", width = 10, height = 4.6)
par(mfrow = c(1, 2), mar = c(4.3, 4.5, 2.1, 0.9), las = 1)
draw_richness()
mtext("(a)", side = 3, adj = 0, font = 2, line = 0.5)
draw_abundance()
mtext("(b)", side = 3, adj = 0, font = 2, line = 0.5)
invisible(dev.off())

png("coursework/part2_panel_a_draft.png", width = 900, height = 600, res = 110)
par(las = 1)
draw_richness()
legend("topright", legend = initial_condition_labels,
       col = colours, lty = 1, lwd = 1.8, bty = "n")
invisible(dev.off())

png("coursework/part2_panel_b_draft.png", width = 900, height = 600, res = 110)
par(las = 1)
draw_abundance()
invisible(dev.off())
