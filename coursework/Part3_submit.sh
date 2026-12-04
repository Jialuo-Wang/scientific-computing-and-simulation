#!/bin/bash
#PBS -N part3_extinction
#PBS -J 1-20
#PBS -l walltime=00:10:00
#PBS -l select=1:ncpus=1:mem=1gb

set -e
cd "${PBS_O_WORKDIR:?Submit from the project root with qsub}"
module load "${PART3_R_MODULE:-R/4.2.1-foss-2022a}"
Rscript coursework/Part3_cluster.R
