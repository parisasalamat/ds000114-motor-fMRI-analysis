# Group-Level fMRI Analysis of Motor Tasks (ds000114)

SPM12/MATLAB analysis of the **test session** (`ses-test`) from [OpenNeuro ds000114](https://openneuro.org/datasets/ds000114), covering 10 participants (`sub-01`–`sub-10`) and the Finger, Foot, and Lips conditions.

> This repository documents the workflow and reported results; it does not redistribute raw MRI data.

<!-- ## Repository structure

```text
ds000114-motor-fMRI/
├── README.md
├── .gitignore
├── LICENSE
├── scripts/
│   ├── preprocessing/preprocessing_ds000114.m
│   ├── first_level/README.md
│   └── second_level/README.md
├── reports/report.tex
├── results/group_level/README.md
└── docs/analysis_notes.md
``` -->

## Preprocessing workflow

The supplied MATLAB batch loops over `sub-01` through `sub-10` and performs:

1. Slice-timing correction
2. Realignment (estimate and reslice)
3. Coregistration (estimate only; T1w source to mean functional reference)
4. T1w segmentation using SPM12 TPM
5. Normalization (write) of realigned functional images using the forward deformation field
6. Spatial smoothing

### Parameters transcribed from the supplied script

| Stage | Parameter | Value |
|---|---|---|
| Slice timing | Slices | 30 |
| Slice timing | TR / TA | 2.5 s / 2.4166667 s |
| Slice timing | Slice order | Odd ascending, then even ascending |
| Slice timing | Reference slice | 15 |
| Realignment | Quality / separation / FWHM | 0.9 / 4 mm / 5 mm |
| Realignment | Register to mean | Yes |
| Coregistration | Cost function | NMI |
| Coregistration | Separation | 4 mm, 2 mm |
| Normalization | Bounding box | `[-78 -112 -70; 78 76 85]` mm |
| Normalization | Voxel size / interpolation | 2 mm isotropic / 4th-degree B-spline |
| Smoothing | Gaussian FWHM | 8 × 8 × 8 mm |

**Metadata verification required:** check 30 slices, TR=2.5 s, TA, and slice order against the BIDS JSON sidecars before publication.

## Running preprocessing

1. Install MATLAB and SPM12.
2. Download ds000114 from OpenNeuro.
3. Edit `spmDir` and `dataDir` in `scripts/preprocessing/preprocessing_ds000114.m`.
4. Confirm the expected BIDS filenames and `ses-test` directory layout.
5. Run the script in MATLAB.

The script expects per-subject files under `sub-XX/ses-test/anat/` and `sub-XX/ses-test/func/`, including:
- `sub-XX_ses-test_T1w.nii`
- `sub-XX_ses-test_task-fingerfootlips_bold.nii`

It saves each subject's batch as `sub-XX_preprocessing_batch.mat` and writes error logs to the dataset root.

## First- and second-level analysis

The first-level GLM and second-level group models are separate from the supplied preprocessing script. The preprocessing code does **not** specify the first-level design matrix, HRF basis, high-pass filter, serial-correlation model, motion regressors, exact contrast vectors, or the complete second-level batch. These details must be added from the actual SPM.mat files or model batches.

The reported group maps have `df=9`, consistent with a one-sample t-test across 10 participants. Reported display threshold: voxel-wise `p < 0.001` uncorrected, `k >= 5`.

## Report

The English report is in [`reports/report.tex`](reports/report.tex). Compile from the `reports/` directory:

```bash
pdflatex report.tex
pdflatex report.tex
```



