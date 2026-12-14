args <- commandArgs(trailingOnly=TRUE)

config.name <- "default"
if (length(args) > 0)
    config.name <- args[1]

paths <- config::get(config=config.name)
print(paths)

paths$data <- file.path(paths$project, "data")
paths$output <- file.path(paths$project, "results")
paths$cache <- file.path(paths$project, "results", "analysis-cache")
paths$scripts <- file.path(paths$project, "scripts/repo/pleural-screening-array")
#paths$release <- file.path(paths$output, "releases", format(Sys.Date(), "2026-06-18"))
paths$release <- file.path(paths$output, "releases", format(Sys.Date(), "2026-09-29"))

print(paths)

## desc: Reads patient ID / phenotype data, randomises sample order,
##       assigns samples to 96-well plate positions, and writes a
##       dated array-locations file.
## in:   data/pheno/ - patient ID & diagnosis spreadsheet (xlsx)
## out:  results/YYYYMMDD-pleural-array-locations.csv
source("set-array-locations.r", echo=T, max.deparse.length = 500)

## desc: Runs the full DNAm data release pipeline: builds the meffil
##       samplesheet from IDATs, performs per-sample QC, removes
##       failing samples, extracts detection p-values, applies
##       quantile normalisation, and generates QC and normalisation
##       reports. Renders dnam-release-prep.rmd to HTML.
##
##		Release 29 Sep 2026 - updated to drop sample `208661850039_R03C01`
##		that had poor per sample median correlation
##
## in:   data/raw/M2644/ - IDAT files (project M2644, batched plates)
## out:  results/releases/YYYY-MM-DD/
##         pleural-screening-samplesheet.csv (.clean.csv after filtering)
##         detect.p/pleural-screening.detection_p_values.rds
##         betas/pleural-screening.betas.rds
##         derived/reports/qc/pleural-screening.qc-report{.clean}.html
##         derived/reports/normalisation/pleural-screening.normalisation-report.html
##       docs/pleural-screening-release-prep.html
packages <- c("rmarkdown", "knitr")
lapply(packages, require, character.only=T)
render("dnam-release-prep.rmd", output_format = "all", output_dir = "docs")
#source("dnam-release-prep.r", echo=T, max.deparse.length = 500)

## desc:
## in:
## out:
packages <- c("rmarkdown", "knitr")
lapply(packages, require, character.only=T)

render("dnam-release-summary.rmd", output_format = "all", output_dir = "docs")

## generate dnam-based estimates of smoking 
## in: "betas/pleural-screening.betas.rds"
## out: eval.ret("dnam.smoking")
source("dnam-scores.r", echo=T, max.deparse.length = 500)

## clean extra lab provided phenotype variables
## 	I orginally made the phenotype file just using those
## 	variables available to me at the time of generating the
## 	array design before samples were run.
##	This file cleans extra phenotype variables shared by lis north
##	for integration with `pheno` generation in the following step.
## in: 
##	"Pleural Investigation - Epigenetics updated with Smoking History 17.9.26.xlsx"
##	"SPOTLight - Epigenetics updated with smoking history 17.9.26.xlsx"
## out: eval.ret("extra")
source("extra-pheno.r", echo=T, max.deparse.length = 500)

## desc: Joins the array-locations design file with the samplesheet,
##       derives phenotype variables (female, malignant), and saves
##       the resulting pheno object to the analysis cache.
## in:   results/YYYYMMDD-pleural-array-locations.csv - array design file
##       results/releases/YYYY-MM-DD/pleural-screening-samplesheet.csv - meffil samplesheet
##		eval.ret("dnam.smoke")
##		eval.ret("extra")
## out:  results/analysis-cache/pheno.rda - cached pheno data frame
source("pheno.r", echo=T, max.deparse.length = 500)

## check if any samples used in this MSA experiment
## match the ids of any which were run in previous 
## epic arracy analsyis
## in: eval.ret("pheno")
##		"dpm-01-pheno.rds" # from previous epic project
## out: no samples overlapped
source("check-id-overlap.r", echo=T, max.deparse.length = 500)

## run ewas
## in: eval.ret("pheno")
##      eval.ret(paste("prot.mat", project, sep="."))
##      eval.ret(paste("batch", project, sep="."))
##      protein.summary.r, report.rmd
## out: rendered output in docs/ for each model run 
source("ewas.r", echo=T, max.deparse.length = 500)

## run osca
## in: eval.ret("pheno")
##      betas/pleural-screening.betas.rds
## 		vars - list of phenotypes to analyse 
## out: eval.ret("reml")
vars <- c("age", "cg05575921", "female", "malignant",
					"hannum",
					"horvath",
					"meso_malig", 
					"meso_bape", 
					"epithelioid_other_meso", 
					"lung_other_malig",
					"malig_non_infection", 
					"infection",
					"infection_non_malig",
					"smoke_current", 
					"smoke_current_never", 
					"neutrophil.lymphoctye.ratio", 
					"ph")
source("osca.r", echo=T, max.deparse.length = 500)

## summarise ewas results
## in: eval.ret("ret")
##      "models-ewas.r"
## out: "docs/ewas-summary.html"
packages <- c("rmarkdown", "knitr")
lapply(packages, require, character.only=T)
render("ewas-summary.rmd", output_format = "all", output_dir = "docs")

## compare ewas results between reported and DNAm-estimated variables
## in: eval.ret("ret")
##		 eval.ret("pheno")
##      "models-ewas.r"
## out: "docs/compare.html"
packages <- c("rmarkdown", "knitr")
lapply(packages, require, character.only=T)
render("compare.rmd", output_format = "all", output_dir = "docs")

# test making an ioslides presentation
packages <- c("rmarkdown", "knitr")

lapply(packages, require, character.only=T)
render("habits.rmd", output_format = "all", output_dir = "docs")


## exploration of ordering issue

## inital script looking at the order issue
## in: 
## out: 
source("order-check.r", echo=T, max.deparse.length = 500)

## script attempting to solve the ordering issue
## in: 
## out: 
source("order-solve.r", echo=T, max.deparse.length = 500)

# make a report on the frequncy of key vars from records v arrays
packages <- c("rmarkdown", "knitr")
lapply(packages, require, character.only=T)
render("order-freq.rmd", output_format = "all", output_dir = "docs")

## script getting a list/count of the number of errors in the original ordering
## for karen ho
## in: eval.ret("qc.objects"), 
##		"pleural-screening-samplesheet.csv",
##		20251119-pleural-array-locations-with-ages.csv - just to get PID-sex
## out: ucl-order-sex-mismatch-errors.csveval.ret("qc.objects"), 
source("order-confirm.r", echo=T, max.deparse.length = 500)

## script for creating the DNAm quantification data
## in: 
##	- quant information: "Manifest Methylation_Array_UCL.xlsx")
## 	- samplesheet for matching pid-> sentrix "pleural-screening-samplesheet.csv"
## out: eval.ret("quant")
source("dna-quant.r", echo=T, max.deparse.length = 500)


# test making an ioslides presentation
packages <- c("rmarkdown", "knitr")

lapply(packages, require, character.only=T)
render("ucl-report.rmd", output_format = "all", output_dir = "docs")
