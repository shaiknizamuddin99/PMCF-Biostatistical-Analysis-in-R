# Arthrex Univers II Humeral Head — PMCF Statistical Analysis

[![R](<https://img.shields.io/badge/R-%3E%3D4.1-blue?logo=r>)](https://www.r-project.org/)
[![Analysis](<https://img.shields.io/badge/Analysis-PMCF%20Statistical%20Analysis-informational>)](#)
[![Reproducible](https://img.shields.io/badge/Workflow-Reproducible-success)](#)
[![Status](https://img.shields.io/badge/Status-Complete-success)](#)

## Overview

This repository contains the reproducible statistical analysis workflow for the **Arthrex Univers II Humeral Head Post-Market Clinical Follow-Up (PMCF)** dataset.

The analysis is implemented in **R** and produces the statistical tables, figures, and supporting outputs required for the PMCF statistical assessment.

The workflow covers:

* Primary performance endpoint
* TOST equivalence assessment
* Secondary safety endpoint
* Pre- and post-operative VAS analysis
* Patient-reported outcome (PRO) analysis
* Complete-case analysis
* Device-level and instrument-level summaries
* Statistical confidence intervals and hypothesis tests
* Publication-quality figures
* Excel-based statistical tables

The analysis is deterministic and reproducible. No random simulation, external API, or external data download is required.

---

## Repository Structure

```text
.
├── .venv/                                  # Local Python environment — do not commit
│
├── Tables & Graphs/                        # Generated statistical outputs
│   ├── PMCF_Output_Tables.xlsx
│   ├── Figure1_VAS_Boxplot_by_Device.png
│   ├── Figure2_VAS_Forest_Plot.png
│   ├── Figure3_PRO_Forest_Plot.png
│   └── Figure4_PRO_Individual_Level.png
│
├── data.xlsx                               # Source analysis dataset*
│
├── PMCF_Complete_Report.docx               # Complete PMCF report
│
├── PMCF_Statistical_Analysis_Verification_and_Working.pdf
│                                            # Statistical verification /
│                                            # working documentation
│
├── R_code.R                                # Main analysis script
│
└── README.md                               # Project documentation
```

> **Important:** `data.xlsx` should only be included in a public GitHub repository if it is appropriately de-identified, approved for public release, and does not contain confidential or protected patient information. Otherwise, keep the dataset outside the public repository and provide it through the appropriate controlled-access process.

---

# 1. Study and Analysis Overview

The PMCF analysis evaluates clinical performance, safety, pain outcomes, and patient-reported outcomes following use of the Arthrex Univers II Humeral Head.

The current dataset contains:

| Analysis Population                  |  N |
| ------------------------------------ | -: |
| Total enrolled patients              | 42 |
| Primary performance population       | 42 |
| Safety population                    | 42 |
| VAS complete-case population         | 29 |
| PRO complete-case population         | 23 |
| SANE complete cases                  |  9 |
| ASES complete cases                  |  8 |
| Oxford Shoulder Score complete cases |  6 |

The paired VAS and PRO analyses use complete cases because both pre-operative and post-operative measurements are required to calculate within-patient change.

No missing-data imputation is performed.

---

# 2. Main Analysis Components

## Primary Performance Endpoint

The primary performance endpoint is based on the surgeon-rated overall surgical outcome.

A patient is classified as a success when the performance rating contains:

* `Excellent`
* `Good`

The endpoint is therefore defined as:

```text
Success = 1 → Excellent or Good
Success = 0 → Other rating
```

The primary endpoint is analyzed as a single proportion.

The analysis reports:

* Sample size
* Observed success proportion
* Standard error
* Normal-approximation Z statistic
* Exact 95% confidence interval
* Exact one-sided p-value
* Exact two-sided p-value

---

## TOST Equivalence Assessment

The primary performance proportion is additionally evaluated using a two-one-sided-test (TOST) equivalence framework.

The equivalence interval is:

```text
0.50 < p < 0.60
```

The component hypotheses are:

```text
Lower bound:
H0: p ≤ 0.50
H1: p > 0.50

Upper bound:
H0: p ≥ 0.60
H1: p < 0.60
```

Equivalence is declared only when **both null hypotheses are rejected at α = 0.05**.

Both normal-approximation and exact binomial p-values are reported.

---

## Secondary Safety Endpoint

The safety endpoint is derived from the complication field.

A patient is classified as adverse-event-free when the recorded value is:

```text
No complications observed
```

The analysis reports the proportion of patients who are adverse-event-free together with:

* Standard error
* Z statistic
* Exact 95% confidence interval
* Exact one-sided p-value
* Exact two-sided p-value

---

# 3. VAS Analysis

Patients with both valid pre-operative and post-operative VAS assessments are included in the paired VAS analysis.

Current complete-case population:

```text
N = 29
```

## VAS Scale Harmonization

The analysis supports VAS scales with maxima of:

```text
10
20
```

Scores are converted to a common 0–10 scale:

```text
VAS(0–10) = Raw Score / Original Scale Maximum × 10
```

Therefore:

```text
10-point scale → unchanged
20-point scale → rescaled by 0.5
```

The scale maximum is extracted programmatically from the source scale description.

Unexpected scale maxima cause the analysis to stop rather than silently applying an incorrect transformation.

---

## VAS Paired Analysis

Pre-operative and post-operative VAS measurements are evaluated using paired analysis.

The current implementation calculates standardized pre/post values and evaluates the paired difference using a paired t-test.

The analysis provides:

* Paired sample size
* Mean pre-operative VAS
* SD pre-operative VAS
* Mean post-operative VAS
* SD post-operative VAS
* Mean standardized difference
* 95% confidence interval

The difference is defined as:

```text
Post-operative − Pre-operative
```

For a pain scale where higher scores indicate greater pain, a negative change represents a reduction in pain.

### Methodological note

The current R implementation standardizes VAS observations across the pooled VAS complete-case population before generating the device-specific summaries.

If the approved statistical analysis plan requires standardization separately within each device group, this implementation should be revised before the standardized VAS results are used as final regulatory conclusions.

---

# 4. PRO Analysis

The PRO analysis evaluates paired pre-operative and post-operative scores.

The current analysis includes:

| Instrument            |     Paired N |
| --------------------- | -----------: |
| SANE                  |            9 |
| ASES                  |            8 |
| Oxford Shoulder Score |            6 |
| **Total**       | **23** |

The instruments are analyzed using their respective scoring ranges:

```text
SANE                 0–100
ASES                 0–100
Oxford Shoulder      0–48
```

For each instrument, the analysis reports:

* Paired sample size
* Mean pre-operative score
* Mean post-operative score
* Mean change
* 95% confidence interval
* Paired t-test result

The change is defined as:

```text
Post-operative − Pre-operative
```

For instruments where higher scores indicate better outcome, a positive change represents improvement.

---

# 5. Small Subgroup Handling

The current device-by-instrument distribution contains very small subgroups.

For example:

```text
SANE:
CoCr      8
Titanium  1
```

ASES and Oxford have no Titanium complete cases in the current dataset.

Because a single observation cannot provide a meaningful variance estimate or conventional confidence interval, the primary PRO statistical summaries are presented **by instrument**, rather than attempting separate inferential analyses for extremely small device subgroups.

Individual-level plots retain device information so that small subgroups remain visible and transparent.

---

# 6. Statistical Methods

## Binary Endpoints

Binary endpoints use:

* Observed proportions
* Normal-approximation Z statistics
* Exact Clopper–Pearson 95% confidence intervals
* Exact binomial p-values

The exact binomial calculations are implemented using R's `binom.test()` functionality.

---

## Continuous Paired Endpoints

VAS and PRO outcomes use paired pre/post analysis.

The paired t-test accounts for the within-patient relationship between pre-operative and post-operative measurements.

Confidence intervals for continuous changes are t-based 95% confidence intervals.

---

## Missing Data

No imputation is performed.

For paired VAS and PRO analyses, only patients with the required pre-operative and post-operative measurements are included.

The resulting analysis populations are explicitly reported and retained separately from the full enrolled population.

---

# 7. Generated Outputs

Running `R_code.R` generates the following files in:

```text
Tables & Graphs/
```

## Excel Tables

### `PMCF_Output_Tables.xlsx`

The workbook contains five analysis tables:

| Worksheet                   | Description                         |
| --------------------------- | ----------------------------------- |
| `Table1_Primary_Endpoint` | Primary performance endpoint        |
| `Table2_TOST_Equivalence` | TOST equivalence assessment         |
| `Table3_Safety_Endpoint`  | Secondary safety endpoint           |
| `Table4_VAS_Summary`      | VAS descriptive and paired analysis |
| `Table5_PRO_Summary`      | PRO instrument summaries            |

---

## Figures

### Figure 1

```text
Figure1_VAS_Boxplot_by_Device.png
```

Pre-operative and post-operative VAS distributions by device.

### Figure 2

```text
Figure2_VAS_Forest_Plot.png
```

Standardized VAS mean changes with 95% confidence intervals.

### Figure 3

```text
Figure3_PRO_Forest_Plot.png
```

PRO mean changes with 95% confidence intervals by instrument.

### Figure 4

```text
Figure4_PRO_Individual_Level.png
```

Individual patient-level pre/post PRO trajectories.

All figures are generated using `ggplot2` and exported at 300 DPI.

---

# 8. Software Requirements

The analysis requires:

* R >= 4.1
* `readxl`
* `dplyr`
* `tidyr`
* `stringr`
* `purrr`
* `ggplot2`
* `writexl`

Install the required packages using:

```r
install.packages(
  c(
    "readxl",
    "dplyr",
    "tidyr",
    "stringr",
    "purrr",
    "ggplot2",
    "writexl"
  )
)
```

---

# 9. Reproducing the Analysis

## Option 1 — RStudio

Open `R_code.R` in RStudio and run:

```r
source("R_code.R")
```

## Option 2 — Command Line

From the repository root:

```bash
Rscript R_code.R
```

The script reads:

```text
data.xlsx
```

and writes the generated outputs to:

```text
Tables & Graphs/
```

---

# 10. Data Validation

The analysis performs explicit structural validation before proceeding.

The current script verifies:

### Patient uniqueness

`RECID` must not contain duplicate values.

### Dataset dimensions

The current source dataset is expected to contain:

```text
42 rows
23 columns
```

### VAS scales

Only supported VAS scale maxima are permitted:

```text
10
20
```

These checks are designed to prevent silent errors caused by changes in the source dataset.

If the dataset is updated, all validation assumptions should be reviewed before execution.

---

# 11. Reproducibility

The analysis is designed to be reproducible.

Key characteristics include:

* Deterministic calculations
* No random-number generation
* No external data downloads
* No API dependencies
* Explicit data validation
* Programmatic endpoint derivation
* Programmatic statistical testing
* Programmatic table generation
* Programmatic figure generation
* Explicit analysis populations
* Console output documenting key intermediate results

The combination of:

```text
data.xlsx
+
R_code.R
```

is sufficient to reproduce the computational analysis, subject to the software/package versions and any applicable controlled-data access requirements.

---

# 12. Supporting Documentation

The repository also contains supporting project documentation.

## PMCF Complete Report

```text
PMCF_Complete_Report.docx
```

This document contains the broader PMCF report and clinical/statistical interpretation.

## Statistical Verification and Working Documentation

```text
PMCF_Statistical_Analysis_Verification_and_Working.pdf
```

This document contains statistical verification and supporting working material associated with the analysis.

These documents should be considered together with the R analysis and generated outputs when reviewing the complete statistical assessment.

---

# 13. Quality Control

Before using the results in a formal PMCF or regulatory context, the following checks should be completed:

* [ ] Confirm the correct source dataset is being used.
* [ ] Confirm the dataset is appropriately de-identified for its intended distribution.
* [ ] Confirm there are no duplicate patient identifiers.
* [ ] Confirm the expected analysis population.
* [ ] Confirm endpoint derivation.
* [ ] Confirm missing-data handling.
* [ ] Confirm VAS scale extraction and rescaling.
* [ ] Confirm statistical hypotheses and directionality.
* [ ] Confirm TOST equivalence bounds.
* [ ] Confirm VAS standardization methodology against the approved statistical analysis plan.
* [ ] Confirm PRO scoring direction.
* [ ] Review small subgroup sizes.
* [ ] Review generated Excel tables.
* [ ] Review generated figures.
* [ ] Confirm consistency between tables, figures, and the final report.
* [ ] Perform independent statistical verification where required.

---

# 14. Important Interpretation Notes

Statistical results should be interpreted in conjunction with the broader clinical and PMCF context.

Statistical significance does not by itself establish clinical relevance.

Similarly, failure to demonstrate statistical significance does not automatically establish equivalence, non-inferiority, or absence of clinical benefit.

Interpretation should consider:

* Clinical relevance
* Patient population
* Follow-up duration
* Missing data
* Safety outcomes
* Revision events
* Baseline status
* Validated instrument scoring
* Prespecified statistical methodology
* Applicable regulatory requirements

The repository documents the implemented computational analysis and should not be considered a replacement for the approved PMCF plan, statistical analysis plan, clinical evaluation plan, or applicable regulatory requirements.

---

# 15. Version and Traceability

For controlled or regulatory use, each analysis release should record:

```text
Analysis version:
Analysis execution date:
R version:
Package versions:
Source dataset version:
Source dataset date:
Analyst:
Reviewer:
Report version:
```

The exact source dataset and exact analysis script used to generate a formal output should be retained together as part of the analysis record.

---

# 16. Repository Hygiene

The local Python virtual environment should **not** be committed to GitHub.

Recommended `.gitignore` entries:

```gitignore
# Python virtual environment
.venv/
venv/
env/

# R session / temporary files
.Rhistory
.RData
.Ruserdata

# RStudio
.Rproj.user/

# Temporary files
*.tmp
*.log

# Operating-system files
.DS_Store
Thumbs.db
```

If the source dataset is confidential or restricted, add:

```gitignore
data.xlsx
```

and distribute the dataset through the approved controlled-access mechanism instead of the public GitHub repository.

---

# 17. Project Status

**Status: Complete**

The repository contains the final analysis script, supporting documentation, statistical verification material, complete PMCF report, and generated analysis outputs.

The computational workflow includes:

* Primary endpoint analysis
* Equivalence assessment
* Safety endpoint analysis
* VAS analysis
* PRO analysis
* Statistical tables
* Statistical figures
* Reproducibility controls
* Supporting verification documentation

---

## Citation / Reference

If this repository is used as part of a controlled PMCF or clinical evaluation workflow, cite the specific analysis version and dataset version used for the reported results.

---

## Disclaimer

This repository contains statistical analysis and supporting documentation for a medical-device PMCF evaluation.

The contents are intended for qualified clinical, statistical, regulatory, and quality personnel. Results should be interpreted within the applicable clinical evaluation and PMCF framework and reviewed against the approved analysis plan before being used for formal regulatory or clinical decision-making.
