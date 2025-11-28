#!/bin/bash
#SBATCH --job-name=ABLE_E116SCS_V111H_salts_sim1
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --gres=gpu:1
#SBATCH --time=1-0:0:0
#SBATCH --constraint="rtx2080ti|rtx4090|rtxa5000"

module load amber/20.13/21.12
module load cuda/11.8.0

export CUDA_VISIBLE_DEVICES=0

date

for i in 1;
do
    mkdir sim$i
    cp -r sim_template/* sim$i/.
    cd sim$i
    echo sim$i
    date
    bash min0.sh
    bash meqfir.sh
    bash minser.sh 
    bash prodrun.sh
    cd ..
done

date
