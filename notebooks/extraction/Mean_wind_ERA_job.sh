#!/bin/bash
#SBATCH --job-name=Mean_wind_ERA       # Job name
#SBATCH --output=Mean_wind_ERA_%j.log  # Standard output and error log (%j for job ID)
#SBATCH --time=12:00:00                # Maximum wall time (HH:MM:SS)
#SBATCH --ntasks=1                     # Number of tasks
#SBATCH --cpus-per-task=4              # Number of CPU cores per task
#SBATCH --mem=12G                       # Memory per node
#SBATCH --partition=base           # Partition/queue name
#SBATCH --output=FESOM_interp_%j.log
#SBATCH --error=FESOM_error_%j.log

# Load necessary modules (if required)
module load gcc12-env/12.3.0
module load cdo  # Example: Load the CDO module

# Navigate to the directory containing the files
cd /nfs/ceph_geomar/smomw398/CROCO_BioEBUS_1980_2015/INPUT/

# Process each file
for file in croco_blk_ERA5_Y*.nc; do
    cdo timmean "$file" "mean_${file}"
done
