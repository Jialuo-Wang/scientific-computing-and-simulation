# Scientific Computing and Simulation for Ecology and Evolution

This coursework project uses simulation to investigate ecological and evolutionary questions. Part One compares deterministic and stochastic versions of a stage-structured population model and estimates how initial population size affects extinction risk.

Part Two examines how the initial species composition of a neutral community affects species richness and abundance. Part Three asks how three grassland recruitment mechanisms affect the time to local extinction of an initially rare plant. A follow-up experiment combines selective grazing and larger seeds. A constant reproductive advantage was the baseline experiment.

## Reproduce the figures

Run these commands from the project root with R and Cairo PDF support. The Part One and Part Three analyses read the saved cluster outputs, so they can run locally without submitting more jobs.

| Part | Command | Output |
| --- | --- | --- |
| One | `Rscript coursework/Part1_summarise.R coursework/cluster_results` | [Population trajectories and extinction risk](results/part1_demographic_population.pdf) |
| Two | `Rscript coursework/Part2_local.R` | [Neutral community richness and abundance](results/part2_neutral_community.pdf) |
| Three, constant-advantage baseline | `Rscript coursework/Part3_summarise.R` | [Extinction risk by reproductive advantage](results/part3_cluster/part3_extinction.pdf) and [summary table](results/part3_cluster/part3_extinction_summary.csv) |
| Three, original four grassland scenarios | `Rscript coursework/Part3_mechanisms.R summarise` | [Four-scenario results](results/part3_grassland_cluster/part3_grassland.pdf) and [summary table](results/part3_grassland_cluster/part3_grassland.csv) |
| Three, final five-scenario comparison | `Rscript coursework/Part3_combined.R summarise` | [Five-scenario results](results/part3_combined_cluster/part3_combined.pdf) and [summary table](results/part3_combined_cluster/part3_combined.csv) |

For the grassland experiment, submit `qsub coursework/Part3_grassland_submit.sh` from the project root on HPC. Download `grassland_job_01.rds` through `grassland_job_20.rds` into `results/part3_grassland_cluster/` before summarising. Run `Rscript coursework/Part3_mechanisms.R` for the 100-run-per-scenario local pilot.

For the combined treatment, submit `qsub coursework/Part3_combined_submit.sh` from the project root on HPC. The final comparison reads the existing four-scenario outputs and `combined_job_01.rds` through `combined_job_20.rds` in `results/part3_combined_cluster/`.

The [grassland model workflow](results/part3_grassland_workflow.pdf) shows the five recruitment scenarios used in the final comparison. The [baseline diagram](results/part3_model_workflow.pdf) shows the earlier constant-advantage model. The PBS submission scripts are in `coursework/`, and the sampled output and error logs are in `coursework/cluster_logs/`.

## Development diary

### 21 November 2026, 13:47 GMT | Part One retrospective

This entry records work completed before I started keeping the diary.

**Panel a: population trajectories.** I first ran the supplied model with 100 adults, then changed the initial population to 10 adults. I checked that the outputs started at the specified population size and contained 25 values, covering time steps 0–24. For the deterministic run starting with 10 adults, the first update gave a total of 30, matching the expected contribution of 26 new individuals and 4 surviving adults. I plotted one deterministic trajectory and three stochastic trajectories for each initial size on a shared logarithmic axis. In the trajectories shown, the stochastic runs starting with 10 adults varied more relative to their deterministic trajectory than the runs starting with 100.

**Panel b: extinction trials.** I first checked that a simulation starting with 3 adults could be classified as extinct by checking whether the population was zero at step 120. I then ran 10 replicates for each starting size (3, 10, 30 and 100 adults), saved the outcomes to an RDA file and read it back to check the counts. I also simulated PBS task 1 locally. It saved 40 outcomes for each starting size, with 16, 3, 0 and 0 extinctions, respectively. These counts verified the local workflow. The formal run will combine 20 cluster tasks to give 800 replicates per starting size.

**Cluster access.** The PBS submission script passed a local Bash syntax check. SSH reached the Imperial cluster, but authentication failed. I could not find the Research Computing Service welcome email and plan to ask the course team to confirm my HPC access before submitting the formal jobs.

**Use of AI.** I used Codex to clarify the coursework requirements, work through the local tests and troubleshoot a relative file path. 


### 23 November 2026, 23:12 GMT | Part Two
I will first implement one death–replacement event. I will test it on a five-individual community and check that the community size stays constant and that the individual chosen to die cannot also be the parent.

### 24 November 2026, 10:37 GMT | Part Three pilot and feasibility check

**Question and model.** I am testing whether a small reproductive advantage reduces the chance that an initially rare species disappears within 2,000 death–replacement events. Each run starts with 5 individuals of species A and 95 of species B. All individuals have the same chance of dying. Among survivors, each A individual has a parent-selection weight of 1 + s and each B individual has weight 1. Offspring inherit the parent's species, so A cannot return after its count reaches zero.

**Pilot results and next design.** I checked a single replacement event and verified that the selected parent was a survivor and that the offspring inherited its species. In 50 runs at each advantage level (0%, 2%, 5% and 10%), A went extinct 40, 38, 36 and 21 times, respectively. The 2% group differed from the neutral group by only two extinctions in the pilot. The planned cluster experiment keeps the same four advantage levels and observation window, with 1,000 replicates per level to estimate the smaller differences more precisely.

**Computational feasibility.** A local run of one PBS-sized task produced 200 records, 50 per advantage level, in about 10 seconds. Each record includes its seed and the first extinction step, with missing values for runs in which A persisted to the end. The planned cluster run uses 20 tasks. The submission script passed a Bash syntax check. The R module and PBS submission still need to be verified on the cluster.

**Use of AI.** I used Codex to clarify how reproductive weights translate into parent-selection probabilities and to plan the pilot. Codex extracted the shared model functions and wrote the cluster and analysis scripts.

### 25 November 2026, 16:50 GMT | Part One cluster run and final figure

**Cluster run.** After my HPC access was enabled, I logged in to Imperial's CX3 cluster, loaded R 4.2.1 and submitted PBS array job `31614[].pbs-8`. Each of the 20 sub-jobs ran 40 stochastic simulations for each of the four starting sizes (3, 10, 30 and 100 adults). I checked that all 20 RDA files were present before downloading them and kept the standard output and error logs for sub-jobs 1–3.

**Results and verification.** The downloaded files gave 800 simulations per starting size, for 3,200 in total. By step 120, the extinction counts were 325, 50, 1 and 0, respectively, equivalent to 40.625%, 6.25%, 0.125% and 0%. The largest observed change was between 3 and 10 starting adults. For the group starting with 100 adults, no extinction was observed in 800 runs. The two-panel figure combines the local 24-step trajectories with the extinction estimates from the cluster.

**Use of AI.** I used Codex to help select the available R module, prepare the PBS submission script, interpret job status and check the downloaded results. Codex updated the plotting workflow to generate the two-panel PDF through the same command used to summarise the cluster files.

### 26 November 2026, 11:23 GMT | Part Two replication and Part Three results

**Part Two revision.** The first figure used one trajectory per starting condition. Its abundance panel averaged over generations 51–200 from that trajectory. Following feedback from the lecturer, I increased this to 30 simulations per initial condition, using a different seed for each run. The revised panel (a) averages richness at each generation across runs. Panel (b) averages abundance classes over generations 51–200 within each run and then across runs. The difference between the two estimates for the 2–3-individual abundance class fell from 1.39 to 0.16 species. I checked that the sum of the mean counts across abundance classes equalled mean richness over the same sampling window for each initial condition.

**Part Three cluster run.** I submitted PBS array job `34917[].pbs-8` on Imperial CX3 and checked that all 20 result files were present and non-empty after the array finished. I downloaded the files and kept the standard output and error logs for sub-jobs 1–3. The analysis accepted 1,000 runs per advantage level. Extinction by step 2,000 occurred in 78.6%, 71.6%, 65.8% and 54.0% of runs at 0%, 2%, 5% and 10% advantage, respectively. The ordering matched the pilot. The estimate for the 10% group rose from 42% in the pilot to 54% in the cluster run, illustrating how much the estimate could shift with only 50 trials.

**Use of AI.** Codex checked consistency between the panels and verified the revised figure. I used Codex to interpret PBS status messages while Part Three was running. Codex checked the final outputs.

### 27 November 2026, 11:59 GMT | Part Two figure exports

When I reopened the individual Part Two PNGs, I found that they still showed one simulation per initial condition. The combined PDF already used 30 independent simulations per condition, but the revised script had only regenerated the PDF.

I asked Codex to update `Part2_local.R` so that each run writes the PDF and both PNGs using the same plotting functions and the same simulation results. Codex reran the script and inspected both PNGs. I used the 2–3-individual abundance class as a check: the updated blue and red bars represent means of 7.23 and 7.39 species, respectively, matching the combined figure.

### 30 November 2026, 15:10 GMT | Part Three redesign after lecturer feedback

**From a theoretical model to a grassland question.** I wanted to connect the reproductive-advantage experiment to a practical problem. I considered using field data from a published study to estimate seedling emergence. After talking with the lecturer, I decided to use the literature to motivate the model rules and keep the field data analysis outside the project. The revised question is whether a temporary increase in recruitment after a single tillage event changes the local persistence of an initially rare plant.

**Mechanisms from the literature.** I plan to read around a dozen papers on soil disturbance, competition, seed limitation and the timing of recruitment. Müller et al.'s [grassland establishment experiment](https://doi.org/10.1111/1365-2745.12601) provides a starting point for comparing tilled and untilled plots. My first model extension will represent a temporary recruitment advantage after tillage. A later comparison could add immediate losses of established plants to explore how those losses offset the recruitment benefit. The size and duration of the effects will be treated as scenario assumptions.

**Plot size and initial rarity.** The lecturer suggested varying community size and the starting proportion of the focal species A. My initial design crosses 100 and 500 individuals with starting proportions of 1% and 5%, then compares tilled and untilled plots for each combination. This gives eight scenarios. At a fixed plant density, total abundance represents plot size. An explicit spatial extension would assign plants to positions and limit recruitment to nearby neighbours.

**Measuring when extinction occurs.** I will report cumulative extinction at several checkpoints, including events 200, 500, 1,000 and 2,000 in the 100-individual plot. To compare plot sizes at the same average number of updates per individual, I will multiply those event counts by five for the 500-individual plot. The existing code already records the first event when A reaches zero. If some runs still contain A at the end, I will report that fraction and only give a time to 50% extinction if the cumulative curve reaches that level.

**Use of AI.** I used Codex to find primary studies, link their ecological mechanisms to possible model rules and design the plot-size and timing comparisons. This entry records the design choices discussed today. The revised scenarios are planned for local testing.

### 2 December 2026, 10:03 GMT | Formal grassland experiment plan

I chose to make the grassland mechanisms the main Part Three experiment. I will compare a neutral control, selective grazing, larger seeds and a temporary post-tillage bare-ground window. The pilot settings will be carried forward: 5 focal plants in a 100-individual plot, a 2,000-event horizon, a 10% relative recruitment advantage when active, grazing pressure in half of the update events on average and a 500-event bare-ground window. The literature motivates the mechanisms and the effect sizes are scenario assumptions. Because the mechanisms act for different durations, the comparison concerns the complete scenarios.

Before the formal run, I will check the grazing switch, the end of the bare-ground window, the number of records per scenario and the reproducibility of a saved batch. The HPC plan uses 20 tasks with 50 runs per scenario in each task. I will save a unique seed and the first event at which all focal plants have disappeared for each run. I will use the complete set of 20 outputs to estimate cumulative local extinction at events 200, 500, 1,000 and 2,000.

### 3 December 2026, 22:31 GMT | Grassland HPC preparation and local verification

Codex adapted the same simulation code for both the local pilot and PBS batches. Two local runs with task ID 1 produced identical files, each containing 50 runs per scenario. One batch took about three seconds locally. Codex exercised the analysis with 20 constructed batch files, checked that the summary contained 1,000 records per scenario and verified that removing a batch produced an error identifying the missing file. The constructed files were used to test the analysis and the formal array still needs to be submitted.

### 4 December 2026, 10:16 GMT | Grassland results and report draft

The grassland experiment ran on PBS as array `97915[].pbs-8`. The 20 downloaded files provided 1,000 runs per scenario. I retained three standard output logs and three error logs. By event 2,000, local extinction occurred in 76.1% of neutral runs, 67.8% of selective-grazing runs, 55.2% of larger-seed runs and 69.5% of post-tillage runs. The grazing and tillage scenarios changed order between events 500 and 2,000. This gave me a reason to show the timing of local loss alongside the final proportions.

I chose to retain the four scenarios for the report. When reviewing panel (b), I noticed that the number of surviving runs needed an explicit denominator.

### 4 December 2026, 12:08 GMT | Combined grazing and seed-size scenario

After discussing the project with the lecturer, I added a scenario in which the focal plant has the larger-seed advantage and its competitors are more affected by selective grazing. The focal-to-background recruitment weight ratio is 1.10 on ordinary events and 1.21 on grazing events. I submitted PBS array `100148[].pbs-8`, checked its 20 output files and retained three error and three standard output logs. The 1,000 HPC runs reproduced the local run with the same seeds and were used in place of it in the final comparison.

At event 200, cumulative local extinction was 11.3% in both the combined and larger-seed-only scenarios. By event 2,000, it was 46.5% in the combined scenario and 55.2% with larger seeds alone. The timing of that difference led me to retain the cumulative curve alongside the distribution of first extinction events. I used Codex to implement and check the combined rule, prepare the PBS scripts and revise the Part Three workflow figure, result figure and report.
