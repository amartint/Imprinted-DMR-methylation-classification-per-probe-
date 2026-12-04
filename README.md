# Imprinted-DMR-methylation-classification-per-probe-
Script used for testing DNA methylation across imprinted control regions
Imprinted DMR Probe Methylation Classifier

An R script that classifies methylation values for probes in imprinted differentially methylated regions (DMRs). It compares each sample's value with the mean and standard deviation calculated from control samples, then exports the original values and coded results to an Excel workbook.

## Requirements

- R
- The R package [`openxlsx`](https://cran.r-project.org/package=openxlsx)


## Input files

The script requires two tab-delimited text files.

### Probe methylation matrix

The first three columns must be named `probeId`, `DMR`, and `location`. Each remaining column must be named with a sample ID listed in the sample map. Values must be numeric methylation fractions from 0 to 1.

Example:

```text
probeId	DMR	location	CTRL01	CASE01
cg000001	DMR_1	chr1:100-200	0.52	0.91
cg000002	DMR_1	chr1:201-300	0.49	0.12
```

### Sample map

The sample map must contain columns named `sampleId` and `group`. The `group` value must be either `control` or `sample`. Exactly 20 controls are required. Sample IDs must be unique and must match columns in the methylation matrix.

Example:

```text
sampleId	group
CTRL01	control
CTRL02	control
CASE01	sample
```

## Run

Save the script as `classify_imprinted_dmrs.R`, then run:

```bash
Rscript classify_imprinted_dmrs.R methylation_matrix.txt sample_map.txt results.xlsx
```

The output workbook contains two sheets:

- **Raw data** — probe annotations, control mean and standard deviation, mean ± 3 SD thresholds, and original methylation values.
- **Coded results** — the same annotations and statistics, with sample values replaced by classification codes.

## Classification codes

For each probe, the script calculates the mean and standard deviation across the 20 controls. Values are classified using the control mean ± 3 SD thresholds and the absolute 0.20 and 0.80 cutoffs:

| Code | Definition |
|---:|---|
| 0 | Within the mean ± 3 SD thresholds, including values exactly on either threshold |
| 1 | Above mean + 3 SD and ≤ 0.80 |
| 2 | Above mean + 3 SD and > 0.80 |
| 3 | Below mean − 3 SD and ≥ 0.20 |
| 4 | Below mean − 3 SD and < 0.20 |

The SD comparisons are strict: a value must be greater than mean + 3 SD or less than mean − 3 SD to be classified as an outlier. Values exactly equal to 0.80 receive code 1; values exactly equal to 0.20 receive code 3.

## Missing values

Control statistics are calculated with missing values omitted. Missing sample values remain missing in the coded results. Ensure each probe has enough non-missing control values for a meaningful mean and standard deviation.

