weighted_step <- function(community, advantage = 0, background_weight = 1) {
  dead <- sample.int(length(community), size = 1)
  survivors <- seq_along(community)[-dead]

  # Species A has ID 1. Species B has ID 2.
  weights <- ifelse(community[survivors] == 1L, 1 + advantage, background_weight)
  parent <- survivors[sample.int(length(survivors), size = 1, prob = weights)]

  community[dead] <- community[parent]

  list(
    community = community,
    dead = dead,
    parent = parent,
    eligible_parents = survivors,
    weights = weights
  )
}

simulate_focal_species <- function(community, n_steps, advantage = 0) {
  focal_count <- integer(n_steps + 1L)
  focal_count[1] <- sum(community == 1L)

  for (step in seq_len(n_steps)) {
    community <- weighted_step(community, advantage)$community
    focal_count[step + 1L] <- sum(community == 1L)
  }

  first_zero <- match(0L, focal_count)

  list(
    focal_count = focal_count,
    extinction_step = first_zero - 1L
  )
}

