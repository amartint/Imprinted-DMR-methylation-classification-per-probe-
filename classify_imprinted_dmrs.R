#!/usr/bin/env Rscript

# Imprinted DMR probe methylation classifier
# ------------------------------------------
# Reads a tab-delimited probe matrix and a tab-delimited sample map, then writes
# an XLSX workbook with two identically shaped sheets:
#   Raw data: original methylation values plus per-probe control statistics.
#   Coded results: the same annotations/statistics, with sample values coded 0-4.
#
# Required packages: openxlsx (install.packages("openxlsx"))
#
# Input matrix columns: probeId, DMR, location, then one column per ID.
# Sample map columns: sampleId, group; group is control or sample.
# Methylation values must be fractions between 0 and 1. Exactly 20 controls
# are required.
#
# Run:
#   Rscript classify_imprinted_dmrs.R input_template.txt \
#     sample_ids_template.txt methylation_classification.xlsx


args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3) {
  stop("Usage: Rscript classify_imprinted_dmrs_simple.R <input.txt> <sample_ids.txt> <output.xlsx>")
}

# Read the probe matrix and validate annotations and ID columns. 
mat <- read.delim(args[1], check.names = FALSE, stringsAsFactors = FALSE)

# Read the sample map.
ids <- read.delim(args[2], stringsAsFactors = FALSE)
controls <- ids$sampleId[ids$group == "control"]
all_ids <- ids$sampleId
metadata <- c("probeId", "DMR", "location")
metadata_cols <- c("probeId", "DMR", "location")
missing_meta <- setdiff(metadata_cols, names(mat))
if (length(missing_meta)) stopf("Missing annotation column(s): %s", paste(missing_meta, collapse = ", "))


# Calculate unrounded control statistics separately for every probe.
control_values <- as.matrix(mat[, controls, drop = FALSE])
control_mean <- rowMeans(control_values)
control_mean <- rowMeans(control_values, na.rm = TRUE)
control_sd <- apply(control_values, 1, sd, na.rm = TRUE)
lower_2sd <- control_mean - 2 * control_sd
upper_2sd <- control_mean + 2 * control_sd
lower_3sd <- control_mean - 3 * control_sd
upper_3sd <- control_mean + 3 * control_sd


# Raw sheet keeps input values and adds one set of control statistics per probe.
stats <- data.frame(control_mean = control_mean, control_sd = control_sd,
                    mean_minus_2SD = lower_2sd, mean_plus_2SD = upper_2sd,
                    mean_minus_3SD = lower_3sd, mean_plus_3SD = upper_3sd)
raw_sheet <- cbind(mat[metadata], stats, mat[all_ids])



# Coded sheet has the exact same columns and rows as the raw sheet.
# Codes: 0 within +/-2 SD; 1 partial low; 2 complete low;
#        3 partial high; 4 complete high. Partial uses +/-2 SD and complete
# uses +/-3 SD. All controls and samples are coded.
coded_sheet <- raw_sheet
for (id in all_ids) {
  value <- mat[[id]]
  coded_sheet[[id]] <- ifelse(value < lower_3sd, 2L,
                              ifelse(value < lower_2sd, 1L,
                                     ifelse(value > upper_3sd, 4L,
                                            ifelse(value > upper_2sd, 3L, 0L))))
}


# Write a two-sheet workbook and apply readable headers and number formats.

wb <- openxlsx::createWorkbook()
openxlsx::addWorksheet(wb, "Raw data")
openxlsx::addWorksheet(wb, "Coded results")
openxlsx::writeData(wb, "Raw data", raw_sheet, withFilter = TRUE)
openxlsx::writeData(wb, "Coded results", coded_sheet, withFilter = TRUE)
openxlsx::saveWorkbook(wb, args[3], overwrite = TRUE)

